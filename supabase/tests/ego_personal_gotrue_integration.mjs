const authUrl = process.env.EGO_GOTRUE_URL ?? "http://127.0.0.1:9999";
const postgrestUrl = process.env.EGO_POSTGREST_URL ?? "http://127.0.0.1:3000";
const email = "ego-gotrue-owner@example.test";
const password = "Ego-Test-Only-Password-2026!";
const apiKey = process.env.EGO_SUPABASE_API_KEY;

function assert(condition, message) {
  if (!condition) throw new Error("ASSERTION FAILED: " + message);
  console.log("PASS " + message);
}

async function jsonRequest(url, body) {
  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json", Accept: "application/json",
      ...(apiKey ? { apikey: apiKey } : {}),
    },
    body: JSON.stringify(body),
  });
  const raw = await response.text();
  let data;
  try { data = raw ? JSON.parse(raw) : {}; } catch { data = { raw }; }
  return { response, data };
}

// Create a disposable account through the real GoTrue signup endpoint.
const signup = await jsonRequest(authUrl + "/signup", {
  email,
  password,
  data: { test_scope: "isolated-ego-personal-auth" },
});
assert(
  signup.response.status === 200 || signup.response.status === 201,
  "GoTrue accepts a disposable email signup"
);
// GoTrue returns a User object when confirmation is pending, but returns a
// Session object (with the User nested under "user") when auto-confirm is on.
const signupUser = signup.data.user ?? signup.data;
assert(
  typeof signupUser.id === "string" && signupUser.id.length > 0,
  "GoTrue signup response contains the created user id"
);

// Authenticate through the password grant; do not synthesize or modify the JWT.
const login = await jsonRequest(authUrl + "/token?grant_type=password", {
  email,
  password,
});
assert(login.response.status === 200, "GoTrue password login succeeds");
assert(typeof login.data.access_token === "string", "GoTrue issues an access token");
assert(login.data.token_type?.toLowerCase() === "bearer", "GoTrue identifies the token as Bearer");

const parts = login.data.access_token.split(".");
assert(parts.length === 3, "issued access token has JWT structure");
const claims = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"));
assert(claims.sub === signupUser.id, "JWT subject matches the created GoTrue user");
console.log("DIAGNOSTIC GoTrue JWT role claim:", JSON.stringify(claims.role));
assert(
  claims.role === "authenticated",
  "GoTrue JWT carries authenticated role (actual role: " + JSON.stringify(claims.role) + ")"
);
assert(claims.aud === "authenticated" || claims.aud?.includes?.("authenticated"),
  "GoTrue JWT carries the expected authenticated audience");

// Send the actual GoTrue-issued token to the isolated EGO-PERSONAL PostgREST API.
const apiResponse = await fetch(postgrestUrl + "/accounts?select=id,owner_id", {
  headers: {
    Authorization: "Bearer " + login.data.access_token,
    Accept: "application/json",
    ...(apiKey ? { apikey: apiKey } : {}),
  },
});
assert(apiResponse.status === 200,
  "PostgREST accepts the real GoTrue-issued JWT");
const rows = await apiResponse.json();
assert(Array.isArray(rows) && rows.length === 0,
  "RLS returns no EGO-PERSONAL rows for a newly registered, unseeded test identity");

const badLogin = await jsonRequest(authUrl + "/token?grant_type=password", {
  email,
  password: "incorrect-password",
});
assert(badLogin.response.status >= 400,
  "GoTrue rejects an incorrect password");


// A second independent customer must also be able to register without an
// invitation and receive a separate Personal workspace.
const emailB = "ego-gotrue-customer-b@example.test";
const signupB = await jsonRequest(authUrl + "/signup", {
  email: emailB,
  password,
  data: { full_name: "EGO Test Customer B", test_scope: "isolated-ego-personal-auth" },
});
assert(
  signupB.response.status === 200 || signupB.response.status === 201,
  "GoTrue accepts a second independent personal-account signup without an Owner invitation"
);
const userB = signupB.data.user ?? signupB.data;
assert(
  typeof userB.id === "string" && userB.id.length > 0 && userB.id !== signupUser.id,
  "second signup creates a distinct auth identity"
);

const loginB = await jsonRequest(authUrl + "/token?grant_type=password", {
  email: emailB,
  password,
});
assert(loginB.response.status === 200, "second personal account can sign in");
const claimsB = JSON.parse(Buffer.from(loginB.data.access_token.split(".")[1], "base64url").toString("utf8"));
assert(claimsB.sub === userB.id, "second account JWT belongs to the second user");

// Prove that each independent identity can create and read only its own
// finance rows. The owner_id default is auth.uid(); the client cannot choose
// another user's identity.
async function createOwnAccount(accessToken, name, expectedOwnerId) {
  const response = await fetch(postgrestUrl + "/accounts", {
    method: "POST",
    headers: {
      Authorization: "Bearer " + accessToken,
      "Content-Type": "application/json",
      Prefer: "return=representation",
      ...(apiKey ? { apikey: apiKey } : {}),
    },
    body: JSON.stringify({
      account_name: name,
      account_type: "bank",
      opening_balance: 0,
      currency: "IDR",
      is_active: true,
    }),
  });
  assert(response.status === 201, name + " can create a personal finance account");
  const rows = await response.json();
  assert(Array.isArray(rows) && rows.length === 1, name + " account is created");
  assert(rows[0].owner_id === expectedOwnerId,
    name + " account is automatically bound to its authenticated identity");
}

await createOwnAccount(login.data.access_token, "Customer A", signupUser.id);
await createOwnAccount(loginB.data.access_token, "Customer B", userB.id);

async function readAccounts(accessToken) {
  const response = await fetch(postgrestUrl + "/accounts?select=id,owner_id,account_name", {
    headers: {
      Authorization: "Bearer " + accessToken,
      Accept: "application/json",
      ...(apiKey ? { apikey: apiKey } : {}),
    },
  });
  assert(response.status === 200, "personal finance account list is available");
  return response.json();
}
const customerARows = await readAccounts(login.data.access_token);
const customerBRows = await readAccounts(loginB.data.access_token);
assert(customerARows.length === 1 && customerARows[0].owner_id === signupUser.id,
  "Customer A sees only Customer A finance data");
assert(customerBRows.length === 1 && customerBRows[0].owner_id === userB.id,
  "Customer B sees only Customer B finance data");
assert(customerARows[0].id !== customerBRows[0].id,
  "independent customers cannot see each other's finance records");


console.log("GoTrue-to-PostgREST EGO-PERSONAL auth integration checks passed.");

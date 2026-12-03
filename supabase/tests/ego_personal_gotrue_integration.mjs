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

for (const [path, expectedOwner, label] of [
  ["/profiles?select=id", userB.id, "second account receives its own profile"],
  ["/workspaces?select=id,created_by", userB.id, "second account receives its own Personal workspace"],
  ["/workspace_members?select=user_id,role,status", userB.id, "second account receives its own workspace membership"],
]) {
  const response = await fetch(postgrestUrl + path, {
    headers: {
      Authorization: "Bearer " + loginB.data.access_token,
      Accept: "application/json",
      ...(apiKey ? { apikey: apiKey } : {}),
    },
  });
  assert(response.status === 200, label + " is readable by its authenticated user");
  const rows = await response.json();
  assert(rows.length === 1, label);
  const rowOwner = rows[0].id ?? rows[0].created_by ?? rows[0].user_id;
  assert(rowOwner === expectedOwner, label + " is bound to the new auth identity");
}

const customerBAccounts = await fetch(postgrestUrl + "/accounts?select=id,owner_id", {
  headers: {
    Authorization: "Bearer " + loginB.data.access_token,
    Accept: "application/json",
    ...(apiKey ? { apikey: apiKey } : {}),
  },
});
assert(customerBAccounts.status === 200, "second account can query its own finance data");
const customerBRows = await customerBAccounts.json();
assert(customerBRows.length === 0, "second account cannot see the first account's existing finance rows");

console.log("GoTrue-to-PostgREST EGO-PERSONAL auth integration checks passed.");

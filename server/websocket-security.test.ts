import assert from "node:assert/strict";
import test from "node:test";
import {
  consumeVoiceSessionTicket,
  createVoiceSessionTicket,
  extractSessionTokenFromHeaders,
  isAllowedWebSocketOrigin,
} from "./websocket-security";

test("WebSocket Origin must be present and match the request host by default", () => {
  assert.equal(isAllowedWebSocketOrigin("https://ego.example", "ego.example"), true);
  assert.equal(isAllowedWebSocketOrigin("https://evil.example", "ego.example"), false);
  assert.equal(isAllowedWebSocketOrigin(undefined, "ego.example"), false);
  assert.equal(isAllowedWebSocketOrigin("null", "ego.example"), false);
});

test("configured WebSocket Origin allowlist is exact", () => {
  const allowlist = "https://ego.example, https://admin.ego.example";
  assert.equal(isAllowedWebSocketOrigin("https://admin.ego.example", "proxy.internal", allowlist), true);
  assert.equal(isAllowedWebSocketOrigin("https://evil.example", "ego.example", allowlist), false);
  assert.equal(isAllowedWebSocketOrigin("https://ego.example.attacker.test", "ego.example", allowlist), false);
});

test("Authorization bearer token takes precedence over session cookie", () => {
  assert.equal(
    extractSessionTokenFromHeaders({
      authorization: "Bearer header-token",
      cookie: "ego_session=cookie-token",
    }),
    "header-token"
  );
});

test("session cookie token is decoded and malformed values are rejected", () => {
  assert.equal(
    extractSessionTokenFromHeaders({ cookie: "theme=dark; ego_session=local%2Btoken" }),
    "local+token"
  );
  assert.equal(
    extractSessionTokenFromHeaders({ cookie: "ego_session=%E0%A4%A" }),
    undefined
  );
});

test("voice tickets expire and can be consumed only once", () => {
  const ticket = createVoiceSessionTicket("access-token", "owner-1", 1_000);
  assert.equal(ticket.length >= 40, true);
  assert.deepEqual(consumeVoiceSessionTicket(ticket, 1_001), {
    token: "access-token",
    ownerId: "owner-1",
  });
  assert.equal(consumeVoiceSessionTicket(ticket, 1_002), null);

  const expiredTicket = createVoiceSessionTicket("other-token", "owner-2", 2_000);
  assert.equal(consumeVoiceSessionTicket(expiredTicket, 32_000), null);
  assert.equal(consumeVoiceSessionTicket(expiredTicket, 32_001), null);
});

test("voice ticket creation rejects missing identity or token", () => {
  assert.throws(() => createVoiceSessionTicket("", "owner-1"), /Token dan identitas Owner/);
  assert.throws(() => createVoiceSessionTicket("token", " "), /Token dan identitas Owner/);
});

test("Origin validation fails closed when deployment allowlist is malformed", () => {
  assert.equal(
    isAllowedWebSocketOrigin("https://ego.example", "ego.example", "not a valid origin"),
    false
  );
  assert.equal(isAllowedWebSocketOrigin("https://ego.example", " "), false);
});

test("credential extraction supports repeated header values without exposing URL tokens", () => {
  assert.equal(
    extractSessionTokenFromHeaders({
      authorization: ["Bearer array-token"],
      cookie: ["ego_session=cookie-token"],
    }),
    "array-token"
  );
  assert.equal(extractSessionTokenFromHeaders({}), undefined);
});

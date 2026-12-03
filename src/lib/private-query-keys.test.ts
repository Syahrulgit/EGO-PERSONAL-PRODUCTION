import assert from "node:assert/strict";
import test from "node:test";
import {
  identityScopedQueryKey,
  shouldPurgePrivateCache,
} from "./private-query-keys";

test("private query keys are isolated by authenticated identity", () => {
  const prefix = ["ego", "vault"] as const;
  assert.deepEqual(identityScopedQueryKey(prefix, "owner-a"), ["ego", "vault", "owner-a"]);
  assert.deepEqual(identityScopedQueryKey(prefix, "owner-b"), ["ego", "vault", "owner-b"]);
  assert.notDeepEqual(
    identityScopedQueryKey(prefix, "owner-a"),
    identityScopedQueryKey(prefix, "owner-b")
  );
});

test("anonymous cache key never aliases an authenticated identity", () => {
  const prefix = ["ego", "vault"] as const;
  assert.deepEqual(identityScopedQueryKey(prefix, null), ["ego", "vault", "anonymous"]);
  assert.notDeepEqual(identityScopedQueryKey(prefix, null), identityScopedQueryKey(prefix, "owner-a"));
});

test("SIGNED_OUT always purges private cache", () => {
  assert.equal(shouldPurgePrivateCache("SIGNED_OUT", null, null), true);
  assert.equal(shouldPurgePrivateCache("SIGNED_OUT", "owner-a", null), true);
});

test("identity replacement purges private cache", () => {
  assert.equal(shouldPurgePrivateCache("SIGNED_IN", "owner-a", "owner-b"), true);
  assert.equal(shouldPurgePrivateCache("TOKEN_REFRESHED", "owner-a", null), true);
});

test("initial session discovery and same-user token refresh preserve private cache", () => {
  assert.equal(shouldPurgePrivateCache("INITIAL_SESSION", null, "owner-a"), false);
  assert.equal(shouldPurgePrivateCache("TOKEN_REFRESHED", "owner-a", "owner-a"), false);
});

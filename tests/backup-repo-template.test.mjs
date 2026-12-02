import test from "node:test";
import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import {
  encryptBufferAEAD,
  decryptBufferAEAD,
  encryptFileAEAD,
  decryptFileAEAD,
} from "../backup-repo-template/scripts/aead-crypto.mjs";
import { validateSupabaseSessionPoolerUrl } from "../backup-repo-template/scripts/validate-db-url.mjs";
import { compareManifests } from "../backup-repo-template/scripts/compare-manifests.mjs";

const VALID_PASSPHRASE = "ego-personal-strong-passphrase-2026!";

test("AEAD AES-256-GCM round-trip encrypts and decrypts matching original SHA-256", () => {
  const plaintext = Buffer.from("CREATE TABLE public.accounts (id uuid primary key);\n", "utf8");
  const expectedSha = crypto.createHash("sha256").update(plaintext).digest("hex");

  const envelope = encryptBufferAEAD(plaintext, VALID_PASSPHRASE, {
    filename: "sample.tar.gz",
    createdAt: "2026-12-01T00:00:00.000Z",
  });

  assert.notEqual(envelope.toString("utf8").includes("CREATE TABLE"), true);
  const { plaintext: decrypted, metadata } = decryptBufferAEAD(envelope, VALID_PASSPHRASE);
  assert.equal(crypto.createHash("sha256").update(decrypted).digest("hex"), expectedSha);
  assert.equal(metadata.cipher, "aes-256-gcm");
  assert.equal(metadata.filename, "sample.tar.gz");
});

test("AEAD rejects weak passphrase, wrong passphrase, ciphertext tampering, tag tampering, and AAD tampering", () => {
  assert.throws(
    () => encryptBufferAEAD(Buffer.from("data"), "terlalu-pendek"),
    /minimal 16 karakter/
  );

  const envelope = encryptBufferAEAD(Buffer.from("sensitive-sql-payload"), VALID_PASSPHRASE, {
    filename: "backup.tar.gz",
  });

  // Wrong passphrase
  assert.throws(
    () => decryptBufferAEAD(envelope, "wrong-passphrase-1234567890"),
    /Unsupported state or unable to authenticate data/
  );

  // Tamper 1 bit in GCM auth tag (last byte)
  const tamperedTag = Buffer.from(envelope);
  tamperedTag[tamperedTag.length - 1] ^= 0x01;
  assert.throws(
    () => decryptBufferAEAD(tamperedTag, VALID_PASSPHRASE),
    /Unsupported state or unable to authenticate data/
  );

  // Tamper 1 bit in ciphertext (just before 16-byte tag)
  const tamperedCiphertext = Buffer.from(envelope);
  tamperedCiphertext[tamperedCiphertext.length - 20] ^= 0x01;
  assert.throws(
    () => decryptBufferAEAD(tamperedCiphertext, VALID_PASSPHRASE),
    /Unsupported state or unable to authenticate data/
  );

  // Tamper 1 byte inside AAD JSON (covered by cipher.setAAD)
  const tamperedAad = Buffer.from(envelope);
  const idx = tamperedAad.indexOf("backup.tar.gz");
  assert.ok(idx > 0);
  tamperedAad[idx] = "X".charCodeAt(0);
  assert.throws(
    () => decryptBufferAEAD(tamperedAad, VALID_PASSPHRASE),
    /Unsupported state or unable to authenticate data/
  );
});

test("AEAD file helpers round-trip cleanly on disk", () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "ego-aead-test-"));
  try {
    const src = path.join(tmpDir, "input.tar.gz");
    const enc = path.join(tmpDir, "input.tar.gz.enc");
    const dec = path.join(tmpDir, "output.tar.gz");
    const payload = crypto.randomBytes(4096);
    fs.writeFileSync(src, payload);

    const encRes = encryptFileAEAD(src, enc, VALID_PASSPHRASE);
    assert.ok(encRes.bytes > payload.length);
    const decRes = decryptFileAEAD(enc, dec, VALID_PASSPHRASE);
    assert.deepEqual(fs.readFileSync(dec), payload);
    assert.equal(
      decRes.sha256,
      crypto.createHash("sha256").update(payload).digest("hex")
    );
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test("Session Pooler URL validator accepts ap-southeast-1 port 5432 and rejects direct IPv6 or port 6543", () => {
  const valid = validateSupabaseSessionPoolerUrl(
    "postgresql://postgres.teudnrqmadbrxpguoqug:sampleSecret123@example-0-ap-southeast-1.pooler.supabase.com:5432/postgres?sslmode=require"
  );
  assert.equal(valid.safeSummary.region, "ap-southeast-1");
  assert.equal(valid.safeSummary.port, "5432");
  assert.equal(valid.safeSummary.poolerType, "session-pooler");

  // Reject direct IPv6 db.*.supabase.co
  assert.throws(
    () =>
      validateSupabaseSessionPoolerUrl(
        "postgresql://postgres:sampleSecret123@db.teudnrqmadbrxpguoqug.supabase.co:5432/postgres"
      ),
    /IPv6-only/
  );

  // Reject transaction pooler port 6543
  assert.throws(
    () =>
      validateSupabaseSessionPoolerUrl(
        "postgresql://postgres.teudnrqmadbrxpguoqug:sampleSecret123@example-0-ap-southeast-1.pooler.supabase.com:6543/postgres"
      ),
    /6543/
  );

  // Reject wrong region
  assert.throws(
    () =>
      validateSupabaseSessionPoolerUrl(
        "postgresql://postgres.teudnrqmadbrxpguoqug:sampleSecret123@example-0-us-east-1.pooler.supabase.com:5432/postgres"
      ),
    /ap-southeast-1/
  );

  // Reject missing project suffix on pooler user
  assert.throws(
    () =>
      validateSupabaseSessionPoolerUrl(
        "postgresql://postgres:sampleSecret123@example-0-ap-southeast-1.pooler.supabase.com:5432/postgres"
      ),
    /teudnrqmadbrxpguoqug/
  );
});

test("compareManifests passes on identical 6-aspect snapshots and detects missing items in each aspect", () => {
  const base = {
    tables: [{ schema: "public", table: "accounts", column: "id", data_type: "uuid", not_null: true }],
    views: [{ schema: "public", view: "account_balances" }],
    constraints: [{ schema: "public", table: "accounts", name: "accounts_pkey", type: "p", validated: true }],
    functions: [{ schema: "public", name: "ego_pay_debt_atomic", args: "p_id uuid", security_definer: true }],
    rlsTables: [{ schema: "public", table: "accounts", rls_enabled: true, rls_forced: false }],
    rlsPolicies: [{ schema: "public", table: "accounts", policy: "owner_isolation", cmd: "ALL", permissive: "PERMISSIVE", roles: "authenticated" }],
    triggers: [{ schema: "public", table: "transactions", trigger: "trg_ego_check_tx_accounts", enabled: "O" }],
    rowCounts: [{ schema: "public", table: "accounts", row_count: 3 }],
  };

  const passRes = compareManifests(base, structuredClone(base));
  assert.equal(passRes.ok, true);
  assert.equal(passRes.errors.length, 0);

  const missingRow = structuredClone(base);
  missingRow.rowCounts[0].row_count = 2;
  const failRows = compareManifests(base, missingRow);
  assert.equal(failRows.ok, false);
  assert.equal(failRows.checks.rowCounts.ok, false);
  assert.equal(failRows.checks.structure.ok, true);

  const missingTrigger = structuredClone(base);
  missingTrigger.triggers = [];
  const failTrigger = compareManifests(base, missingTrigger);
  assert.equal(failTrigger.ok, false);
  assert.equal(failTrigger.checks.triggers.ok, false);

  const missingRls = structuredClone(base);
  missingRls.rlsPolicies = [];
  const failRls = compareManifests(base, missingRls);
  assert.equal(failRls.ok, false);
  assert.equal(failRls.checks.rls.ok, false);

  const missingConstraint = structuredClone(base);
  missingConstraint.constraints = [];
  const failConstraint = compareManifests(base, missingConstraint);
  assert.equal(failConstraint.ok, false);
  assert.equal(failConstraint.checks.constraints.ok, false);

  const missingFn = structuredClone(base);
  missingFn.functions = [];
  const failFn = compareManifests(base, missingFn);
  assert.equal(failFn.ok, false);
  assert.equal(failFn.checks.functions.ok, false);

  const missingView = structuredClone(base);
  missingView.views = [];
  const failView = compareManifests(base, missingView);
  assert.equal(failView.ok, false);
  assert.equal(failView.checks.structure.ok, false);
});

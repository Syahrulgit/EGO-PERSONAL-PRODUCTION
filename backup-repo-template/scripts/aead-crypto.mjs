import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

export const AEAD_MAGIC = Buffer.from("EGOAEAD1", "ascii");
export const AEAD_VERSION = 1;
export const SALT_BYTES = 16;
export const IV_BYTES = 12;
export const TAG_BYTES = 16;
export const KEY_BYTES = 32;
export const MIN_PASSPHRASE_LENGTH = 16;
export const SCRYPT_OPTIONS = Object.freeze({
  N: 32768,
  r: 8,
  p: 1,
  maxmem: 64 * 1024 * 1024,
});

/**
 * Validates passphrase strength before key derivation.
 * @param {string} passphrase
 */
export function assertValidPassphrase(passphrase) {
  if (typeof passphrase !== "string" || passphrase.length < MIN_PASSPHRASE_LENGTH) {
    throw new Error(
      `Passphrase enkripsi wajib minimal ${MIN_PASSPHRASE_LENGTH} karakter.`
    );
  }
}

/**
 * Derives a 256-bit AES-GCM key using scrypt.
 * @param {string} passphrase
 * @param {Buffer} salt
 * @returns {Buffer}
 */
function deriveKey(passphrase, salt) {
  return crypto.scryptSync(passphrase, salt, KEY_BYTES, SCRYPT_OPTIONS);
}

/**
 * Encrypts a plaintext buffer using AES-256-GCM (Authenticated Encryption with Associated Data).
 * The envelope header (magic, version, salt, iv, aad metadata) is authenticated as AAD.
 *
 * @param {Buffer} plaintext
 * @param {string} passphrase
 * @param {{ filename?: string, createdAt?: string }} [meta]
 * @returns {Buffer}
 */
export function encryptBufferAEAD(plaintext, passphrase, meta = {}) {
  assertValidPassphrase(passphrase);
  if (!Buffer.isBuffer(plaintext)) {
    throw new TypeError("Plaintext wajib berupa Buffer.");
  }

  const salt = crypto.randomBytes(SALT_BYTES);
  const iv = crypto.randomBytes(IV_BYTES);
  const aadObj = {
    format: "EGOAEAD1",
    cipher: "aes-256-gcm",
    kdf: "scrypt-32768-8-1",
    filename: meta.filename || "backup.tar.gz",
    createdAt: meta.createdAt || new Date().toISOString(),
  };
  const aadJson = Buffer.from(JSON.stringify(aadObj), "utf8");
  if (aadJson.length > 65535) {
    throw new Error("Header AAD melebihi batas ukuran.");
  }

  const prefix = Buffer.alloc(AEAD_MAGIC.length + 1 + SALT_BYTES + IV_BYTES + 2 + aadJson.length);
  let offset = 0;
  AEAD_MAGIC.copy(prefix, offset);
  offset += AEAD_MAGIC.length;
  prefix.writeUInt8(AEAD_VERSION, offset);
  offset += 1;
  salt.copy(prefix, offset);
  offset += SALT_BYTES;
  iv.copy(prefix, offset);
  offset += IV_BYTES;
  prefix.writeUInt16BE(aadJson.length, offset);
  offset += 2;
  aadJson.copy(prefix, offset);

  const key = deriveKey(passphrase, salt);
  try {
    const cipher = crypto.createCipheriv("aes-256-gcm", key, iv);
    cipher.setAAD(prefix);
    const ciphertext = Buffer.concat([cipher.update(plaintext), cipher.final()]);
    const tag = cipher.getAuthTag();
    return Buffer.concat([prefix, ciphertext, tag]);
  } finally {
    key.fill(0);
  }
}

/**
 * Decrypts and cryptographically verifies an AES-256-GCM envelope.
 * Any modification to header, salt, IV, AAD, ciphertext, or auth tag throws an error.
 *
 * @param {Buffer} envelope
 * @param {string} passphrase
 * @returns {{ plaintext: Buffer, metadata: Record<string, unknown> }}
 */
export function decryptBufferAEAD(envelope, passphrase) {
  assertValidPassphrase(passphrase);
  const minHeaderSize = AEAD_MAGIC.length + 1 + SALT_BYTES + IV_BYTES + 2 + TAG_BYTES;
  if (!Buffer.isBuffer(envelope) || envelope.length < minHeaderSize) {
    throw new Error("Berkas terenkripsi tidak valid atau terlalu pendek.");
  }

  let offset = 0;
  const magic = envelope.subarray(offset, offset + AEAD_MAGIC.length);
  offset += AEAD_MAGIC.length;
  if (!magic.equals(AEAD_MAGIC)) {
    throw new Error("Header format enkripsi tidak cocok (bukan EGOAEAD1).");
  }

  const version = envelope.readUInt8(offset);
  offset += 1;
  if (version !== AEAD_VERSION) {
    throw new Error(`Versi format enkripsi tidak didukung: ${version}`);
  }

  const salt = envelope.subarray(offset, offset + SALT_BYTES);
  offset += SALT_BYTES;
  const iv = envelope.subarray(offset, offset + IV_BYTES);
  offset += IV_BYTES;
  const aadLen = envelope.readUInt16BE(offset);
  offset += 2;

  if (offset + aadLen + TAG_BYTES > envelope.length) {
    throw new Error("Panjang metadata AAD korup atau melewati batas berkas.");
  }

  const aadJson = envelope.subarray(offset, offset + aadLen);
  const prefix = envelope.subarray(0, offset + aadLen);
  const ciphertextEnd = envelope.length - TAG_BYTES;
  const ciphertext = envelope.subarray(offset + aadLen, ciphertextEnd);
  const tag = envelope.subarray(ciphertextEnd);

  let metadata;
  try {
    metadata = JSON.parse(aadJson.toString("utf8"));
  } catch {
    throw new Error("Metadata AAD tidak dapat diparse sebagai JSON valid.");
  }

  const key = deriveKey(passphrase, salt);
  try {
    const decipher = crypto.createDecipheriv("aes-256-gcm", key, iv);
    decipher.setAAD(prefix);
    decipher.setAuthTag(tag);
    const plaintext = Buffer.concat([decipher.update(ciphertext), decipher.final()]);
    return { plaintext, metadata };
  } finally {
    key.fill(0);
  }
}

export function encryptFileAEAD(inputPath, outputPath, passphrase) {
  const plaintext = fs.readFileSync(inputPath);
  const encrypted = encryptBufferAEAD(plaintext, passphrase, {
    filename: path.basename(inputPath),
  });
  fs.writeFileSync(outputPath, encrypted, { mode: 0o600 });
  const digest = crypto.createHash("sha256").update(encrypted).digest("hex");
  return { bytes: encrypted.length, sha256: digest };
}

export function decryptFileAEAD(inputPath, outputPath, passphrase) {
  const envelope = fs.readFileSync(inputPath);
  const { plaintext, metadata } = decryptBufferAEAD(envelope, passphrase);
  fs.writeFileSync(outputPath, plaintext, { mode: 0o600 });
  const digest = crypto.createHash("sha256").update(plaintext).digest("hex");
  return { bytes: plaintext.length, sha256: digest, metadata };
}

function runCli() {
  const [, , mode, inputPath, outputPath] = process.argv;
  const passphrase = process.env.EGO_BACKUP_PASSPHRASE || "";
  if (!mode || !inputPath || !outputPath) {
    console.error("Usage: node aead-crypto.mjs <encrypt|decrypt> <input> <output>");
    process.exit(2);
  }
  if (mode === "encrypt") {
    const result = encryptFileAEAD(inputPath, outputPath, passphrase);
    console.log(`AEAD_ENCRYPT_OK bytes=${result.bytes} sha256=${result.sha256}`);
  } else if (mode === "decrypt") {
    const result = decryptFileAEAD(inputPath, outputPath, passphrase);
    console.log(`AEAD_DECRYPT_OK bytes=${result.bytes} sha256=${result.sha256}`);
  } else {
    console.error(`Mode tidak dikenal: ${mode}`);
    process.exit(2);
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  runCli();
}

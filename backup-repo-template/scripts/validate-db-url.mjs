const EXPECTED_REGION = "ap-southeast-1";
const EXPECTED_PROJECT_REF = "teudnrqmadbrxpguoqug";

/**
 * Validates a Supabase PostgreSQL Session Pooler URI without leaking secrets.
 * Rejects IPv6-only direct db.* hosts and port 6543 Transaction Pooler.
 *
 * @param {string} rawUrl
 * @param {{ expectedRegion?: string, expectedProjectRef?: string }} [options]
 * @returns {{ safeSummary: { protocol: string, region: string, port: string, sslMode: string, poolerType: string } }}
 */
export function validateSupabaseSessionPoolerUrl(rawUrl, options = {}) {
  const expectedRegion = options.expectedRegion || EXPECTED_REGION;
  const expectedProjectRef = options.expectedProjectRef || EXPECTED_PROJECT_REF;

  if (typeof rawUrl !== "string" || rawUrl.trim() === "") {
    throw new Error("Secret EGO_PERSONAL_READONLY_DB_URL kosong.");
  }

  let parsed;
  try {
    parsed = new URL(rawUrl.trim());
  } catch {
    throw new Error("Format URI database tidak valid. Pastikan karakter khusus pada password di-URL-encode.");
  }

  if (parsed.protocol !== "postgresql:" && parsed.protocol !== "postgres:") {
    throw new Error("Skema URI wajib postgresql:// atau postgres://.");
  }

  const host = parsed.hostname.toLowerCase();
  if (!host) {
    throw new Error("Hostname database tidak ditemukan.");
  }

  if (/^db\.[a-z0-9-]+\.supabase\.co$/i.test(host)) {
    throw new Error(
      "Koneksi langsung db.*.supabase.co ditolak karena IPv6-only di paket Free. Gunakan Session Pooler port 5432."
    );
  }

  if (!host.endsWith(".pooler.supabase.com")) {
    throw new Error(
      "Hostname wajib menggunakan endpoint Supabase Session Pooler (*.pooler.supabase.com)."
    );
  }

  if (!host.includes(expectedRegion)) {
    throw new Error(
      `Region host pooler tidak sesuai dengan region proyek (${expectedRegion}).`
    );
  }

  const port = parsed.port || "";
  if (port === "6543") {
    throw new Error(
      "Port 6543 (Transaction Pooler) ditolak karena memutus sesi pg_dump. Gunakan port 5432 (Session Pooler)."
    );
  }
  if (port !== "5432") {
    throw new Error("Port wajib eksplisit 5432 untuk Supabase Session Pooler.");
  }

  const username = decodeURIComponent(parsed.username || "");
  if (!username) {
    throw new Error("Username database wajib ada pada URI koneksi.");
  }
  if (username === "postgres") {
    throw new Error(
      `Username pooler tidak boleh hanya 'postgres'. Harus berformat 'postgres.${expectedProjectRef}' atau role khusus dengan suffix '.${expectedProjectRef}'.`
    );
  }
  if (!username.endsWith(`.${expectedProjectRef}`)) {
    throw new Error(
      `Username pooler wajib diakhiri '.${expectedProjectRef}' agar mengarah ke proyek EGO-PERSONAL.`
    );
  }

  if (!parsed.password) {
    throw new Error("Password database wajib terisi pada secret URI.");
  }

  const dbName = parsed.pathname.replace(/^\//, "");
  if (!dbName) {
    throw new Error("Nama database (mis. postgres) wajib terisi.");
  }

  const sslMode = parsed.searchParams.get("sslmode") || "require";
  if (sslMode === "disable" || sslMode === "allow") {
    throw new Error("Koneksi tanpa enkripsi TLS/SSL ditolak.");
  }

  return {
    safeSummary: {
      protocol: parsed.protocol.replace(":", ""),
      region: expectedRegion,
      port,
      sslMode,
      poolerType: "session-pooler",
    },
  };
}

function runCli() {
  const rawUrl = process.env.EGO_PERSONAL_READONLY_DB_URL || "";
  const passphrase = process.env.EGO_BACKUP_PASSPHRASE || "";

  if (process.env.GITHUB_ACTIONS === "true") {
    if (rawUrl) {
      console.log(`::add-mask::${rawUrl}`);
      try {
        const u = new URL(rawUrl.trim());
        if (u.password) console.log(`::add-mask::${u.password}`);
        if (u.hostname) console.log(`::add-mask::${u.hostname}`);
      } catch {
        // Ignore parse error; validation below throws a safe non-secret message
      }
    }
    if (passphrase) {
      console.log(`::add-mask::${passphrase}`);
    }
  }

  const { safeSummary } = validateSupabaseSessionPoolerUrl(rawUrl);
  console.log(
    `DB_URL_POLICY_OK region=${safeSummary.region} port=${safeSummary.port} mode=${safeSummary.poolerType} ssl=${safeSummary.sslMode}`
  );
}

if (import.meta.url === `file://${process.argv[1]}`) {
  runCli();
}

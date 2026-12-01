import { BACKUP_COLLECTIONS, MAX_BACKUP_FILE_BYTES, MAX_BACKUP_RECORDS_PER_COLLECTION } from "./backup-restore";
import type { Account, Transaction } from "../types/ego";
import type { VaultSnapshot } from "./queries";

function escapeCsvCell(value: string | number | boolean | null | undefined): string {
  const raw = value === null || value === undefined ? "" : String(value);
  if (/[",\r\n]/.test(raw)) {
    return `"${raw.replaceAll('"', '""')}"`;
  }
  return raw;
}

function txTypeLabelID(type: Transaction["transaction_type"]): string {
  if (type === "income") return "Pemasukan";
  if (type === "expense") return "Pengeluaran";
  return "Transfer";
}

function txStatusLabelID(status: Transaction["status"]): string {
  if (status === "posted") return "Terposting";
  if (status === "cancelled") return "Dibatalkan";
  return "Menunggu";
}

export function transactionsToCsv(
  transactions: Transaction[],
  accounts: Pick<Account, "id" | "account_name">[]
): string {
  const accountMap = new Map<string, string>();
  for (const acc of accounts) {
    accountMap.set(acc.id, acc.account_name);
  }

  const headers = [
    "Tanggal",
    "Jenis",
    "Kategori",
    "Keterangan",
    "Akun Sumber",
    "Akun Tujuan",
    "Nominal (IDR)",
    "Status",
    "Disetujui Owner",
  ];

  const rows = transactions.map((tx) => [
    tx.transaction_date,
    txTypeLabelID(tx.transaction_type),
    tx.category ?? "Umum",
    tx.description ?? "",
    tx.source_account_id ? accountMap.get(tx.source_account_id) ?? "" : "",
    tx.destination_account_id
      ? accountMap.get(tx.destination_account_id) ?? ""
      : "",
    tx.amount,
    txStatusLabelID(tx.status),
    tx.owner_confirmed ? "Ya" : "Tidak",
  ]);

  const lines = [headers, ...rows].map((row) =>
    row.map(escapeCsvCell).join(",")
  );
  // Prepend UTF-8 BOM so Microsoft Excel & Google Sheets preserve Indonesian text cleanly
  return `\uFEFF${lines.join("\r\n")}`;
}

export interface VaultBackupPayload {
  app: "EGO Personal AI";
  version: "1.0";
  exported_at: string;
  owner_email: string | null;
  data: VaultSnapshot;
}

export function vaultSnapshotToBackupJson(
  snapshot: VaultSnapshot,
  ownerEmail: string | null,
  exportedAt = new Date().toISOString()
): string {
  for (const collection of BACKUP_COLLECTIONS) {
    const rows = snapshot[collection] ?? [];
    if (rows.length > MAX_BACKUP_RECORDS_PER_COLLECTION) {
      throw new Error(
        `Cadangan tidak dibuat: koleksi "${collection}" berisi ${rows.length.toLocaleString("id-ID")} baris, melewati batas pemulihan ${MAX_BACKUP_RECORDS_PER_COLLECTION.toLocaleString("id-ID")} baris.`
      );
    }
  }

  const payload: VaultBackupPayload = {
    app: "EGO Personal AI",
    version: "1.0",
    exported_at: exportedAt,
    owner_email: ownerEmail,
    data: snapshot,
  };
  const json = JSON.stringify(payload, null, 2);
  const byteLength = new TextEncoder().encode(json).byteLength;
  if (byteLength > MAX_BACKUP_FILE_BYTES) {
    throw new Error(
      `Cadangan tidak dibuat: ukuran file ${(byteLength / (1024 * 1024)).toFixed(2)} MB melewati batas pemulihan 10 MB.`
    );
  }
  return json;
}

export function triggerBrowserDownload(
  filename: string,
  content: string,
  mimeType: string
): void {
  const blob = new Blob([content], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  link.style.display = "none";
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

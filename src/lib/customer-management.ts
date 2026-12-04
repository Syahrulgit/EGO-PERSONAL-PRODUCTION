export type CustomerApprovalStatus = "pending" | "approved" | "rejected";
export type CustomerStatusFilter = "all" | CustomerApprovalStatus;

export interface CustomerRecord {
  user_id: string;
  email: string;
  full_name: string;
  registered_at: string;
  approval_status: CustomerApprovalStatus;
  decided_at: string | null;
}

export interface CustomerSummaryCounts {
  total: number;
  pending: number;
  active: number;
  rejected: number;
}

export interface CustomerActivityItem {
  userId: string;
  displayName: string;
  email: string;
  status: CustomerApprovalStatus;
  actionLabel: string;
  timestamp: string;
  formattedDate: string;
}

export const CUSTOMER_STATUS_LABEL: Record<CustomerApprovalStatus, string> = {
  pending: "Menunggu persetujuan",
  approved: "Aktif",
  rejected: "Ditolak",
};

export function formatCustomerDate(
  value: string | null | undefined,
  options?: { withTime?: boolean; fallback?: string }
): string {
  const fallback = options?.fallback ?? "Tanggal tidak tersedia";
  if (!value) return fallback;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return fallback;

  return new Intl.DateTimeFormat("id-ID", {
    day: "2-digit",
    month: "short",
    year: "numeric",
    ...(options?.withTime
      ? { hour: "2-digit", minute: "2-digit" }
      : {}),
  }).format(date);
}

export function getCustomerDisplayName(customer: Pick<CustomerRecord, "full_name" | "email">): string {
  const trimmedName = customer.full_name?.trim();
  if (trimmedName) return trimmedName;
  const emailPrefix = customer.email?.split("@")[0]?.trim();
  return emailPrefix || "Pengguna EGO";
}

export function getCustomerInitials(name: string): string {
  const parts = name
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (parts.length === 0) return "EG";
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

export function summarizeCustomers(customers: CustomerRecord[]): CustomerSummaryCounts {
  let pending = 0;
  let active = 0;
  let rejected = 0;

  for (const customer of customers) {
    if (customer.approval_status === "pending") {
      pending += 1;
    } else if (customer.approval_status === "approved") {
      active += 1;
    } else if (customer.approval_status === "rejected") {
      rejected += 1;
    }
  }

  return {
    total: customers.length,
    pending,
    active,
    rejected,
  };
}

export function buildRecentCustomerActivity(
  customers: CustomerRecord[],
  limit = 2
): CustomerActivityItem[] {
  if (limit <= 0 || customers.length === 0) return [];

  const items = customers.map((customer) => {
    const regMs = Date.parse(customer.registered_at);
    const decMs = customer.decided_at ? Date.parse(customer.decided_at) : Number.NaN;
    const hasValidDecision =
      customer.approval_status !== "pending" &&
      Number.isFinite(decMs) &&
      (!Number.isFinite(regMs) || decMs >= regMs);

    const timestamp = hasValidDecision
      ? (customer.decided_at as string)
      : customer.registered_at;

    const actionLabel =
      customer.approval_status === "pending"
        ? "Menunggu persetujuan"
        : hasValidDecision
          ? customer.approval_status === "approved"
            ? "Disetujui"
            : "Akses ditolak"
          : customer.approval_status === "approved"
            ? "Akun aktif"
            : "Akses ditolak";

    const sortMs = Number.isFinite(Date.parse(timestamp))
      ? Date.parse(timestamp)
      : 0;

    return {
      sortMs,
      item: {
        userId: customer.user_id,
        displayName: getCustomerDisplayName(customer),
        email: customer.email,
        status: customer.approval_status,
        actionLabel,
        timestamp,
        formattedDate: formatCustomerDate(timestamp, { fallback: "Baru-baru ini" }),
      },
    };
  });

  items.sort((a, b) => b.sortMs - a.sortMs);
  return items.slice(0, limit).map((entry) => entry.item);
}

export function filterCustomers(
  customers: CustomerRecord[],
  query: string,
  statusFilter: CustomerStatusFilter = "all"
): CustomerRecord[] {
  const normalizedQuery = query.trim().toLowerCase();

  return customers.filter((customer) => {
    if (statusFilter !== "all" && customer.approval_status !== statusFilter) {
      return false;
    }
    if (!normalizedQuery) return true;

    const name = (customer.full_name ?? "").toLowerCase();
    const email = (customer.email ?? "").toLowerCase();
    const id = (customer.user_id ?? "").toLowerCase();
    return (
      name.includes(normalizedQuery) ||
      email.includes(normalizedQuery) ||
      id.includes(normalizedQuery)
    );
  });
}

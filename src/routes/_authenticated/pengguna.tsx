import { useNavigate, useSearch } from "@tanstack/react-router";
import {
  Check,
  ChevronRight,
  Clock3,
  Loader2,
  Mail,
  RefreshCw,
  Search,
  ShieldCheck,
  UserCheck,
  Users,
  X,
} from "lucide-react";
import { useEffect, useMemo, useRef, useState } from "react";
import { AppShell } from "../../components/ego/app-shell";
import { EgoStaggerSection } from "../../components/ego/ego-motion";
import { ModalSheet } from "../../components/ego/modal-sheet";
import {
  useOwnerCustomers,
  useSetCustomerApproval,
} from "../../lib/customer-hooks";
import {
  CUSTOMER_STATUS_LABEL,
  type CustomerApprovalStatus,
  type CustomerRecord,
  type CustomerStatusFilter,
  filterCustomers,
  formatCustomerDate,
  getCustomerDisplayName,
  getCustomerInitials,
  summarizeCustomers,
} from "../../lib/customer-management";
import { useAuthStatus } from "../../lib/queries";

function statusToneClasses(status: CustomerApprovalStatus): string {
  if (status === "pending") {
    return "bg-[#D4AF37]/15 text-[#85620A] dark:bg-[#D4AF37]/20 dark:text-[#E6C768]";
  }
  if (status === "approved") {
    return "bg-[#14B8A6]/12 text-[#0F766E] dark:bg-[#14B8A6]/20 dark:text-[#5EEAD4]";
  }
  return "bg-[#EF4444]/12 text-[#B91C1C] dark:bg-[#EF4444]/20 dark:text-[#FCA5A5]";
}

function StatusIcon({ status }: { status: CustomerApprovalStatus }) {
  if (status === "pending") {
    return <Clock3 className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />;
  }
  if (status === "approved") {
    return <ShieldCheck className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />;
  }
  return <X className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />;
}

function statusDescription(status: CustomerApprovalStatus): string {
  if (status === "pending") {
    return "Akun menunggu verifikasi dan persetujuan dari Owner utama sebelum dapat mengakses brankas EGO.";
  }
  if (status === "approved") {
    return "Akun pelanggan aktif dan memiliki izin akses standar ke brankas pribadinya.";
  }
  return "Permintaan akses akun ditolak oleh Owner utama. Anda masih dapat menyetujuinya kembali kapan saja.";
}

interface CustomerDetailContentProps {
  customer: CustomerRecord;
  isMutating: boolean;
  onApprove: (userId: string) => void;
  onReject: (userId: string) => void;
}

function CustomerDetailContent({
  customer,
  isMutating,
  onApprove,
  onReject,
}: CustomerDetailContentProps) {
  const displayName = getCustomerDisplayName(customer);
  const initials = getCustomerInitials(displayName);
  const isApproved = customer.approval_status === "approved";
  const isRejected = customer.approval_status === "rejected";

  return (
    <div className="space-y-5">
      <div className="flex items-start gap-3.5">
        <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl border border-[#D4AF37]/30 bg-[#101827] font-mono text-sm font-bold text-[#E6C768] dark:bg-[#162032]">
          {initials}
        </div>
        <div className="min-w-0 flex-1">
          <h3 className="truncate text-base font-bold text-[#101827] dark:text-white">
            {displayName}
          </h3>
          <p className="mt-0.5 flex items-center gap-1.5 break-all text-xs text-slate-500 dark:text-slate-400">
            <Mail className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />
            <span>{customer.email || "Email tidak tersedia"}</span>
          </p>
          <span
            className={`mt-2.5 inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-xs font-semibold ${statusToneClasses(
              customer.approval_status
            )}`}
          >
            <StatusIcon status={customer.approval_status} />
            <span>{CUSTOMER_STATUS_LABEL[customer.approval_status]}</span>
          </span>
        </div>
      </div>

      <p className="rounded-xl border border-slate-100 bg-slate-50/80 px-3.5 py-3 text-xs leading-relaxed text-slate-600 dark:border-[#1E293B] dark:bg-[#162032]/70 dark:text-slate-300">
        {statusDescription(customer.approval_status)}
      </p>

      <dl className="divide-y divide-slate-100 rounded-xl border border-slate-200 dark:divide-[#1E293B] dark:border-[#1E293B]">
        <div className="flex flex-col gap-1 px-3.5 py-2.5 sm:flex-row sm:items-center sm:justify-between">
          <dt className="text-xs font-medium text-slate-500 dark:text-slate-400">
            Tanggal Terdaftar
          </dt>
          <dd className="font-mono text-xs font-semibold tabular-nums text-[#101827] dark:text-white">
            {formatCustomerDate(customer.registered_at, { withTime: true })}
          </dd>
        </div>
        <div className="flex flex-col gap-1 px-3.5 py-2.5 sm:flex-row sm:items-center sm:justify-between">
          <dt className="text-xs font-medium text-slate-500 dark:text-slate-400">
            Keputusan Terakhir
          </dt>
          <dd className="font-mono text-xs font-semibold tabular-nums text-[#101827] dark:text-white">
            {formatCustomerDate(customer.decided_at, {
              withTime: true,
              fallback: "Belum ada keputusan",
            })}
          </dd>
        </div>
        <div className="flex flex-col gap-1 px-3.5 py-2.5">
          <dt className="text-xs font-medium text-slate-500 dark:text-slate-400">
            ID Pengguna
          </dt>
          <dd className="break-all font-mono text-[11px] text-slate-700 dark:text-slate-300">
            {customer.user_id}
          </dd>
        </div>
      </dl>

      <div className="flex flex-wrap items-center gap-2.5 pt-1">
        {!isApproved ? (
          <button
            type="button"
            disabled={isMutating}
            onClick={() => onApprove(customer.user_id)}
            className="ego-pressable inline-flex min-h-[42px] flex-1 items-center justify-center gap-1.5 rounded-xl bg-[#14B8A6] px-4 py-2 text-xs font-bold text-white transition-colors hover:bg-[#0F9488] disabled:opacity-50 whitespace-nowrap"
          >
            {isMutating ? (
              <Loader2 className="h-3.5 w-3.5 animate-spin" aria-hidden="true" />
            ) : (
              <Check className="h-3.5 w-3.5" aria-hidden="true" />
            )}
            <span>Setujui</span>
          </button>
        ) : null}
        {!isRejected ? (
          <button
            type="button"
            disabled={isMutating}
            onClick={() => onReject(customer.user_id)}
            className="ego-pressable inline-flex min-h-[42px] flex-1 items-center justify-center gap-1.5 rounded-xl border border-[#EF4444]/35 px-4 py-2 text-xs font-semibold text-[#B91C1C] transition-colors hover:bg-[#EF4444]/5 disabled:opacity-50 whitespace-nowrap dark:text-[#FCA5A5]"
          >
            {isMutating ? (
              <Loader2 className="h-3.5 w-3.5 animate-spin" aria-hidden="true" />
            ) : (
              <X className="h-3.5 w-3.5" aria-hidden="true" />
            )}
            <span>Tolak akses</span>
          </button>
        ) : null}
      </div>
    </div>
  );
}

export function ManajemenPenggunaPage() {
  const navigate = useNavigate();
  const routeSearch = useSearch({ from: "/_authenticated/pengguna" });
  const { data: auth, isLoading: authLoading } = useAuthStatus();
  const isCanonicalOwner = Boolean(auth?.isCanonicalOwner);

  useEffect(() => {
    if (!authLoading && auth && !auth.isCanonicalOwner) {
      void navigate({ to: "/", replace: true });
    }
  }, [auth, authLoading, navigate]);

  const customersQuery = useOwnerCustomers(isCanonicalOwner);
  const approvalMutation = useSetCustomerApproval();

  const [searchQuery, setSearchQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState<CustomerStatusFilter>(
    routeSearch.status ?? "all"
  );
  const [selectedUserId, setSelectedUserId] = useState<string | null>(null);
  const [mobileDetailOpen, setMobileDetailOpen] = useState(false);
  const searchInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    setStatusFilter(routeSearch.status ?? "all");
    if (routeSearch.fokus === "daftar") {
      searchInputRef.current?.focus();
    }
  }, [routeSearch.fokus, routeSearch.status]);

  const customers = useMemo(
    () => customersQuery.data ?? [],
    [customersQuery.data]
  );
  const summary = useMemo(() => summarizeCustomers(customers), [customers]);
  const filteredCustomers = useMemo(
    () => filterCustomers(customers, searchQuery, statusFilter),
    [customers, searchQuery, statusFilter]
  );

  const selectedCustomer = useMemo(() => {
    if (filteredCustomers.length === 0 && customers.length === 0) return null;
    if (selectedUserId) {
      const match = customers.find((c) => c.user_id === selectedUserId);
      if (match) return match;
    }
    return filteredCustomers[0] ?? customers[0] ?? null;
  }, [customers, filteredCustomers, selectedUserId]);

  if (authLoading || !isCanonicalOwner) {
    return (
      <div className="flex min-h-[50vh] items-center justify-center text-sm text-slate-500 dark:text-slate-400">
        <Loader2 className="mr-2 h-4 w-4 animate-spin text-[#D4AF37]" />
        <span>Memverifikasi akses Owner...</span>
      </div>
    );
  }

  function handleSelectCustomer(userId: string, openMobileSheet = false) {
    setSelectedUserId(userId);
    if (openMobileSheet && typeof window !== "undefined") {
      if (window.matchMedia("(max-width: 1023px)").matches) {
        setMobileDetailOpen(true);
      }
    }
  }

  function handleApprove(userId: string) {
    setSelectedUserId(userId);
    approvalMutation.mutate({ userId, status: "approved" });
  }

  function handleReject(userId: string) {
    setSelectedUserId(userId);
    approvalMutation.mutate({ userId, status: "rejected" });
  }

  const filterTabs: {
    value: CustomerStatusFilter;
    label: string;
    count: number;
  }[] = [
    { value: "all", label: "Semua", count: summary.total },
    { value: "pending", label: "Menunggu", count: summary.pending },
    { value: "approved", label: "Aktif", count: summary.active },
    { value: "rejected", label: "Ditolak", count: summary.rejected },
  ];

  return (
    <AppShell
      title="Manajemen Pengguna"
      subtitle="Ringkasan akun terdaftar, detail pengguna, dan persetujuan akses platform"
    >
      <div className="space-y-4 sm:space-y-5">
        {/* Metric Strip: 3 single-level KPI cards */}
        <EgoStaggerSection index={0}>
          <section
            aria-label="Statistik pengguna"
            className="grid grid-cols-3 gap-2 sm:gap-3"
          >
            <div className="rounded-2xl border border-[#D4AF37]/30 bg-white p-3 shadow-xs sm:p-4 dark:border-[#D4AF37]/25 dark:bg-[#101827]">
              <div className="flex items-center justify-between gap-2">
                <p className="text-[11px] font-semibold text-slate-500 sm:text-xs dark:text-slate-400">
                  <span className="sm:hidden">Total</span>
                  <span className="hidden sm:inline">Seluruh Pengguna</span>
                </p>
                <Users className="hidden h-4 w-4 text-[#D4AF37] sm:block" aria-hidden="true" />
              </div>
              <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] sm:mt-2 sm:text-2xl dark:text-white">
                {summary.total}
              </p>
            </div>

            <div className="rounded-2xl border border-[#14B8A6]/30 bg-white p-3 shadow-xs sm:p-4 dark:border-[#14B8A6]/25 dark:bg-[#101827]">
              <div className="flex items-center justify-between gap-2">
                <p className="text-[11px] font-semibold text-[#0F766E] sm:text-xs dark:text-[#5EEAD4]">
                  <span className="sm:hidden">Aktif</span>
                  <span className="hidden sm:inline">Pengguna Aktif</span>
                </p>
                <UserCheck
                  className="hidden h-4 w-4 text-[#14B8A6] sm:block"
                  aria-hidden="true"
                />
              </div>
              <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] sm:mt-2 sm:text-2xl dark:text-white">
                {summary.active}
              </p>
            </div>

            <div className="rounded-2xl border border-[#D4AF37]/30 bg-white p-3 shadow-xs sm:p-4 dark:border-[#D4AF37]/25 dark:bg-[#101827]">
              <div className="flex items-center justify-between gap-2">
                <p className="text-[11px] font-semibold text-[#85620A] sm:text-xs dark:text-[#E6C768]">
                  <span className="sm:hidden">Menunggu</span>
                  <span className="hidden sm:inline">Menunggu Persetujuan</span>
                </p>
                <Clock3 className="hidden h-4 w-4 text-[#D4AF37] sm:block" aria-hidden="true" />
              </div>
              <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] sm:mt-2 sm:text-2xl dark:text-white">
                {summary.pending}
              </p>
            </div>
          </section>
        </EgoStaggerSection>

        {/* Search & Filter Controls */}
        <EgoStaggerSection index={1}>
          <section
            aria-label="Pencarian dan filter pengguna"
            className="flex flex-col gap-3 rounded-2xl border border-slate-200 bg-white p-4 shadow-xs dark:border-[#1E293B] dark:bg-[#101827] sm:flex-row sm:items-center sm:justify-between"
          >
            <div className="relative flex-1">
              <label htmlFor="ego-user-search" className="sr-only">
                Cari pengguna berdasarkan nama, email, atau ID
              </label>
              <Search
                className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-400"
                aria-hidden="true"
              />
              <input
                ref={searchInputRef}
                id="ego-user-search"
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Cari nama, email, atau ID pengguna..."
                className="min-h-[42px] w-full rounded-xl border border-slate-200 bg-slate-50/60 py-2 pr-9 pl-10 text-sm text-[#101827] placeholder:text-slate-400 focus:border-[#D4AF37] focus:bg-white focus:outline-none dark:border-[#334155] dark:bg-[#0B111E] dark:text-white dark:placeholder:text-slate-500 dark:focus:border-[#D4AF37]"
              />
              {searchQuery ? (
                <button
                  type="button"
                  onClick={() => setSearchQuery("")}
                  aria-label="Hapus kata kunci pencarian"
                  className="absolute top-1/2 right-2 flex h-7 w-7 -translate-y-1/2 items-center justify-center rounded-lg text-slate-400 hover:bg-slate-200/70 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-white"
                >
                  <X className="h-3.5 w-3.5" aria-hidden="true" />
                </button>
              ) : null}
            </div>

            <div
              role="group"
              aria-label="Filter status akun"
              className="flex flex-wrap items-center gap-1.5"
            >
              {filterTabs.map((tab) => {
                const active = statusFilter === tab.value;
                return (
                  <button
                    key={tab.value}
                    type="button"
                    aria-pressed={active}
                    onClick={() => setStatusFilter(tab.value)}
                    className={`min-h-[38px] rounded-xl border px-3 py-1.5 text-xs font-semibold transition-colors whitespace-nowrap ${
                      active
                        ? "border-[#D4AF37]/50 bg-[#101827] text-[#E6C768] dark:bg-[#D4AF37] dark:text-[#101827]"
                        : "border-slate-200 bg-white text-slate-600 hover:border-[#D4AF37]/35 hover:text-[#101827] dark:border-[#334155] dark:bg-[#162032] dark:text-slate-300 dark:hover:text-white"
                    }`}
                  >
                    {tab.label}{" "}
                    <span className="ml-1 font-mono tabular-nums opacity-80">
                      {tab.count}
                    </span>
                  </button>
                );
              })}
            </div>
          </section>
        </EgoStaggerSection>

        {/* Master-Detail Content */}
        <EgoStaggerSection index={2}>
          {customersQuery.isLoading ? (
            <div className="flex items-center gap-2 rounded-2xl border border-slate-200 bg-white p-6 text-sm text-slate-500 dark:border-[#1E293B] dark:bg-[#101827] dark:text-slate-400">
              <Loader2 className="h-4 w-4 animate-spin text-[#D4AF37]" />
              <span>Memuat daftar pengguna...</span>
            </div>
          ) : customersQuery.isError ? (
            <div
              role="alert"
              className="rounded-2xl border border-[#EF4444]/25 bg-[#EF4444]/5 p-5 text-sm text-[#B91C1C] dark:bg-[#EF4444]/10 dark:text-[#FCA5A5]"
            >
              Daftar pengguna belum dapat dimuat.{" "}
              {customersQuery.error instanceof Error
                ? customersQuery.error.message
                : ""}
            </div>
          ) : (
            <div className="grid gap-5 lg:grid-cols-12 lg:items-start">
              {/* User List */}
              <section
                aria-label="Daftar pengguna"
                className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-xs dark:border-[#1E293B] dark:bg-[#101827] lg:col-span-7"
              >
                <div className="flex items-center justify-between gap-2 border-b border-slate-100 px-4 py-3 dark:border-[#1E293B] sm:px-5">
                  <div className="flex items-baseline gap-2">
                    <h2 className="text-sm font-bold text-[#101827] dark:text-white">
                      Daftar Pengguna
                    </h2>
                    <span className="font-mono text-xs tabular-nums text-slate-500 dark:text-slate-400">
                      {filteredCustomers.length} dari {summary.total}
                    </span>
                  </div>
                  <button
                    type="button"
                    onClick={() => void customersQuery.refetch()}
                    disabled={customersQuery.isFetching}
                    className="ego-pressable inline-flex min-h-[36px] items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700 transition-colors hover:border-[#D4AF37]/50 hover:text-[#101827] disabled:opacity-50 whitespace-nowrap shrink-0 dark:border-[#334155] dark:bg-[#162032] dark:text-slate-200 dark:hover:text-white"
                  >
                    <RefreshCw
                      className={`h-3.5 w-3.5 ${
                        customersQuery.isFetching ? "animate-spin" : ""
                      }`}
                      aria-hidden="true"
                    />
                    <span>Segarkan</span>
                  </button>
                </div>

                {filteredCustomers.length === 0 ? (
                  <div className="px-5 py-10 text-center">
                    <p className="text-sm font-semibold text-[#101827] dark:text-white">
                      {customers.length === 0
                        ? "Belum ada pengguna terdaftar"
                        : "Tidak ada pengguna yang cocok"}
                    </p>
                    <p className="mt-1 text-xs text-slate-500 dark:text-slate-400">
                      {customers.length === 0
                        ? "Pengguna baru yang mendaftar ke platform akan tampil di sini."
                        : "Coba ubah kata kunci pencarian atau filter status akun."}
                    </p>
                  </div>
                ) : (
                  <div className="divide-y divide-slate-100 dark:divide-[#1E293B]">
                    {filteredCustomers.map((customer) => {
                      const displayName = getCustomerDisplayName(customer);
                      const initials = getCustomerInitials(displayName);
                      const isSelected =
                        selectedCustomer?.user_id === customer.user_id;
                      const isApproved = customer.approval_status === "approved";
                      const isRejected = customer.approval_status === "rejected";

                      return (
                        <article
                          key={customer.user_id}
                          className={`flex flex-col gap-3 px-4 py-4 transition-colors sm:px-5 ${
                            isSelected
                              ? "bg-[#D4AF37]/[0.06] dark:bg-[#D4AF37]/[0.08]"
                              : "hover:bg-slate-50/70 dark:hover:bg-white/[0.02]"
                          }`}
                        >
                          <div className="flex items-start justify-between gap-3">
                            <button
                              type="button"
                              onClick={() =>
                                handleSelectCustomer(customer.user_id, true)
                              }
                              aria-label={`Lihat detail ${displayName}`}
                              aria-pressed={isSelected}
                              className="flex min-w-0 flex-1 items-start gap-3 text-left"
                            >
                              <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-[#D4AF37]/25 bg-[#101827] font-mono text-xs font-bold text-[#E6C768] dark:bg-[#162032]">
                                {initials}
                              </div>
                              <div className="min-w-0 flex-1">
                                <div className="flex flex-wrap items-center gap-2">
                                  <p className="truncate text-sm font-bold text-[#101827] dark:text-white">
                                    {displayName}
                                  </p>
                                  <span
                                    className={`inline-flex items-center gap-1 rounded-lg px-2 py-0.5 text-[11px] font-semibold ${statusToneClasses(
                                      customer.approval_status
                                    )}`}
                                  >
                                    <StatusIcon
                                      status={customer.approval_status}
                                    />
                                    <span>
                                      {
                                        CUSTOMER_STATUS_LABEL[
                                          customer.approval_status
                                        ]
                                      }
                                    </span>
                                  </span>
                                </div>
                                <p className="mt-1 break-all text-xs text-slate-600 dark:text-slate-300">
                                  {customer.email}
                                </p>
                                <p className="mt-1 text-[11px] text-slate-400 dark:text-slate-500">
                                  Terdaftar{" "}
                                  {formatCustomerDate(customer.registered_at)}
                                </p>
                              </div>
                            </button>

                            <button
                              type="button"
                              onClick={() => {
                                setSelectedUserId(customer.user_id);
                                setMobileDetailOpen(true);
                              }}
                              aria-label={`Buka detail ${displayName}`}
                              className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-xl text-slate-400 hover:bg-slate-100 hover:text-[#101827] lg:hidden dark:hover:bg-[#162032] dark:hover:text-white"
                            >
                              <ChevronRight
                                className="h-4 w-4"
                                aria-hidden="true"
                              />
                            </button>
                          </div>

                          <div className="flex flex-wrap items-center gap-2 pl-13">
                            {!isApproved ? (
                              <button
                                type="button"
                                disabled={approvalMutation.isPending}
                                onClick={() => handleApprove(customer.user_id)}
                                className="ego-pressable inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl bg-[#14B8A6] px-3 py-1.5 text-xs font-bold text-white transition-colors hover:bg-[#0F9488] disabled:opacity-50 whitespace-nowrap"
                              >
                                <Check
                                  className="h-3.5 w-3.5"
                                  aria-hidden="true"
                                />
                                <span>Setujui</span>
                              </button>
                            ) : null}
                            {!isRejected ? (
                              <button
                                type="button"
                                disabled={approvalMutation.isPending}
                                onClick={() => handleReject(customer.user_id)}
                                className="ego-pressable inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl border border-[#EF4444]/30 px-3 py-1.5 text-xs font-semibold text-[#B91C1C] transition-colors hover:bg-[#EF4444]/5 disabled:opacity-50 whitespace-nowrap dark:text-[#FCA5A5]"
                              >
                                <X
                                  className="h-3.5 w-3.5"
                                  aria-hidden="true"
                                />
                                <span>Tolak akses</span>
                              </button>
                            ) : null}
                          </div>
                        </article>
                      );
                    })}
                  </div>
                )}
              </section>

              {/* Desktop Detail Inspector */}
              <aside
                aria-label="Detail pengguna"
                className="hidden rounded-2xl border border-[#D4AF37]/25 bg-white p-5 shadow-xs lg:sticky lg:top-20 lg:col-span-5 lg:block dark:border-[#D4AF37]/20 dark:bg-[#101827]"
              >
                <div className="mb-4 flex items-center justify-between border-b border-slate-100 pb-3 dark:border-[#1E293B]">
                  <h2 className="text-sm font-bold text-[#101827] dark:text-white">
                    Detail Pengguna
                  </h2>
                  <span className="text-[11px] font-medium text-slate-400 dark:text-slate-500">
                    Kontrol Owner
                  </span>
                </div>

                {selectedCustomer ? (
                  <CustomerDetailContent
                    customer={selectedCustomer}
                    isMutating={approvalMutation.isPending}
                    onApprove={handleApprove}
                    onReject={handleReject}
                  />
                ) : (
                  <p className="py-8 text-center text-xs text-slate-500 dark:text-slate-400">
                    Pilih salah satu pengguna dari daftar untuk melihat detail akunnya.
                  </p>
                )}
              </aside>
            </div>
          )}
        </EgoStaggerSection>
      </div>

      {/* Mobile Detail ModalSheet */}
      <ModalSheet
        open={mobileDetailOpen && Boolean(selectedCustomer)}
        onClose={() => setMobileDetailOpen(false)}
        title="Detail Pengguna"
        subtitle={
          selectedCustomer
            ? getCustomerDisplayName(selectedCustomer)
            : undefined
        }
      >
        {selectedCustomer ? (
          <CustomerDetailContent
            customer={selectedCustomer}
            isMutating={approvalMutation.isPending}
            onApprove={handleApprove}
            onReject={handleReject}
          />
        ) : null}
      </ModalSheet>
    </AppShell>
  );
}

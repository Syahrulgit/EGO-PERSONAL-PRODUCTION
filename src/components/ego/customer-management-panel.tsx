import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Check, Clock3, RefreshCw, ShieldCheck, Users, X } from "lucide-react";
import { toast } from "sonner";
import { supabase } from "../../lib/supabase";

type ApprovalStatus = "pending" | "approved" | "rejected";

interface CustomerRecord {
  user_id: string;
  email: string;
  full_name: string;
  registered_at: string;
  approval_status: ApprovalStatus;
  decided_at: string | null;
}

const statusLabel: Record<ApprovalStatus, string> = {
  pending: "Menunggu persetujuan",
  approved: "Aktif",
  rejected: "Ditolak",
};

function formatRegisteredDate(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "Tanggal tidak tersedia";
  return new Intl.DateTimeFormat("id-ID", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  }).format(date);
}

export function CustomerManagementPanel() {
  const queryClient = useQueryClient();
  const customersQuery = useQuery({
    queryKey: ["ego", "owner-customers"],
    enabled: Boolean(supabase),
    refetchInterval: 30_000,
    queryFn: async () => {
      if (!supabase) throw new Error("Koneksi Supabase belum tersedia.");
      const { data, error } = await supabase.rpc("owner_list_customers");
      if (error) throw new Error(error.message);
      return (data ?? []) as CustomerRecord[];
    },
  });

  const approvalMutation = useMutation({
    mutationFn: async (input: { userId: string; status: "approved" | "rejected" }) => {
      if (!supabase) throw new Error("Koneksi Supabase belum tersedia.");
      const { data, error } = await supabase.rpc("owner_set_customer_approval", {
        p_customer_id: input.userId,
        p_status: input.status,
      });
      if (error) throw new Error(error.message);
      return { status: data as ApprovalStatus, requestedStatus: input.status };
    },
    onSuccess: async ({ requestedStatus }) => {
      await queryClient.invalidateQueries({ queryKey: ["ego", "owner-customers"] });
      toast.success(
        requestedStatus === "approved"
          ? "Pelanggan berhasil disetujui."
          : "Akses pelanggan berhasil ditolak."
      );
    },
    onError: (error) => {
      toast.error(error instanceof Error ? error.message : "Gagal memperbarui persetujuan.");
    },
  });

  const customers = customersQuery.data ?? [];
  const pendingCount = customers.filter((customer) => customer.approval_status === "pending").length;
  const activeCount = customers.filter((customer) => customer.approval_status === "approved").length;

  return (
    <section
      aria-label="Manajemen pelanggan EGO"
      className="rounded-3xl border border-[#D4AF37]/30 bg-white p-5 shadow-xs dark:border-[#D4AF37]/25 dark:bg-[#101827] sm:p-6"
    >
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="flex items-center gap-3">
          <div className="flex h-11 w-11 items-center justify-center rounded-2xl border border-[#D4AF37]/30 bg-[#D4AF37]/10 text-[#9A7411] dark:text-[#E6C768]">
            <Users className="h-5 w-5" aria-hidden="true" />
          </div>
          <div>
            <h2 className="text-base font-bold text-[#101827] dark:text-white">Manajemen Pelanggan</h2>
            <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">
              Persetujuan akses pelanggan oleh Owner
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={() => void customersQuery.refetch()}
          disabled={customersQuery.isFetching}
          className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-slate-200 px-3 py-2 text-xs font-semibold text-slate-600 transition-colors hover:border-[#D4AF37]/50 hover:text-[#101827] disabled:opacity-50 dark:border-[#334155] dark:text-slate-300 dark:hover:text-white"
        >
          <RefreshCw className={`h-3.5 w-3.5 ${customersQuery.isFetching ? "animate-spin" : ""}`} />
          Segarkan
        </button>
      </div>

      <div className="mt-4 grid grid-cols-2 gap-3">
        <div className="rounded-2xl border border-[#FF4DDE]/25 bg-[#FF4DDE]/5 px-4 py-3 dark:bg-[#FF4DDE]/10">
          <p className="text-[11px] font-semibold text-[#A21CAF] dark:text-[#FF9EEA]">Menunggu</p>
          <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] dark:text-white">{pendingCount}</p>
        </div>
        <div className="rounded-2xl border border-[#14B8A6]/25 bg-[#14B8A6]/5 px-4 py-3 dark:bg-[#14B8A6]/10">
          <p className="text-[11px] font-semibold text-[#0F766E] dark:text-[#5EEAD4]">Pelanggan Aktif</p>
          <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] dark:text-white">{activeCount}</p>
        </div>
      </div>

      {customersQuery.isLoading ? (
        <div className="mt-4 flex items-center gap-2 py-5 text-sm text-slate-500 dark:text-slate-400">
          <RefreshCw className="h-4 w-4 animate-spin" /> Memuat daftar pelanggan...
        </div>
      ) : customersQuery.isError ? (
        <div role="alert" className="mt-4 rounded-xl border border-[#EF4444]/25 bg-[#EF4444]/5 px-3.5 py-3 text-xs text-[#B91C1C] dark:text-[#FCA5A5]">
          Daftar pelanggan belum dapat dimuat. Pastikan migrasi persetujuan Owner sudah diterapkan. {customersQuery.error instanceof Error ? customersQuery.error.message : ""}
        </div>
      ) : customers.length === 0 ? (
        <div className="mt-4 rounded-2xl border border-dashed border-slate-200 px-4 py-7 text-center text-sm text-slate-500 dark:border-[#334155] dark:text-slate-400">
          Belum ada pelanggan terdaftar.
        </div>
      ) : (
        <div className="mt-4 divide-y divide-slate-100 dark:divide-[#253247]">
          {customers.map((customer) => {
            const pending = customer.approval_status === "pending";
            const approved = customer.approval_status === "approved";
            return (
              <article key={customer.user_id} className="flex flex-col gap-3 py-4 first:pt-1 last:pb-1 sm:flex-row sm:items-center sm:justify-between">
                <div className="min-w-0">
                  <div className="flex flex-wrap items-center gap-2">
                    <p className="truncate text-sm font-semibold text-[#101827] dark:text-white">{customer.full_name || "Pelanggan EGO"}</p>
                    <span className={`inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[10px] font-semibold ${
                      pending
                        ? "bg-[#FF4DDE]/10 text-[#A21CAF] dark:text-[#FF9EEA]"
                        : approved
                          ? "bg-[#14B8A6]/10 text-[#0F766E] dark:text-[#5EEAD4]"
                          : "bg-[#EF4444]/10 text-[#B91C1C] dark:text-[#FCA5A5]"
                    }`}>
                      {pending ? <Clock3 className="h-3 w-3" /> : approved ? <ShieldCheck className="h-3 w-3" /> : <X className="h-3 w-3" />}
                      {statusLabel[customer.approval_status]}
                    </span>
                  </div>
                  <p className="mt-1 break-all text-xs text-slate-500 dark:text-slate-400">{customer.email}</p>
                  <p className="mt-1 text-[11px] text-slate-400 dark:text-slate-500">Terdaftar {formatRegisteredDate(customer.registered_at)}</p>
                </div>
                <div className="flex shrink-0 flex-wrap items-center gap-2">
                  {!approved ? (
                    <button
                      type="button"
                      disabled={approvalMutation.isPending}
                      onClick={() => approvalMutation.mutate({ userId: customer.user_id, status: "approved" })}
                      className="inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl bg-[#14B8A6] px-3 py-2 text-xs font-bold text-white transition-colors hover:bg-[#0F9488] disabled:opacity-50"
                    >
                      <Check className="h-3.5 w-3.5" /> Setujui
                    </button>
                  ) : null}
                  {customer.approval_status !== "rejected" ? (
                    <button
                      type="button"
                      disabled={approvalMutation.isPending}
                      onClick={() => approvalMutation.mutate({ userId: customer.user_id, status: "rejected" })}
                      className="inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl border border-[#EF4444]/30 px-3 py-2 text-xs font-semibold text-[#B91C1C] transition-colors hover:bg-[#EF4444]/5 disabled:opacity-50 dark:text-[#FCA5A5]"
                    >
                      <X className="h-3.5 w-3.5" /> Tolak akses
                    </button>
                  ) : null}
                </div>
              </article>
            );
          })}
        </div>
      )}
    </section>
  );
}

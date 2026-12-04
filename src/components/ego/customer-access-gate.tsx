import { LogOut, RefreshCw, ShieldCheck } from "lucide-react";
import { useQueryClient } from "@tanstack/react-query";
import { useLogoutOwner, egoKeys } from "../../lib/queries";

export function CustomerAccessGate({
  status,
}: {
  status: "pending" | "rejected" | "unknown";
}) {
  const queryClient = useQueryClient();
  const logout = useLogoutOwner();
  const pending = status === "pending" || status === "unknown";

  return (
    <main className="flex min-h-screen items-center justify-center bg-[#F6F7FB] px-4 py-10 dark:bg-[#0B111E]">
      <section className="w-full max-w-md rounded-3xl border border-[#D4AF37]/30 bg-white p-6 text-center shadow-xl shadow-[#101827]/5 dark:bg-[#101827]">
        <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-2xl border border-[#D4AF37]/30 bg-[#D4AF37]/10 text-[#9A7411] dark:text-[#E6C768]">
          <ShieldCheck className="h-7 w-7" aria-hidden="true" />
        </div>
        <h1 className="mt-5 text-xl font-bold text-[#101827] dark:text-white">
          {pending ? "Menunggu Persetujuan Owner" : "Akses Belum Disetujui"}
        </h1>
        <p className="mt-2 text-sm leading-relaxed text-slate-600 dark:text-slate-300">
          {pending
            ? "Pendaftaran Anda sudah diterima. Dashboard dan data keuangan akan terbuka setelah Owner EGO menyetujui akun Anda."
            : "Owner EGO belum memberikan akses ke akun ini. Silakan hubungi Owner apabila Anda merasa ini adalah kesalahan."}
        </p>
        <div className="mt-5 rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3 text-xs text-slate-500 dark:border-[#334155] dark:bg-[#0B111E] dark:text-slate-400">
          Status akun: <strong className="font-semibold text-[#101827] dark:text-white">{pending ? "Menunggu pemeriksaan" : "Ditolak"}</strong>
        </div>
        {pending ? (
          <button
            type="button"
            onClick={() => void queryClient.invalidateQueries({ queryKey: egoKeys.auth })}
            className="mt-5 inline-flex min-h-[44px] w-full items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-[#E6C768] to-[#D4AF37] px-4 py-2.5 text-sm font-bold text-[#101827]"
          >
            <RefreshCw className="h-4 w-4" /> Periksa Status Persetujuan
          </button>
        ) : null}
        <button
          type="button"
          disabled={logout.isPending}
          onClick={() => logout.mutate()}
          className="mt-3 inline-flex min-h-[44px] w-full items-center justify-center gap-2 rounded-xl border border-slate-200 px-4 py-2.5 text-sm font-semibold text-slate-600 transition-colors hover:bg-slate-50 disabled:opacity-50 dark:border-[#334155] dark:text-slate-300 dark:hover:bg-[#162032]"
        >
          <LogOut className="h-4 w-4" /> Keluar
        </button>
      </section>
    </main>
  );
}

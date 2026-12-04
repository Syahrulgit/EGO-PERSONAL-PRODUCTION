import { Link } from "@tanstack/react-router";
import {
  ArrowRight,
  Clock3,
  ShieldCheck,
  UserCheck,
  Users,
  X,
} from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { useOwnerCustomers } from "../../lib/customer-hooks";
import {
  buildRecentCustomerActivity,
  summarizeCustomers,
} from "../../lib/customer-management";
import { triggerSignatureFeedback } from "./ego-motion";

export function OwnerUsersQuickMenuButton() {
  const [open, setOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement | null>(null);
  const customersQuery = useOwnerCustomers(true);
  const summary = summarizeCustomers(customersQuery.data ?? []);

  useEffect(() => {
    if (!open) return;

    function handlePointerDown(event: PointerEvent) {
      if (
        containerRef.current &&
        !containerRef.current.contains(event.target as Node)
      ) {
        setOpen(false);
      }
    }

    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        setOpen(false);
      }
    }

    document.addEventListener("pointerdown", handlePointerDown);
    window.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("pointerdown", handlePointerDown);
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [open]);

  return (
    <div ref={containerRef} className="relative inline-flex shrink-0">
      <button
        type="button"
        onClick={(e) => {
          triggerSignatureFeedback(e.currentTarget, "toggle", e);
          setOpen((prev) => !prev);
        }}
        aria-label="Menu pengguna Owner"
        aria-haspopup="menu"
        aria-expanded={open}
        title="Menu Pengguna"
        className={`ego-pressable inline-flex h-[40px] w-[40px] shrink-0 items-center justify-center rounded-xl border transition-colors sm:h-[38px] sm:w-[38px] ${
          open
            ? "border-[#D4AF37] bg-[#101827] text-[#E6C768] dark:bg-[#D4AF37] dark:text-[#101827]"
            : "border-[#D4AF37]/40 bg-white text-[#101827] hover:border-[#D4AF37] hover:bg-[#D4AF37]/10 dark:border-[#D4AF37]/35 dark:bg-[#162032] dark:text-[#E6C768] dark:hover:bg-[#1E293B]"
        }`}
      >
        <Users className="h-[21px] w-[21px]" aria-hidden="true" />
      </button>

      {open ? (
        <div
          role="menu"
          aria-label="Menu Pengguna"
          className="absolute top-full right-0 z-[85] mt-2 w-60 overflow-hidden rounded-2xl border border-[#D4AF37]/35 bg-white p-1.5 shadow-xl shadow-[#101827]/15 dark:border-[#D4AF37]/30 dark:bg-[#101827] dark:shadow-black/50"
        >
          <Link
            to="/pengguna"
            search={{ status: undefined, fokus: undefined }}
            role="menuitem"
            onClick={() => setOpen(false)}
            className="flex min-h-[42px] items-center gap-2.5 rounded-xl px-3 py-2 text-xs font-semibold text-[#101827] transition-colors hover:bg-[#D4AF37]/12 dark:text-slate-100 dark:hover:bg-white/[0.06]"
          >
            <Users
              className="h-4 w-4 shrink-0 text-[#B8901F] dark:text-[#E6C768]"
              aria-hidden="true"
            />
            <span>Manajemen Pengguna</span>
          </Link>

          <Link
            to="/pengguna"
            search={{ status: "pending", fokus: undefined }}
            role="menuitem"
            onClick={() => setOpen(false)}
            className="flex min-h-[42px] items-center justify-between gap-2 rounded-xl px-3 py-2 text-xs font-semibold text-[#101827] transition-colors hover:bg-[#D4AF37]/12 dark:text-slate-100 dark:hover:bg-white/[0.06]"
          >
            <span className="flex items-center gap-2.5">
              <UserCheck
                className="h-4 w-4 shrink-0 text-[#0F766E] dark:text-[#5EEAD4]"
                aria-hidden="true"
              />
              <span>Persetujuan Pengguna</span>
            </span>
            {summary.pending > 0 ? (
              <span className="rounded-md bg-[#D4AF37]/20 px-1.5 py-0.5 font-mono text-[11px] font-bold tabular-nums text-[#85620A] dark:text-[#E6C768]">
                {summary.pending}
              </span>
            ) : null}
          </Link>
        </div>
      ) : null}
    </div>
  );
}

interface OwnerUsersSummaryCardProps {
  embedded?: boolean;
  onNavigate?: () => void;
}

export function OwnerUsersSummaryCard({
  embedded = false,
  onNavigate,
}: OwnerUsersSummaryCardProps) {
  const customersQuery = useOwnerCustomers(true);
  const customers = customersQuery.data ?? [];
  const summary = summarizeCustomers(customers);
  const recentActivity = buildRecentCustomerActivity(customers, 3);

  return (
    <section
      aria-label="Ringkasan pengguna EGO"
      className={
        embedded
          ? "space-y-4"
          : "rounded-2xl border border-[#D4AF37]/30 bg-white px-4 py-4 shadow-xs dark:border-[#D4AF37]/25 dark:bg-[#101827] sm:px-5"
      }
    >
      <div className="grid grid-cols-3 gap-2.5">
        <div className="rounded-xl border border-[#D4AF37]/25 bg-slate-50/70 p-3 dark:border-[#D4AF37]/20 dark:bg-[#162032]">
          <p className="text-[11px] font-semibold text-slate-500 dark:text-slate-400">
            Total
          </p>
          <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] dark:text-white">
            {customersQuery.isLoading ? "—" : summary.total}
          </p>
        </div>
        <div className="rounded-xl border border-[#14B8A6]/25 bg-[#14B8A6]/5 p-3 dark:border-[#14B8A6]/20 dark:bg-[#14B8A6]/10">
          <p className="text-[11px] font-semibold text-[#0F766E] dark:text-[#5EEAD4]">
            Aktif
          </p>
          <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] dark:text-white">
            {customersQuery.isLoading ? "—" : summary.active}
          </p>
        </div>
        <div className="rounded-xl border border-[#D4AF37]/25 bg-[#D4AF37]/5 p-3 dark:border-[#D4AF37]/20 dark:bg-[#D4AF37]/10">
          <p className="text-[11px] font-semibold text-[#85620A] dark:text-[#E6C768]">
            Menunggu
          </p>
          <p className="mt-1 font-mono text-xl font-bold tabular-nums text-[#101827] dark:text-white">
            {customersQuery.isLoading ? "—" : summary.pending}
          </p>
        </div>
      </div>

      {customersQuery.isError ? (
        <p className="rounded-xl border border-[#EF4444]/25 bg-[#EF4444]/5 px-3 py-2.5 text-xs text-[#B91C1C] dark:text-[#FCA5A5]">
          Data pengguna belum dapat dimuat.
        </p>
      ) : !customersQuery.isLoading ? (
        <div className="border-t border-slate-100 pt-3 dark:border-[#1E293B]">
          <p className="mb-2 text-[11px] font-semibold tracking-wide text-slate-400 dark:text-slate-500">
            Aktivitas terbaru
          </p>
          {recentActivity.length === 0 ? (
            <p className="text-xs text-slate-500 dark:text-slate-400">
              Belum ada pengguna terdaftar.
            </p>
          ) : (
            <ul className="space-y-2">
              {recentActivity.map((item) => {
                const isPending = item.status === "pending";
                const isApproved = item.status === "approved";
                return (
                  <li
                    key={item.userId}
                    className="flex items-center justify-between gap-2 text-xs"
                  >
                    <span className="flex min-w-0 items-center gap-1.5 text-slate-700 dark:text-slate-200">
                      {isPending ? (
                        <Clock3
                          className="h-3.5 w-3.5 shrink-0 text-[#D4AF37]"
                          aria-hidden="true"
                        />
                      ) : isApproved ? (
                        <ShieldCheck
                          className="h-3.5 w-3.5 shrink-0 text-[#14B8A6]"
                          aria-hidden="true"
                        />
                      ) : (
                        <X
                          className="h-3.5 w-3.5 shrink-0 text-[#EF4444]"
                          aria-hidden="true"
                        />
                      )}
                      <span className="truncate font-semibold text-[#101827] dark:text-white">
                        {item.displayName}
                      </span>
                      <span
                        className="shrink-0 text-slate-400 dark:text-slate-500"
                        aria-hidden="true"
                      >
                        ·
                      </span>
                      <span className="truncate text-slate-500 dark:text-slate-400">
                        {item.actionLabel}
                      </span>
                    </span>
                    <span className="shrink-0 font-mono text-[11px] tabular-nums text-slate-400 dark:text-slate-500">
                      {item.formattedDate}
                    </span>
                  </li>
                );
              })}
            </ul>
          )}
        </div>
      ) : null}

      <div className="pt-1">
        <Link
          to="/pengguna"
          search={{ status: undefined, fokus: undefined }}
          onClick={onNavigate}
          className="ego-pressable inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-xl bg-[#101827] px-4 py-2 text-xs font-bold text-[#E6C768] transition-colors hover:bg-[#1E293B] dark:bg-[#D4AF37] dark:text-[#101827] dark:hover:bg-[#E6C768]"
        >
          <span>Buka Manajemen Pengguna</span>
          <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
        </Link>
      </div>
    </section>
  );
}

export { OwnerUsersSummaryCard as CustomerManagementPanel };

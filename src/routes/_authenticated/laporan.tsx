import { Link, useNavigate } from "@tanstack/react-router";
import {
  ArrowRight,
  Download,
  FileSpreadsheet,
  ShieldCheck,
  TrendingUp,
} from "lucide-react";
import { useMemo, useState } from "react";
import { toast } from "sonner";
import { AppShell } from "../../components/ego/app-shell";
import { CashflowChart } from "../../components/ego/cashflow-chart";
import { CategoryBreakdown } from "../../components/ego/category-breakdown";
import {
  EgoAnimatedBar,
  EgoCountUp,
  EgoStaggerSection,
} from "../../components/ego/ego-motion";
import { useTransactionSheet } from "../../components/ego/transaction-input-sheet";
import {
  transactionsToCsv,
  triggerBrowserDownload,
  vaultSnapshotToBackupJson,
} from "../../lib/export";
import {
  computeAverageMonthlyCashflow,
  computeEmergencyFundMonths,
  computeMonthlyCashflow,
  computeNetWorth,
  formatIDR,
  todayISO,
} from "../../lib/finance";
import { useAuthStatus, useVaultSnapshot } from "../../lib/queries";

export function LaporanPage() {
  const { data: auth } = useAuthStatus();
  const { data: vault, isLoading } = useVaultSnapshot(true);
  const { openTransactionSheet } = useTransactionSheet();
  const navigate = useNavigate();

  const [monthsCount, setMonthsCount] = useState<3 | 6 | 12>(6);
  const [breakdownType, setBreakdownType] = useState<"income" | "expense">(
    "expense"
  );

  const accounts = vault?.accounts ?? [];
  const transactions = vault?.transactions ?? [];
  const assets = vault?.assets ?? [];
  const debts = vault?.debts ?? [];

  const currentMonth = todayISO().slice(0, 7);
  const netWorth = useMemo(
    () => computeNetWorth(accounts, assets, debts),
    [accounts, assets, debts]
  );
  const currentCashflow = useMemo(
    () => computeMonthlyCashflow(transactions, currentMonth),
    [transactions, currentMonth]
  );
  const avgCashflow = useMemo(
    () => computeAverageMonthlyCashflow(transactions, monthsCount, currentMonth),
    [transactions, monthsCount, currentMonth]
  );
  const emergencyMonths = useMemo(
    () =>
      computeEmergencyFundMonths(
        netWorth.totalAccountBalance,
        avgCashflow.avgExpense
      ),
    [netWorth.totalAccountBalance, avgCashflow.avgExpense]
  );

  const grossWealth = Math.max(
    1,
    netWorth.totalAccountBalance + netWorth.totalAssetValue
  );
  const cashShare = Math.round(
    (netWorth.totalAccountBalance / grossWealth) * 100
  );
  const assetShare = Math.max(0, 100 - cashShare);
  const debtShare =
    netWorth.totalDebtBalance > 0
      ? Math.min(
          100,
          Math.round((netWorth.totalDebtBalance / grossWealth) * 100)
        )
      : 0;

  function handleExportCsv() {
    if (!vault) return;
    const csv = transactionsToCsv(vault.transactions, vault.accounts);
    triggerBrowserDownload(
      `ego-laporan-transaksi-${todayISO()}.csv`,
      csv,
      "text/csv;charset=utf-8;"
    );
    toast.success("Laporan transaksi (CSV) berhasil diunduh.");
  }

  function handleExportJson() {
    if (!vault) return;
    const json = vaultSnapshotToBackupJson(vault, auth?.owner?.email ?? null);
    triggerBrowserDownload(
      `ego-laporan-brankas-${todayISO()}.json`,
      json,
      "application/json;charset=utf-8;"
    );
    toast.success("Arsip lengkap brankas (JSON) berhasil diunduh.");
  }

  return (
    <AppShell
      title="Laporan Keuangan"
      subtitle="Ringkasan kondisi keuangan dan analisis dari data brankas aktual."
      action={
        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            disabled={!vault}
            onClick={handleExportCsv}
            aria-label="Unduh laporan CSV"
            className="ego-pressable inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-[#101827] transition-colors hover:border-[#D4AF37]/45 hover:bg-slate-50 disabled:opacity-50 dark:border-[#1E293B] dark:bg-[#101827] dark:text-slate-200 dark:hover:bg-[#162032]"
          >
            <FileSpreadsheet className="h-3.5 w-3.5 text-[#9A7411] dark:text-[#E6C768]" aria-hidden="true" />
            CSV
          </button>
          <button
            type="button"
            disabled={!vault}
            onClick={handleExportJson}
            className="ego-pressable inline-flex min-h-[38px] items-center gap-1.5 rounded-xl bg-gradient-to-r from-[#D4AF37] to-[#B8901F] px-3 py-1.5 text-xs font-semibold text-[#101827] shadow-sm shadow-[#D4AF37]/20 transition-all hover:brightness-105 disabled:opacity-50"
          >
            <Download className="h-3.5 w-3.5" aria-hidden="true" />
            Cadangan JSON
          </button>
        </div>
      }
    >
      {isLoading ? (
        <div className="space-y-4">
          <div className="h-40 animate-pulse rounded-3xl border border-slate-200 bg-white dark:border-[#1E293B] dark:bg-[#101827]" />
          <div className="h-72 animate-pulse rounded-3xl border border-slate-200 bg-white dark:border-[#1E293B] dark:bg-[#101827]" />
        </div>
      ) : (
        <div className="space-y-4">
          <EgoStaggerSection index={0}>
            <section className="overflow-hidden rounded-3xl border border-[#D4AF37]/30 bg-[#101827] p-4 text-white shadow-md shadow-[#101827]/10 sm:p-5">
              <div className="grid gap-4 sm:grid-cols-[1.2fr_1fr] sm:items-center">
                <div>
                  <p className="text-[10px] font-bold uppercase tracking-[0.16em] text-[#E6C768]">
                    Kekayaan Bersih
                  </p>
                  <p className="mt-1 font-mono text-2xl font-bold tabular-nums sm:text-3xl">
                    <EgoCountUp
                      value={netWorth.netWorth}
                      formatter={(v) => formatIDR(v)}
                    />
                  </p>
                  <p className="mt-1.5 flex items-center gap-1.5 text-[11px] text-[#E6C768]">
                    <TrendingUp className="h-3.5 w-3.5" aria-hidden="true" />
                    Saldo + Aset − Utang
                  </p>
                </div>
                <div className="grid grid-cols-2 gap-2 border-t border-white/10 pt-3 sm:border-l sm:border-t-0 sm:pl-4 sm:pt-0">
                  <div>
                    <p className="text-[10px] text-slate-300">Pemasukan rata-rata</p>
                    <p className="mt-1 font-mono text-sm font-bold text-[#2DD4BF]">
                      <EgoCountUp value={avgCashflow.avgIncome} formatter={(v) => formatIDR(v)} />
                    </p>
                    <p className="mt-1 text-[10px] text-slate-400">
                      Bulan ini {formatIDR(currentCashflow.income)}
                    </p>
                  </div>
                  <div>
                    <p className="text-[10px] text-slate-300">Pengeluaran rata-rata</p>
                    <p className="mt-1 font-mono text-sm font-bold text-[#F87171]">
                      <EgoCountUp value={avgCashflow.avgExpense} formatter={(v) => formatIDR(v)} />
                    </p>
                    <p className="mt-1 text-[10px] text-slate-400">
                      Bulan ini {formatIDR(currentCashflow.expense)}
                    </p>
                  </div>
                </div>
              </div>
              <div className="mt-3 flex flex-wrap items-center justify-between gap-2 border-t border-white/10 pt-3">
                <div className="flex items-center gap-2 text-[11px] text-slate-300">
                  <ShieldCheck className="h-3.5 w-3.5 text-[#E6C768]" aria-hidden="true" />
                  Ketahanan dana darurat
                  <span className="font-semibold text-white">
                    {emergencyMonths !== null ? `${emergencyMonths} bulan` : "Belum cukup data"}
                  </span>
                </div>
                <label className="flex items-center gap-1.5 text-[10px] text-slate-300">
                  Periode rata-rata
                  <select
                    value={monthsCount}
                    onChange={(event) => setMonthsCount(Number(event.target.value) as 3 | 6 | 12)}
                    className="rounded-lg border border-white/15 bg-[#1B2940] px-2 py-1 text-[11px] font-semibold text-white outline-none"
                  >
                    <option value={3}>3 bulan</option>
                    <option value={6}>6 bulan</option>
                    <option value={12}>12 bulan</option>
                  </select>
                </label>
              </div>
            </section>
          </EgoStaggerSection>

          <EgoStaggerSection index={1}>
            <section className="rounded-2xl border border-slate-200 bg-white p-4 dark:border-[#1E293B] dark:bg-[#101827]">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <h2 className="text-sm font-bold text-[#101827] dark:text-white">
                    Komposisi Keuangan
                  </h2>
                  <p className="text-[11px] text-slate-500 dark:text-slate-400">
                    Saldo, aset, dan sisa kewajiban
                  </p>
                </div>
                <Link
                  to="/aset"
                  className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#9A7411] hover:underline dark:text-[#E6C768]"
                >
                  Detail <ArrowRight className="h-3 w-3" aria-hidden="true" />
                </Link>
              </div>
              <div className="mt-3 flex h-2.5 overflow-hidden rounded-full bg-slate-100 dark:bg-[#0B111E]" aria-label="Komposisi saldo dan aset">
                <div className="bg-[#14B8A6]" style={{ width: `${cashShare}%` }} />
                <div className="bg-[#D4AF37]" style={{ width: `${assetShare}%` }} />
              </div>
              <div className="mt-3 grid grid-cols-3 gap-2">
                <div className="min-w-0">
                  <p className="text-[10px] text-slate-500 dark:text-slate-400">● Saldo ({cashShare}%)</p>
                  <p className="mt-0.5 truncate font-mono text-xs font-bold text-[#0D9488] dark:text-[#2DD4BF]">
                    {formatIDR(netWorth.totalAccountBalance)}
                  </p>
                </div>
                <div className="min-w-0">
                  <p className="text-[10px] text-slate-500 dark:text-slate-400">● Aset ({assetShare}%)</p>
                  <p className="mt-0.5 truncate font-mono text-xs font-bold text-[#9A7411] dark:text-[#E6C768]">
                    {formatIDR(netWorth.totalAssetValue)}
                  </p>
                </div>
                <div className="min-w-0">
                  <p className="text-[10px] text-slate-500 dark:text-slate-400">● Utang</p>
                  <p className="mt-0.5 truncate font-mono text-xs font-bold text-[#DC2626] dark:text-[#F87171]">
                    {formatIDR(netWorth.totalDebtBalance)}
                  </p>
                </div>
              </div>
              <div className="sr-only">
                <EgoAnimatedBar percentage={debtShare} barClassName="bg-[#EF4444]" />
              </div>
            </section>
          </EgoStaggerSection>

          <EgoStaggerSection index={2}>
            <section className="grid gap-4 lg:grid-cols-12">
              <div className="min-w-0 lg:col-span-7">
                <CashflowChart
                  transactions={transactions}
                  monthsCount={monthsCount}
                  onMonthsCountChange={setMonthsCount}
                  referenceMonth={currentMonth}
                  onAddTransaction={() => openTransactionSheet()}
                />
              </div>
              <div className="min-w-0 lg:col-span-5">
                <CategoryBreakdown
                  title="Distribusi Kategori"
                  subtitle="Pilih kategori untuk melihat transaksi terkait"
                  transactions={transactions}
                  type={breakdownType}
                  onTypeChange={setBreakdownType}
                  maxItems={7}
                  onAddTransaction={() => openTransactionSheet({ type: breakdownType })}
                  onSelectCategory={(cat, txType) => {
                    void navigate({
                      to: "/transaksi",
                      search: { kategori: cat, jenis: txType },
                    });
                  }}
                />
              </div>
            </section>
          </EgoStaggerSection>
        </div>
      )}
    </AppShell>
  );
}

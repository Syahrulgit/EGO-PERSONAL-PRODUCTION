import { Link, useRouterState } from "@tanstack/react-router";

const TABS = [
  { to: "/analitik", label: "Analitik & Proyeksi" },
  { to: "/laporan", label: "Laporan" },
] as const;

export function AnalysisSectionTabs() {
  const pathname = useRouterState({ select: (state) => state.location.pathname });

  return (
    <nav aria-label="Pusat Analisis" role="tablist" className="mb-5 grid grid-cols-2 gap-2 rounded-2xl border border-slate-200 bg-slate-100/80 p-1.5 dark:border-[#263449] dark:bg-[#0B111E]">
      {TABS.map((tab) => {
        const active = pathname.startsWith(tab.to);
        return (
          <Link
            key={tab.to}
            to={tab.to}
            role="tab"
            aria-selected={active}
            aria-current={active ? "page" : undefined}
            className={`flex min-h-10 items-center justify-center rounded-xl px-3 py-2 text-xs font-bold transition-colors ${active ? "bg-[#101827] text-[#E6C768] shadow-sm dark:bg-[#D4AF37]/15 dark:text-[#E6C768]" : "text-slate-600 hover:bg-white hover:text-[#101827] dark:text-slate-400 dark:hover:bg-white/5 dark:hover:text-white"}`}
          >
            {tab.label}
          </Link>
        );
      })}
    </nav>
  );
}

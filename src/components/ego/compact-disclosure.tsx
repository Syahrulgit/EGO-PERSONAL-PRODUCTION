import { useState, type ReactNode } from "react";
import { ChevronDown } from "lucide-react";

export function CompactDisclosure({
  title,
  description,
  children,
  defaultOpen = false,
  className,
}: {
  title: string;
  description?: string;
  children: ReactNode;
  defaultOpen?: boolean;
  className?: string;
}) {
  const [isOpen, setIsOpen] = useState(defaultOpen);

  return (
    <details
      open={isOpen}
      onToggle={(event) => setIsOpen(event.currentTarget.open)}
      className={`group rounded-2xl border border-slate-200 bg-white dark:border-[#1E293B] dark:bg-[#101827] ${className ?? ""}`}
    >
      <summary className="flex min-h-12 cursor-pointer list-none items-center justify-between gap-3 px-4 py-3 [&::-webkit-details-marker]:hidden">
        <span className="min-w-0">
          <span className="block text-sm font-semibold text-[#101827] dark:text-white">{title}</span>
          {description ? (
            <span className="mt-0.5 block text-[11px] leading-relaxed text-slate-500 dark:text-slate-400">{description}</span>
          ) : null}
        </span>
        <ChevronDown className="h-4 w-4 shrink-0 text-slate-500 transition-transform group-open:rotate-180 dark:text-slate-400" aria-hidden="true" />
      </summary>
      <div className="border-t border-slate-200 p-3 dark:border-[#1E293B] sm:p-4">
        {children}
      </div>
    </details>
  );
}

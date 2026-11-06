import Link from "next/link";
import type { ReactNode } from "react";
import { IconArrowRight } from "./DashboardIcons";

export function QuickLink({
  href,
  label,
  description,
  icon,
}: {
  href: string;
  label: string;
  description: string;
  icon: ReactNode;
}) {
  return (
    <Link
      href={href}
      className="group flex items-center gap-4 rounded-2xl border border-[var(--border)] bg-[var(--card)] px-4 py-3.5 shadow-sm transition-all hover:border-[var(--primary)]/30 hover:shadow-md"
    >
      <div
        className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl text-[var(--primary)]"
        style={{ background: "var(--sidebar-active)" }}
      >
        {icon}
      </div>
      <div className="min-w-0 flex-1">
        <p className="text-sm font-semibold text-[var(--foreground)]">{label}</p>
        <p className="text-xs text-[var(--text-hint)] truncate">{description}</p>
      </div>
      <IconArrowRight className="h-4 w-4 shrink-0 text-[var(--text-hint)] transition-transform group-hover:translate-x-0.5 group-hover:text-[var(--primary)]" />
    </Link>
  );
}

import type { ReactNode } from "react";

export function PageHeader({
  label,
  title,
  description,
  badge,
  action,
}: {
  label?: string;
  title: string;
  description?: string;
  badge?: ReactNode;
  action?: ReactNode;
}) {
  return (
    <header className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
      <div className="space-y-1">
        {label && (
          <p className="text-xs font-semibold uppercase tracking-widest text-[var(--primary)]">
            {label}
          </p>
        )}
        <div className="flex flex-wrap items-center gap-3">
          <h1 className="text-2xl font-bold tracking-tight text-[var(--foreground)]">{title}</h1>
          {badge}
        </div>
        {description && (
          <p className="text-sm text-[var(--text-secondary)]">{description}</p>
        )}
      </div>
      {action && <div className="shrink-0">{action}</div>}
    </header>
  );
}

export function CountBadge({ count, label }: { count: number; label?: string }) {
  return (
    <span className="rounded-full bg-[var(--sidebar-active)] px-2.5 py-0.5 text-xs font-semibold text-[var(--primary)]">
      {count}{label ? ` ${label}` : ""}
    </span>
  );
}

export function AlertBadge({ count, label }: { count: number; label?: string }) {
  if (count === 0) return null;
  return (
    <span className="animate-pulse rounded-full bg-amber-100 px-2.5 py-0.5 text-xs font-semibold text-amber-700">
      {count}{label ? ` ${label}` : ""}
    </span>
  );
}

import type { ReactNode } from "react";

type Accent = "green" | "amber" | "blue" | "slate";

const accentStyles: Record<
  Accent,
  { iconBg: string; iconColor: string; ring: string }
> = {
  green: {
    iconBg: "var(--sidebar-active)",
    iconColor: "var(--primary)",
    ring: "rgba(46, 125, 50, 0.12)",
  },
  amber: {
    iconBg: "#FFF8E1",
    iconColor: "#E65100",
    ring: "rgba(255, 167, 38, 0.15)",
  },
  blue: {
    iconBg: "#E3F2FD",
    iconColor: "#1565C0",
    ring: "rgba(21, 101, 192, 0.12)",
  },
  slate: {
    iconBg: "var(--background)",
    iconColor: "var(--primary-dark)",
    ring: "rgba(27, 94, 32, 0.1)",
  },
};

export function StatCard({
  label,
  value,
  icon,
  accent = "green",
}: {
  label: string;
  value: number;
  icon: ReactNode;
  accent?: Accent;
}) {
  const a = accentStyles[accent];

  return (
    <article
      className="group relative overflow-hidden rounded-2xl border border-[var(--border)] bg-[var(--card)] p-5 shadow-sm transition-all duration-200 hover:border-[var(--primary-light)]/40 hover:shadow-md"
    >
      <div
        className="pointer-events-none absolute -right-6 -top-6 h-28 w-28 rounded-full opacity-60 transition-transform duration-300 group-hover:scale-110"
        style={{ background: a.ring }}
      />
      <div className="relative flex items-start justify-between gap-3">
        <div
          className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl transition-colors"
          style={{ background: a.iconBg, color: a.iconColor }}
        >
          {icon}
        </div>
        <div className="min-w-0 text-right">
          <p className="text-3xl font-bold tabular-nums tracking-tight text-[var(--foreground)]">
            {value.toLocaleString("tr-TR")}
          </p>
        </div>
      </div>
      <p className="relative mt-3 text-sm font-medium text-[var(--text-secondary)]">{label}</p>
    </article>
  );
}

import { IconCalendar, IconRevenue, IconTrend } from "./DashboardIcons";

const fmt = (n: number) =>
  n.toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });

export function RevenuePanel({
  dailyAmount,
  weeklyAmount,
  totalAmount,
}: {
  dailyAmount: number;
  weeklyAmount: number;
  totalAmount: number;
}) {
  const daily = fmt(dailyAmount);
  const weekly = fmt(weeklyAmount);
  const total = fmt(totalAmount);

  const dailyShare =
    weeklyAmount > 0
      ? Math.min(100, Math.round((dailyAmount / weeklyAmount) * 100))
      : 0;

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-end justify-between gap-2">
        <div>
          <h2 className="text-lg font-semibold text-[var(--foreground)]">Sürüş gelirleri</h2>
          <p className="text-sm text-[var(--text-secondary)]">
            Kiralama ödemelerinden elde edilen gelir özeti
          </p>
        </div>
      </div>

      <div className="grid gap-4 lg:grid-cols-12">
        {/* Öne çıkan toplam */}
        <div
          className="relative overflow-hidden rounded-2xl border border-[var(--border)] lg:col-span-5 shadow-sm"
          style={{
            background:
              "linear-gradient(145deg, var(--primary-dark) 0%, var(--primary) 55%, var(--primary-light) 100%)",
          }}
        >
          <div className="pointer-events-none absolute inset-0 opacity-[0.07]">
            <svg className="h-full w-full" viewBox="0 0 200 200" preserveAspectRatio="none">
              <circle cx="160" cy="40" r="80" fill="white" />
              <circle cx="40" cy="160" r="60" fill="white" />
            </svg>
          </div>
          <div className="relative p-6 text-white">
            <div className="flex items-center gap-2 text-green-100">
              <IconRevenue className="h-5 w-5" />
              <span className="text-sm font-semibold uppercase tracking-wide">Toplam gelir</span>
            </div>
            <p className="mt-4 text-4xl font-bold tabular-nums tracking-tight">
              {total}
              <span className="ml-2 text-lg font-medium text-green-100">TL</span>
            </p>
            <p className="mt-2 text-sm text-green-100/90">Tüm zamanlardaki kiralama ödemeleri</p>
            <div className="mt-6 flex items-center gap-2 rounded-xl bg-white/10 px-3 py-2 text-sm backdrop-blur-sm">
              <IconTrend className="h-4 w-4 text-green-200" />
              <span className="text-green-50">
                Bu hafta <strong className="font-semibold text-white">{weekly} TL</strong>
              </span>
            </div>
          </div>
        </div>

        {/* Günlük / haftalık */}
        <div className="grid gap-4 sm:grid-cols-2 lg:col-span-7">
          <RevenueTile
            label="Günlük gelir"
            value={daily}
            sub="Bugünkü kiralamalar"
            icon={<IconCalendar className="h-5 w-5" />}
            progress={dailyShare}
            progressLabel="Haftalık pay"
          />
          <RevenueTile
            label="Haftalık gelir"
            value={weekly}
            sub="Pazartesi — bugün"
            icon={<IconTrend className="h-5 w-5" />}
          />
        </div>
      </div>
    </section>
  );
}

function RevenueTile({
  label,
  value,
  sub,
  icon,
  progress,
  progressLabel,
}: {
  label: string;
  value: string;
  sub: string;
  icon: React.ReactNode;
  progress?: number;
  progressLabel?: string;
}) {
  return (
    <div className="flex flex-col rounded-2xl border border-[var(--border)] bg-[var(--card)] p-5 shadow-sm">
      <div className="flex items-center gap-3">
        <div
          className="flex h-10 w-10 items-center justify-center rounded-xl text-[var(--primary)]"
          style={{ background: "var(--sidebar-active)" }}
        >
          {icon}
        </div>
        <div>
          <p className="text-sm font-semibold text-[var(--foreground)]">{label}</p>
          <p className="text-xs text-[var(--text-hint)]">{sub}</p>
        </div>
      </div>
      <p className="mt-4 text-3xl font-bold tabular-nums tracking-tight" style={{ color: "var(--primary)" }}>
        {value}
        <span className="ml-1 text-base font-medium text-[var(--text-secondary)]">TL</span>
      </p>
      {progress !== undefined && progressLabel && (
        <div className="mt-4">
          <div className="mb-1.5 flex justify-between text-xs">
            <span className="text-[var(--text-hint)]">{progressLabel}</span>
            <span className="font-medium tabular-nums text-[var(--text-secondary)]">%{progress}</span>
          </div>
          <div className="h-1.5 overflow-hidden rounded-full bg-[var(--background)]">
            <div
              className="h-full rounded-full transition-all duration-500"
              style={{
                width: `${progress}%`,
                background: "linear-gradient(90deg, var(--primary-dark), var(--primary-light))",
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}

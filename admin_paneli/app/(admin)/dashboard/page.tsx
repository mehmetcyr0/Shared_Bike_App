import { getServiceRoleClient } from "@/lib/supabase/admin";

export default async function DashboardPage() {
  const admin = getServiceRoleClient();

  const now = new Date();

  const startOfDay = new Date(now);
  startOfDay.setHours(0, 0, 0, 0);

  // Haftanın başı: Pazartesi
  const startOfWeek = new Date(now);
  const day = now.getDay();
  const diffToMon = day === 0 ? -6 : 1 - day;
  startOfWeek.setDate(now.getDate() + diffToMon);
  startOfWeek.setHours(0, 0, 0, 0);

  const [
    stations,
    bikes,
    users,
    activeRentals,
    totalPayments,
    weeklyPayments,
    dailyPayments,
    completedCount,
  ] = await Promise.all([
    admin.from("stations").select("*", { count: "exact", head: true }),
    admin.from("bikes").select("*", { count: "exact", head: true }),
    admin.from("users").select("*", { count: "exact", head: true }),
    admin.from("rentals").select("*", { count: "exact", head: true }).eq("status", "active"),
    // transactions tablosu — tüm ödemeler
    admin.from("transactions").select("amount").eq("type", "payment"),
    // bu hafta
    admin
      .from("transactions")
      .select("amount")
      .eq("type", "payment")
      .gte("created_at", startOfWeek.toISOString()),
    // bugün
    admin
      .from("transactions")
      .select("amount")
      .eq("type", "payment")
      .gte("created_at", startOfDay.toISOString()),
    // toplam tamamlanan kiralama sayısı
    admin.from("rentals").select("*", { count: "exact", head: true }).eq("status", "completed"),
  ]);

  const sum = (rows: { amount: number | null }[] | null) =>
    (rows ?? []).reduce((acc, r) => acc + (r.amount ?? 0), 0);

  const totalRevenue  = sum(totalPayments.data);
  const weeklyRevenue = sum(weeklyPayments.data);
  const dailyRevenue  = sum(dailyPayments.data);

  const fmt = (n: number) =>
    n.toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });

  const statCards = [
    { label: "İstasyon",         count: stations.count      ?? 0, icon: "📍", color: "#E8F5E9", border: "#A5D6A7", text: "#2E7D32" },
    { label: "Bisiklet",         count: bikes.count         ?? 0, icon: "🚲", color: "#E8F5E9", border: "#A5D6A7", text: "#2E7D32" },
    { label: "Kullanıcı",        count: users.count         ?? 0, icon: "👥", color: "#FFF8E1", border: "#FFE082", text: "#E65100" },
    { label: "Aktif kiralama",   count: activeRentals.count ?? 0, icon: "🔑", color: "#E3F2FD", border: "#90CAF9", text: "#1565C0" },
    { label: "Tamamlanan sürüş", count: completedCount.count ?? 0, icon: "✅", color: "#F3E5F5", border: "#CE93D8", text: "#6A1B9A" },
  ];

  const revenueCards = [
    {
      label: "Günlük Sürüş Geliri",
      value: fmt(dailyRevenue),
      icon: "📅",
      sub: "Bugünkü kiralamalar",
    },
    {
      label: "Haftalık Sürüş Geliri",
      value: fmt(weeklyRevenue),
      icon: "📆",
      sub: "Bu haftaki kiralamalar",
    },
    {
      label: "Toplam Sürüş Geliri",
      value: fmt(totalRevenue),
      icon: "💰",
      sub: "Tüm zamanlar",
    },
  ];

  return (
    <div className="space-y-8">
      <div>
        <h1 className="text-2xl font-bold text-[var(--foreground)]">Hoş geldiniz</h1>
        <p className="text-sm text-[var(--text-secondary)]">Binelim yönetim paneline genel bakış</p>
      </div>

      {/* İstatistik kartları */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
        {statCards.map((c) => (
          <div
            key={c.label}
            className="rounded-2xl border px-5 py-5 shadow-sm"
            style={{ borderColor: c.border, background: c.color }}
          >
            <div className="text-2xl mb-2">{c.icon}</div>
            <div className="text-3xl font-bold tabular-nums" style={{ color: c.text }}>
              {c.count}
            </div>
            <div className="text-sm font-medium text-[var(--text-secondary)] mt-0.5">{c.label}</div>
          </div>
        ))}
      </div>

      {/* Gelir kartları */}
      <div>
        <h2 className="text-base font-semibold text-[var(--foreground)] mb-3">Sürüş Gelirleri</h2>
        <div className="grid gap-4 sm:grid-cols-3">
          {revenueCards.map((c) => (
            <div
              key={c.label}
              className="rounded-2xl border border-[var(--border)] bg-white shadow-sm px-5 py-5"
            >
              <div className="flex items-center gap-2 mb-3">
                <span className="text-xl">{c.icon}</span>
                <span className="text-sm font-semibold text-[var(--foreground)]">{c.label}</span>
              </div>
              <div className="text-3xl font-bold tabular-nums" style={{ color: "var(--primary)" }}>
                {c.value}
                <span className="text-base font-medium text-[var(--text-secondary)] ml-1">TL</span>
              </div>
              <p className="mt-1 text-xs text-[var(--text-hint)]">{c.sub}</p>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

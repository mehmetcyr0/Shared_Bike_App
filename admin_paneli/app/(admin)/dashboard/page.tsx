import Link from "next/link";
import { getServiceRoleClient } from "@/lib/supabase/admin";
import { StatCard } from "@/components/dashboard/StatCard";
import { RevenuePanel } from "@/components/dashboard/RevenuePanel";
import { QuickLink } from "@/components/dashboard/QuickLink";
import {
  IconBikes,
  IconCheck,
  IconKey,
  IconStations,
  IconUsers,
} from "@/components/dashboard/DashboardIcons";

export default async function DashboardPage() {
  const admin = getServiceRoleClient();
  const now = new Date();

  const startOfDay = new Date(now);
  startOfDay.setHours(0, 0, 0, 0);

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
    admin.from("transactions").select("amount").eq("type", "payment"),
    admin
      .from("transactions")
      .select("amount")
      .eq("type", "payment")
      .gte("created_at", startOfWeek.toISOString()),
    admin
      .from("transactions")
      .select("amount")
      .eq("type", "payment")
      .gte("created_at", startOfDay.toISOString()),
    admin.from("rentals").select("*", { count: "exact", head: true }).eq("status", "completed"),
  ]);

  const sum = (rows: { amount: number | null }[] | null) =>
    (rows ?? []).reduce((acc, r) => acc + (r.amount ?? 0), 0);

  const totalRevenue = sum(totalPayments.data);
  const weeklyRevenue = sum(weeklyPayments.data);
  const dailyRevenue = sum(dailyPayments.data);

  const dateLabel = now.toLocaleDateString("tr-TR", {
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
  });

  const stationCount = stations.count ?? 0;
  const bikeCount = bikes.count ?? 0;
  const userCount = users.count ?? 0;
  const activeCount = activeRentals.count ?? 0;
  const completedRides = completedCount.count ?? 0;

  return (
    <div className="mx-auto max-w-6xl space-y-8">
      {/* Üst başlık */}
      <header className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <p className="text-xs font-semibold uppercase tracking-widest text-[var(--primary)]">
            Yönetim paneli
          </p>
          <h1 className="mt-1 text-2xl font-bold tracking-tight text-[var(--foreground)] sm:text-3xl">
            Genel bakış
          </h1>
          <p className="mt-1 text-sm text-[var(--text-secondary)]">
            Operasyon ve gelir metriklerinin anlık özeti
          </p>
        </div>
        <div className="flex items-center gap-3 rounded-2xl border border-[var(--border)] bg-[var(--card)] px-4 py-3 shadow-sm">
          <div
            className="flex h-10 w-10 items-center justify-center rounded-xl text-white"
            style={{ background: "var(--primary)" }}
          >
            <svg className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
              <rect x="3" y="4" width="18" height="18" rx="2" />
              <path strokeLinecap="round" d="M16 2v4M8 2v4M3 10h18" />
            </svg>
          </div>
          <div>
            <p className="text-xs font-medium text-[var(--text-hint)]">Bugün</p>
            <p className="text-sm font-semibold capitalize text-[var(--foreground)]">{dateLabel}</p>
          </div>
        </div>
      </header>

      {/* Operasyon KPI */}
      <section className="space-y-4">
        <div className="flex items-center justify-between">
          <h2 className="text-base font-semibold text-[var(--foreground)]">Operasyon</h2>
          <span className="rounded-full bg-[var(--sidebar-active)] px-3 py-1 text-xs font-medium text-[var(--primary)]">
            Canlı veri
          </span>
        </div>
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
          <StatCard
            label="İstasyon"
            value={stationCount}
            icon={<IconStations />}
            accent="green"
          />
          <StatCard label="Bisiklet" value={bikeCount} icon={<IconBikes />} accent="green" />
          <StatCard label="Kullanıcı" value={userCount} icon={<IconUsers />} accent="amber" />
          <StatCard
            label="Aktif kiralama"
            value={activeCount}
            icon={<IconKey />}
            accent="blue"
          />
          <StatCard
            label="Tamamlanan sürüş"
            value={completedRides}
            icon={<IconCheck />}
            accent="slate"
          />
        </div>
      </section>

      {/* Gelir */}
      <RevenuePanel
        dailyAmount={dailyRevenue}
        weeklyAmount={weeklyRevenue}
        totalAmount={totalRevenue}
      />

      {/* Hızlı erişim */}
      <section className="space-y-4">
        <h2 className="text-base font-semibold text-[var(--foreground)]">Hızlı erişim</h2>
        <div className="grid gap-3 sm:grid-cols-2">
          <QuickLink
            href="/rentals"
            label="Kiralamalar"
            description="Aktif ve geçmiş kiralamaları yönetin"
            icon={<IconKey className="h-5 w-5" />}
          />
          <QuickLink
            href="/topups"
            label="Ödeme talepleri"
            description="IBAN yükleme taleplerini onaylayın"
            icon={
              <svg className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
                <path strokeLinecap="round" d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                <path strokeLinecap="round" d="M14 2v6h6M16 13H8M16 17H8M10 9H8" />
              </svg>
            }
          />
          <QuickLink
            href="/stations"
            label="İstasyonlar"
            description="İstasyon ve kapasite durumu"
            icon={<IconStations className="h-5 w-5" />}
          />
          <QuickLink
            href="/settings"
            label="Ayarlar"
            description="Fiyat, limitler ve IBAN bilgileri"
            icon={
              <svg className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
                <circle cx="12" cy="12" r="3" />
                <path strokeLinecap="round" d="M12 1v2M12 21v2M4.22 4.22l1.42 1.42M18.36 18.36l1.42 1.42M1 12h2M21 12h2M4.22 19.78l1.42-1.42M18.36 5.64l1.42-1.42" />
              </svg>
            }
          />
        </div>
      </section>

      {/* Alt bilgi */}
      <footer className="rounded-2xl border border-dashed border-[var(--border)] bg-[var(--card)]/60 px-5 py-4 text-center text-xs text-[var(--text-hint)]">
        Veriler Supabase üzerinden anlık çekilir. Detaylı işlemler için ilgili menüyü kullanın.{" "}
        <Link href="/settings" className="font-medium text-[var(--primary)] hover:underline">
          Ayarlar
        </Link>
      </footer>
    </div>
  );
}

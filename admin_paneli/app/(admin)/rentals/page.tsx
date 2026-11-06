import Link from "next/link";
import { getServiceRoleClient } from "@/lib/supabase/admin";
import { RentalActions } from "@/components/RentalActions";
import { PageHeader, CountBadge, AlertBadge } from "@/components/ui/PageHeader";
import { DataTable, Thead, Th, Tbody, Td, Tr, EmptyRow, ErrorCard } from "@/components/ui/DataTable";

type Rental = {
  id: string;
  user_id: string;
  bike_id: string;
  station_start_id: string;
  station_end_id: string | null;
  start_time: string;
  end_time: string | null;
  status: string;
  total_price: number | null;
  user?: { email?: string | null; full_name?: string | null } | null;
  bike?: { qr_code?: string | null } | null;
  start_station?: { name?: string | null } | null;
  end_station?: { name?: string | null } | null;
};

type Station = { id: string; name: string };

const filters = [
  { q: "all", label: "Tümü" },
  { q: "active", label: "Aktif" },
  { q: "completed", label: "Tamamlanan" },
  { q: "cancelled", label: "İptal" },
];

const statusConfig: Record<string, { label: string; dot: string; pill: string }> = {
  active:    { label: "Aktif",      dot: "bg-amber-500",  pill: "border-amber-200 bg-amber-50 text-amber-700" },
  completed: { label: "Tamamlandı", dot: "bg-green-500",  pill: "border-green-200 bg-green-50 text-green-700" },
  cancelled: { label: "İptal",      dot: "bg-gray-400",   pill: "border-gray-200 bg-gray-50 text-gray-500" },
};

export default async function RentalsPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string }>;
}) {
  const sp = await searchParams;
  const status = sp.status && sp.status !== "all" ? sp.status : null;

  const admin = getServiceRoleClient();

  let q = admin
    .from("rentals")
    .select(
      [
        "id",
        "user_id",
        "bike_id",
        "station_start_id",
        "station_end_id",
        "start_time",
        "end_time",
        "status",
        "total_price",
        "user:users!rentals_user_id_fkey(email, full_name)",
        "bike:bikes!rentals_bike_id_fkey(qr_code)",
        "start_station:stations!rentals_station_start_id_fkey(name)",
        "end_station:stations!rentals_station_end_id_fkey(name)",
      ].join(", ")
    )
    .order("start_time", { ascending: false })
    .limit(80);

  if (status) q = q.eq("status", status);

  const [{ data, error }, { data: stationsData }] = await Promise.all([
    q,
    admin.from("stations").select("id, name").order("name"),
  ]);

  if (error) return <ErrorCard message={error.message} />;

  const rentals = (data ?? []) as unknown as Rental[];
  const stations = (stationsData ?? []) as Station[];
  const activeCount = rentals.filter((r) => r.status === "active").length;

  function durStr(r: Rental) {
    const end = r.end_time ? new Date(r.end_time) : new Date();
    const ms = end.getTime() - new Date(r.start_time).getTime();
    const min = Math.floor(ms / 60000);
    if (min < 60) return `${min} dk`;
    return `${Math.floor(min / 60)} sa ${min % 60} dk`;
  }

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Operasyon"
        title="Kiralamalar"
        description="Bisiklet kiralamalarını inceleyin ve yönetin"
        badge={
          <>
            <CountBadge count={rentals.length} label="kayıt" />
            <AlertBadge count={activeCount} label="aktif" />
          </>
        }
      />

      {/* Filtre sekmeleri */}
      <nav className="flex flex-wrap items-center gap-1.5 rounded-2xl border border-[var(--border)] bg-[var(--card)] p-1.5 shadow-sm">
        {filters.map((f) => {
          const active = f.q === "all" ? !status : status === f.q;
          return (
            <Link
              key={f.q}
              href={f.q === "all" ? "/rentals" : `/rentals?status=${f.q}`}
              className={`rounded-xl px-4 py-2 text-sm font-semibold transition-all ${
                active
                  ? "text-white shadow-sm"
                  : "text-[var(--text-secondary)] hover:bg-[var(--background)] hover:text-[var(--foreground)]"
              }`}
              style={active ? { background: "var(--primary)" } : {}}
            >
              {f.label}
            </Link>
          );
        })}
      </nav>

      <DataTable minWidth="min-w-[860px]">
        <Thead>
          <Th>Süre / Tarih</Th>
          <Th>Kullanıcı</Th>
          <Th>Bisiklet</Th>
          <Th>İstasyon</Th>
          <Th>Durum</Th>
          <Th>Ücret</Th>
          <Th className="text-right">İşlem</Th>
        </Thead>
        <Tbody>
          {rentals.length === 0 && <EmptyRow cols={7} message="Bu filtrede kiralama bulunamadı" />}
          {rentals.map((r) => {
            const cfg = statusConfig[r.status] ?? { label: r.status, dot: "bg-gray-400", pill: "border-gray-200 bg-gray-50 text-gray-600" };
            return (
              <Tr key={r.id}>
                <Td>
                  <div className="text-xs font-medium text-[var(--foreground)]">
                    {new Date(r.start_time).toLocaleDateString("tr-TR")}
                  </div>
                  <div className="mt-0.5 text-[11px] text-[var(--text-hint)]">
                    {new Date(r.start_time).toLocaleTimeString("tr-TR", { hour: "2-digit", minute: "2-digit" })}
                    {r.end_time && (
                      <> → {new Date(r.end_time).toLocaleTimeString("tr-TR", { hour: "2-digit", minute: "2-digit" })}</>
                    )}
                  </div>
                  <div className="mt-1 text-[11px] font-medium" style={{ color: "var(--primary)" }}>
                    {durStr(r)}
                  </div>
                </Td>
                <Td>
                  <div className="font-medium text-sm text-[var(--foreground)]">
                    {r.user?.full_name || r.user?.email || r.user_id.slice(0, 8) + "…"}
                  </div>
                  {r.user?.email && (
                    <div className="mt-0.5 text-xs text-[var(--text-hint)]">{r.user.email}</div>
                  )}
                </Td>
                <Td>
                  <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs text-[var(--foreground)]">
                    {r.bike?.qr_code ?? r.bike_id.slice(0, 8) + "…"}
                  </span>
                </Td>
                <Td>
                  <div className="text-xs text-[var(--foreground)]">
                    {r.start_station?.name ?? "—"}
                  </div>
                  {r.end_station?.name && (
                    <div className="mt-0.5 text-[11px] text-[var(--text-hint)]">
                      → {r.end_station.name}
                    </div>
                  )}
                </Td>
                <Td>
                  <span className={`inline-flex items-center gap-1 rounded-full border px-2.5 py-0.5 text-xs font-semibold ${cfg.pill}`}>
                    <span className={`h-1.5 w-1.5 rounded-full ${cfg.dot}`} />
                    {cfg.label}
                  </span>
                </Td>
                <Td>
                  <span className="font-semibold tabular-nums text-sm" style={{ color: "var(--primary)" }}>
                    {r.total_price != null ? `${Number(r.total_price).toFixed(2)} TL` : "—"}
                  </span>
                </Td>
                <Td className="text-right">
                  <RentalActions
                    rentalId={r.id}
                    status={r.status}
                    stationStartId={r.station_start_id}
                    stations={stations}
                  />
                </Td>
              </Tr>
            );
          })}
        </Tbody>
      </DataTable>
    </div>
  );
}

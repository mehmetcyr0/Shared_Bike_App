import { getServiceRoleClient } from "@/lib/supabase/admin";
import { BikeCreateForm } from "@/components/BikeCreateForm";
import { DeleteBikeButton } from "@/components/DeleteBikeButton";
import { PageHeader, CountBadge } from "@/components/ui/PageHeader";
import { DataTable, Thead, Th, Tbody, Td, Tr, EmptyRow, ErrorCard } from "@/components/ui/DataTable";

type Bike = {
  id: string;
  qr_code: string;
  nfc_uid: string | null;
  station_id: string | null;
  slot_number: number | null;
  is_active: boolean;
  is_reserved: boolean;
};

export default async function BikesPage() {
  const admin = getServiceRoleClient();
  const [bikesRes, stationsRes] = await Promise.all([
    admin.from("bikes").select("*").order("qr_code", { ascending: true }),
    admin.from("stations").select("id, name").order("name", { ascending: true }),
  ]);

  if (bikesRes.error) return <ErrorCard message={bikesRes.error.message} />;

  const bikes = (bikesRes.data ?? []) as Bike[];
  const stations = (stationsRes.data ?? []) as { id: string; name: string }[];
  const stationName = Object.fromEntries(stations.map((s) => [s.id, s.name]));

  const activeCount = bikes.filter((b) => b.is_active).length;
  const rentedCount = bikes.filter((b) => b.is_active && b.is_reserved).length;

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Araç yönetimi"
        title="Bisikletler"
        description="Filodaki bisikletleri yönetin, NFC ve QR bilgilerini düzenleyin"
        badge={<CountBadge count={bikes.length} label="kayıt" />}
      />

      {/* Özet kartlar */}
      <div className="grid grid-cols-3 gap-4">
        {[
          { label: "Toplam", value: bikes.length, color: "text-[var(--foreground)]", bg: "bg-[var(--card)]" },
          { label: "Aktif", value: activeCount, color: "text-[var(--primary)]", bg: "bg-[var(--sidebar-active)]" },
          { label: "Kirada", value: rentedCount, color: "text-amber-700", bg: "bg-amber-50" },
        ].map((s) => (
          <div key={s.label} className={`rounded-2xl border border-[var(--border)] ${s.bg} px-5 py-4 shadow-sm`}>
            <p className={`text-2xl font-bold tabular-nums ${s.color}`}>{s.value}</p>
            <p className="mt-0.5 text-xs font-medium text-[var(--text-secondary)]">{s.label}</p>
          </div>
        ))}
      </div>

      <BikeCreateForm stations={stations} />

      <DataTable>
        <Thead>
          <Th>QR Kod</Th>
          <Th>NFC UID</Th>
          <Th>İstasyon</Th>
          <Th>Slot</Th>
          <Th>Durum</Th>
          <Th className="text-right" />
        </Thead>
        <Tbody>
          {bikes.length === 0 && <EmptyRow cols={6} message="Henüz bisiklet eklenmedi" />}
          {bikes.map((b) => (
            <Tr key={b.id}>
              <Td>
                <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs text-[var(--foreground)]">
                  {b.qr_code}
                </span>
              </Td>
              <Td>
                {b.nfc_uid ? (
                  <span className="font-mono text-xs text-[var(--text-secondary)]">{b.nfc_uid}</span>
                ) : (
                  <span className="text-xs text-[var(--text-hint)]">—</span>
                )}
              </Td>
              <Td>
                <span className="text-sm text-[var(--foreground)]">
                  {b.station_id ? (stationName[b.station_id] ?? b.station_id) : (
                    <span className="text-[var(--text-hint)]">—</span>
                  )}
                </span>
              </Td>
              <Td>
                {b.slot_number != null ? (
                  <span className="inline-flex h-6 w-6 items-center justify-center rounded-md bg-[var(--background)] border border-[var(--border)] text-xs font-semibold tabular-nums text-[var(--text-secondary)]">
                    {b.slot_number}
                  </span>
                ) : (
                  <span className="text-xs text-[var(--text-hint)]">—</span>
                )}
              </Td>
              <Td>
                {!b.is_active && (
                  <span className="inline-flex items-center gap-1 rounded-full border border-gray-200 bg-gray-50 px-2.5 py-0.5 text-xs font-semibold text-gray-500">
                    <span className="h-1.5 w-1.5 rounded-full bg-gray-400" />
                    Pasif
                  </span>
                )}
                {b.is_active && b.is_reserved && (
                  <span className="inline-flex items-center gap-1 rounded-full border border-amber-200 bg-amber-50 px-2.5 py-0.5 text-xs font-semibold text-amber-700">
                    <span className="h-1.5 w-1.5 rounded-full bg-amber-500" />
                    Kirada
                  </span>
                )}
                {b.is_active && !b.is_reserved && (
                  <span className="inline-flex items-center gap-1 rounded-full border border-green-200 bg-green-50 px-2.5 py-0.5 text-xs font-semibold text-green-700">
                    <span className="h-1.5 w-1.5 rounded-full bg-green-500" />
                    Müsait
                  </span>
                )}
              </Td>
              <Td className="text-right">
                <DeleteBikeButton id={b.id} qr={b.qr_code} />
              </Td>
            </Tr>
          ))}
        </Tbody>
      </DataTable>
    </div>
  );
}

import { getServiceRoleClient } from "@/lib/supabase/admin";
import { BikeCreateForm } from "@/components/BikeCreateForm";
import { DeleteBikeButton } from "@/components/DeleteBikeButton";

type Bike = {
  id: string;
  qr_code: string;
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

  if (bikesRes.error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{bikesRes.error.message}</p>;

  const bikes = (bikesRes.data ?? []) as Bike[];
  const stations = (stationsRes.data ?? []) as { id: string; name: string }[];
  const stationName = Object.fromEntries(stations.map((s) => [s.id, s.name]));

  return (
    <div>
      <div className="mb-5">
        <h1 className="text-2xl font-bold text-[var(--foreground)]">Bisikletler</h1>
        <p className="text-sm text-[var(--text-secondary)]">{bikes.length} bisiklet kayıtlı</p>
      </div>

      <BikeCreateForm stations={stations} />

      <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-white shadow-sm">
        <table className="min-w-full text-left text-sm">
          <thead className="border-b border-[var(--border)] bg-[var(--background)] text-xs font-semibold text-[var(--text-secondary)] uppercase tracking-wide">
            <tr>
              <th className="px-4 py-3">QR Kod</th>
              <th className="px-4 py-3">İstasyon</th>
              <th className="px-4 py-3">Slot</th>
              <th className="px-4 py-3">Durum</th>
              <th className="px-4 py-3" />
            </tr>
          </thead>
          <tbody className="divide-y divide-[var(--border)]">
            {bikes.map((b) => (
              <tr key={b.id} className="hover:bg-[var(--background)] transition-colors">
                <td className="px-4 py-3 font-mono text-xs text-[var(--foreground)]">{b.qr_code}</td>
                <td className="px-4 py-3 text-sm text-[var(--text-secondary)]">
                  {b.station_id ? stationName[b.station_id] ?? b.station_id : "—"}
                </td>
                <td className="px-4 py-3 tabular-nums text-[var(--text-secondary)]">
                  {b.slot_number ?? "—"}
                </td>
                <td className="px-4 py-3">
                  {!b.is_active && (
                    <span className="rounded-full bg-gray-100 px-2 py-0.5 text-xs font-medium text-gray-500">pasif</span>
                  )}
                  {b.is_active && b.is_reserved && (
                    <span className="rounded-full bg-amber-100 px-2 py-0.5 text-xs font-medium text-amber-700">kirada</span>
                  )}
                  {b.is_active && !b.is_reserved && (
                    <span className="rounded-full bg-green-100 px-2 py-0.5 text-xs font-medium text-green-700">müsait</span>
                  )}
                </td>
                <td className="px-4 py-3 text-right">
                  <DeleteBikeButton id={b.id} qr={b.qr_code} />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

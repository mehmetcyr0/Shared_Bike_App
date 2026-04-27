import { getServiceRoleClient } from "@/lib/supabase/admin";
import { StationCreateForm } from "@/components/StationCreateForm";
import { SyncStationsButton } from "@/components/SyncStationsButton";
import { DeleteStationButton } from "@/components/DeleteStationButton";

type Station = {
  id: string;
  name: string;
  address: string | null;
  latitude: number;
  longitude: number;
  total_slots: number;
  available_bikes: number;
  iot_device_id: string;
  iot_status: string | null;
};

export default async function StationsPage() {
  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("stations").select("*").order("name", { ascending: true });

  if (error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{error.message}</p>;

  const stations = (data ?? []) as Station[];

  return (
    <div>
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-[var(--foreground)]">İstasyonlar</h1>
          <p className="text-sm text-[var(--text-secondary)]">{stations.length} istasyon kayıtlı</p>
        </div>
        <SyncStationsButton />
      </div>

      <StationCreateForm />

      <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-white shadow-sm">
        <table className="min-w-full text-left text-sm">
          <thead className="border-b border-[var(--border)] text-xs font-semibold text-[var(--text-secondary)] uppercase tracking-wide">
            <tr className="bg-[var(--background)]">
              <th className="px-4 py-3">Ad / Adres</th>
              <th className="px-4 py-3">Konum</th>
              <th className="px-4 py-3">Slot / Müsait</th>
              <th className="px-4 py-3">IoT</th>
              <th className="px-4 py-3" />
            </tr>
          </thead>
          <tbody className="divide-y divide-[var(--border)]">
            {stations.map((s) => (
              <tr key={s.id} className="hover:bg-[var(--background)] transition-colors">
                <td className="px-4 py-3">
                  <div className="font-semibold text-[var(--foreground)]">{s.name}</div>
                  {s.address && <div className="text-xs text-[var(--text-hint)] mt-0.5">{s.address}</div>}
                </td>
                <td className="px-4 py-3 text-xs tabular-nums text-[var(--text-secondary)]">
                  {Number(s.latitude).toFixed(4)}, {Number(s.longitude).toFixed(4)}
                </td>
                <td className="px-4 py-3">
                  <span className="font-semibold tabular-nums" style={{ color: "var(--primary)" }}>
                    {s.available_bikes}
                  </span>
                  <span className="text-[var(--text-secondary)]"> / {s.total_slots}</span>
                </td>
                <td className="px-4 py-3 text-xs">
                  <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono">
                    {s.iot_device_id}
                  </span>{" "}
                  <span
                    className={`ml-1 rounded-full px-2 py-0.5 font-medium ${
                      s.iot_status === "online"
                        ? "bg-green-100 text-green-700"
                        : "bg-gray-100 text-gray-500"
                    }`}
                  >
                    {s.iot_status}
                  </span>
                </td>
                <td className="px-4 py-3 text-right">
                  <DeleteStationButton id={s.id} name={s.name} />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

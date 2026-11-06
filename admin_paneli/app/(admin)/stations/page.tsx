import { getServiceRoleClient } from "@/lib/supabase/admin";
import { StationCreateForm } from "@/components/StationCreateForm";
import { SyncStationsButton } from "@/components/SyncStationsButton";
import { DeleteStationButton } from "@/components/DeleteStationButton";
import { PageHeader, CountBadge } from "@/components/ui/PageHeader";
import { DataTable, Thead, Th, Tbody, Td, Tr, EmptyRow, ErrorCard } from "@/components/ui/DataTable";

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

  if (error) return <ErrorCard message={error.message} />;

  const stations = (data ?? []) as Station[];
  const onlineCount = stations.filter((s) => s.iot_status === "online").length;

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Altyapı yönetimi"
        title="İstasyonlar"
        description="Bisiklet istasyonlarını ve IoT cihaz durumlarını yönetin"
        badge={<CountBadge count={stations.length} label="istasyon" />}
        action={<SyncStationsButton />}
      />

      {/* Özet */}
      <div className="grid grid-cols-3 gap-4">
        {[
          { label: "Toplam", value: stations.length, color: "text-[var(--foreground)]", bg: "bg-[var(--card)]" },
          { label: "Çevrimiçi", value: onlineCount, color: "text-[var(--primary)]", bg: "bg-[var(--sidebar-active)]" },
          {
            label: "Toplam slot",
            value: stations.reduce((a, s) => a + s.total_slots, 0),
            color: "text-blue-700",
            bg: "bg-blue-50",
          },
        ].map((s) => (
          <div key={s.label} className={`rounded-2xl border border-[var(--border)] ${s.bg} px-5 py-4 shadow-sm`}>
            <p className={`text-2xl font-bold tabular-nums ${s.color}`}>{s.value}</p>
            <p className="mt-0.5 text-xs font-medium text-[var(--text-secondary)]">{s.label}</p>
          </div>
        ))}
      </div>

      <StationCreateForm />

      <DataTable>
        <Thead>
          <Th>İstasyon</Th>
          <Th>Konum</Th>
          <Th>Kapasite</Th>
          <Th>IoT Cihaz</Th>
          <Th className="text-right" />
        </Thead>
        <Tbody>
          {stations.length === 0 && <EmptyRow cols={5} message="Henüz istasyon eklenmedi" />}
          {stations.map((s) => {
            const ratio = s.total_slots > 0 ? s.available_bikes / s.total_slots : 0;
            const barColor =
              ratio > 0.5
                ? "var(--primary)"
                : ratio > 0.2
                ? "var(--warning)"
                : "var(--error)";
            return (
              <Tr key={s.id}>
                <Td>
                  <div className="font-semibold text-[var(--foreground)]">{s.name}</div>
                  {s.address && (
                    <div className="mt-0.5 text-xs text-[var(--text-hint)]">{s.address}</div>
                  )}
                </Td>
                <Td>
                  <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs text-[var(--text-secondary)]">
                    {Number(s.latitude).toFixed(4)}, {Number(s.longitude).toFixed(4)}
                  </span>
                </Td>
                <Td>
                  <div className="w-32 space-y-1">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-semibold tabular-nums" style={{ color: "var(--primary)" }}>
                        {s.available_bikes}
                      </span>
                      <span className="text-[var(--text-secondary)]">/ {s.total_slots} slot</span>
                    </div>
                    <div className="h-1.5 overflow-hidden rounded-full bg-[var(--background)]">
                      <div
                        className="h-full rounded-full transition-all"
                        style={{ width: `${Math.round(ratio * 100)}%`, background: barColor }}
                      />
                    </div>
                  </div>
                </Td>
                <Td>
                  <div className="flex flex-wrap items-center gap-1.5">
                    <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs">
                      {s.iot_device_id}
                    </span>
                    <span
                      className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-semibold ${
                        s.iot_status === "online"
                          ? "border border-green-200 bg-green-50 text-green-700"
                          : "border border-gray-200 bg-gray-50 text-gray-500"
                      }`}
                    >
                      <span
                        className={`h-1.5 w-1.5 rounded-full ${
                          s.iot_status === "online" ? "bg-green-500" : "bg-gray-400"
                        }`}
                      />
                      {s.iot_status ?? "offline"}
                    </span>
                  </div>
                </Td>
                <Td className="text-right">
                  <DeleteStationButton id={s.id} name={s.name} />
                </Td>
              </Tr>
            );
          })}
        </Tbody>
      </DataTable>
    </div>
  );
}

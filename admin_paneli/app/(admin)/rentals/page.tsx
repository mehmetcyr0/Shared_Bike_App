import Link from "next/link";
import { getServiceRoleClient } from "@/lib/supabase/admin";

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
};

const filters = [
  { q: "all",       label: "Tümü" },
  { q: "active",    label: "Aktif" },
  { q: "completed", label: "Tamamlanan" },
  { q: "cancelled", label: "İptal" },
];

const statusStyle: Record<string, string> = {
  active:    "bg-amber-100 text-amber-700",
  completed: "bg-green-100 text-green-700",
  cancelled: "bg-gray-100 text-gray-500",
};

export default async function RentalsPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string }>;
}) {
  const sp = await searchParams;
  const status = sp.status && sp.status !== "all" ? sp.status : null;

  const admin = getServiceRoleClient();
  let q = admin.from("rentals").select("*").order("start_time", { ascending: false }).limit(80);
  if (status) q = q.eq("status", status);
  const { data, error } = await q;

  if (error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{error.message}</p>;

  const rentals = (data ?? []) as Rental[];

  return (
    <div>
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-[var(--foreground)]">Kiralamalar</h1>
          <p className="text-sm text-[var(--text-secondary)]">{rentals.length} kayıt gösteriliyor</p>
        </div>
        <div className="flex flex-wrap gap-2 text-sm">
          {filters.map((f) => {
            const active = f.q === "all" ? !status : status === f.q;
            return (
              <Link
                key={f.q}
                href={f.q === "all" ? "/rentals" : `/rentals?status=${f.q}`}
                className={`rounded-xl px-4 py-2 font-medium transition ${
                  active
                    ? "text-white shadow-sm"
                    : "border border-[var(--border)] bg-white text-[var(--text-secondary)] hover:bg-[var(--background)]"
                }`}
                style={active ? { background: "var(--primary)" } : {}}
              >
                {f.label}
              </Link>
            );
          })}
        </div>
      </div>

      <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-white shadow-sm">
        <table className="min-w-full text-left text-sm">
          <thead className="border-b border-[var(--border)] bg-[var(--background)] text-xs font-semibold text-[var(--text-secondary)] uppercase tracking-wide">
            <tr>
              <th className="px-4 py-3">Başlangıç</th>
              <th className="px-4 py-3">Bitiş</th>
              <th className="px-4 py-3">Durum</th>
              <th className="px-4 py-3">Ücret</th>
              <th className="px-4 py-3">user / bike</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[var(--border)]">
            {rentals.map((r) => (
              <tr key={r.id} className="hover:bg-[var(--background)] transition-colors">
                <td className="px-4 py-3 text-xs whitespace-nowrap text-[var(--foreground)]">
                  {new Date(r.start_time).toLocaleString("tr-TR")}
                </td>
                <td className="px-4 py-3 text-xs whitespace-nowrap text-[var(--text-secondary)]">
                  {r.end_time ? new Date(r.end_time).toLocaleString("tr-TR") : "—"}
                </td>
                <td className="px-4 py-3">
                  <span
                    className={`rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                      statusStyle[r.status] ?? "bg-gray-100 text-gray-600"
                    }`}
                  >
                    {r.status}
                  </span>
                </td>
                <td className="px-4 py-3 tabular-nums font-medium text-[var(--foreground)]">
                  {r.total_price != null ? `${r.total_price} TL` : "—"}
                </td>
                <td className="px-4 py-3 font-mono text-[10px] text-[var(--text-hint)]">
                  {r.user_id.slice(0, 8)}… / {r.bike_id.slice(0, 8)}…
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

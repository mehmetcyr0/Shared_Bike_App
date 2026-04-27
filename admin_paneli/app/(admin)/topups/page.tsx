import { getServiceRoleClient } from "@/lib/supabase/admin";
import { TopupRequestActions } from "@/components/TopupRequestActions";

type TopupRow = {
  id: string;
  user_id: string;
  amount: number;
  reference_code: string;
  bank_name: string | null;
  note: string | null;
  receipt_path: string | null;
  status: "pending" | "approved" | "rejected" | "cancelled";
  created_at: string;
  reviewed_at: string | null;
  rejection_reason: string | null;
  user?: { email?: string | null; full_name?: string | null } | null;
  reviewer?: { email?: string | null; full_name?: string | null } | null;
};

function fmtTry(n: unknown) {
  const num = typeof n === "number" ? n : Number(n);
  if (!Number.isFinite(num)) return "-";
  return num.toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

function badge(status: TopupRow["status"]) {
  const base = "inline-flex items-center rounded-full px-2 py-0.5 text-xs font-semibold border";
  switch (status) {
    case "pending":
      return <span className={`${base} bg-amber-50 text-amber-800 border-amber-200`}>Beklemede</span>;
    case "approved":
      return <span className={`${base} bg-green-50 text-green-700 border-green-200`}>Onaylandı</span>;
    case "rejected":
      return <span className={`${base} bg-red-50 text-red-700 border-red-200`}>Reddedildi</span>;
    case "cancelled":
      return <span className={`${base} bg-gray-50 text-gray-600 border-gray-200`}>İptal</span>;
  }
}

export default async function TopupsPage() {
  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .schema("public")
    .from("topup_requests")
    .select(
      [
        "id",
        "user_id",
        "amount",
        "reference_code",
        "bank_name",
        "note",
        "receipt_path",
        "status",
        "created_at",
        "reviewed_at",
        "rejection_reason",
        "user:users!topup_requests_user_id_fkey(email, full_name)",
        "reviewer:users!topup_requests_reviewed_by_fkey(email, full_name)",
      ].join(", ")
    )
    .order("created_at", { ascending: false })
    .limit(200);

  if (error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{error.message}</p>;

  const rows = (data ?? []) as unknown as TopupRow[];
  const pendingCount = rows.filter((r) => r.status === "pending").length;

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-[var(--foreground)]">Ödeme Talepleri</h1>
          <p className="text-sm text-[var(--text-secondary)]">
            {rows.length} kayıt • {pendingCount} beklemede
          </p>
        </div>
      </div>

      <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-white shadow-sm">
        <table className="min-w-[1080px] w-full text-left text-sm">
          <thead className="border-b border-[var(--border)] text-xs font-semibold text-[var(--text-secondary)] uppercase tracking-wide">
            <tr className="bg-[var(--background)]">
              <th className="px-4 py-3">Durum</th>
              <th className="px-4 py-3">Kullanıcı</th>
              <th className="px-4 py-3">Tutar</th>
              <th className="px-4 py-3">Referans</th>
              <th className="px-4 py-3">Banka / Not</th>
              <th className="px-4 py-3">Tarih</th>
              <th className="px-4 py-3 text-right">İşlem</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[var(--border)]">
            {rows.map((r) => {
              const userLabel = r.user?.email || r.user?.full_name || `${r.user_id.slice(0, 12)}…`;
              const canAct = r.status === "pending";
              return (
                <tr key={r.id} className="hover:bg-[var(--background)] transition-colors">
                  <td className="px-4 py-3">{badge(r.status)}</td>
                  <td className="px-4 py-3">
                    <div className="font-semibold text-[var(--foreground)]">{userLabel}</div>
                    <div className="text-[10px] text-[var(--text-hint)] mt-0.5 font-mono">
                      {r.user_id.slice(0, 8)}… • {r.id.slice(0, 8)}…
                    </div>
                  </td>
                  <td className="px-4 py-3 tabular-nums font-semibold" style={{ color: "var(--primary)" }}>
                    {fmtTry(r.amount)} <span className="text-[var(--text-secondary)] font-medium">TL</span>
                  </td>
                  <td className="px-4 py-3">
                    <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs">
                      {r.reference_code}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <div className="text-xs text-[var(--foreground)]">{r.bank_name ?? "-"}</div>
                    {r.note && <div className="text-[11px] text-[var(--text-hint)] mt-0.5 line-clamp-2">{r.note}</div>}
                    {r.rejection_reason && (
                      <div className="text-[11px] text-red-600 mt-0.5">Neden: {r.rejection_reason}</div>
                    )}
                    {r.reviewed_at && (
                      <div className="text-[11px] text-[var(--text-hint)] mt-1">
                        İnceleyen: {r.reviewer?.email || r.reviewer?.full_name || "-"}
                      </div>
                    )}
                  </td>
                  <td className="px-4 py-3 text-xs text-[var(--text-secondary)] tabular-nums">
                    {new Date(r.created_at).toLocaleString("tr-TR")}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <TopupRequestActions id={r.id} disabled={!canAct} />
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </div>
  );
}


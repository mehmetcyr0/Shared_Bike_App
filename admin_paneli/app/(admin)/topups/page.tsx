import { getServiceRoleClient } from "@/lib/supabase/admin";
import { TopupRequestActions } from "@/components/TopupRequestActions";
import { PageHeader, CountBadge, AlertBadge } from "@/components/ui/PageHeader";
import { DataTable, Thead, Th, Tbody, Td, Tr, EmptyRow, ErrorCard } from "@/components/ui/DataTable";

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
  if (!Number.isFinite(num)) return "—";
  return num.toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

const statusConfig: Record<
  TopupRow["status"],
  { label: string; dot: string; pill: string }
> = {
  pending:   { label: "Beklemede", dot: "bg-amber-500",  pill: "border-amber-200 bg-amber-50 text-amber-800" },
  approved:  { label: "Onaylandı", dot: "bg-green-500",  pill: "border-green-200 bg-green-50 text-green-700" },
  rejected:  { label: "Reddedildi",dot: "bg-red-500",    pill: "border-red-200 bg-red-50 text-red-700" },
  cancelled: { label: "İptal",     dot: "bg-gray-400",   pill: "border-gray-200 bg-gray-50 text-gray-600" },
};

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

  if (error) return <ErrorCard message={error.message} />;

  const rows = (data ?? []) as unknown as TopupRow[];
  const pendingCount = rows.filter((r) => r.status === "pending").length;
  const approvedTotal = rows
    .filter((r) => r.status === "approved")
    .reduce((a, r) => a + (r.amount ?? 0), 0);

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Finansal işlemler"
        title="Ödeme Talepleri"
        description="IBAN yoluyla yapılan bakiye yükleme taleplerini onaylayın veya reddedin"
        badge={
          <>
            <CountBadge count={rows.length} label="kayıt" />
            <AlertBadge count={pendingCount} label="beklemede" />
          </>
        }
      />

      {/* Özet kartlar */}
      <div className="grid grid-cols-3 gap-4">
        {[
          {
            label: "Bekleyen onay",
            value: pendingCount,
            formatted: String(pendingCount),
            color: pendingCount > 0 ? "text-amber-700" : "text-[var(--foreground)]",
            bg: pendingCount > 0 ? "bg-amber-50" : "bg-[var(--card)]",
          },
          {
            label: "Toplam talep",
            value: rows.length,
            formatted: String(rows.length),
            color: "text-[var(--foreground)]",
            bg: "bg-[var(--card)]",
          },
          {
            label: "Onaylanan toplam",
            value: approvedTotal,
            formatted:
              approvedTotal.toLocaleString("tr-TR", {
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              }) + " TL",
            color: "text-[var(--primary)]",
            bg: "bg-[var(--sidebar-active)]",
          },
        ].map((s) => (
          <div
            key={s.label}
            className={`rounded-2xl border border-[var(--border)] ${s.bg} px-5 py-4 shadow-sm`}
          >
            <p className={`text-xl font-bold tabular-nums ${s.color}`}>{s.formatted}</p>
            <p className="mt-0.5 text-xs font-medium text-[var(--text-secondary)]">{s.label}</p>
          </div>
        ))}
      </div>

      <DataTable minWidth="min-w-[1080px]">
        <Thead>
          <Th>Durum</Th>
          <Th>Kullanıcı</Th>
          <Th>Tutar</Th>
          <Th>Referans</Th>
          <Th>Banka / Not</Th>
          <Th>Tarih</Th>
          <Th className="text-right">İşlem</Th>
        </Thead>
        <Tbody>
          {rows.length === 0 && <EmptyRow cols={7} message="Henüz ödeme talebi yok" />}
          {rows.map((r) => {
            const cfg = statusConfig[r.status];
            const canAct = r.status === "pending";
            const userLabel =
              r.user?.full_name || r.user?.email || `${r.user_id.slice(0, 12)}…`;
            return (
              <Tr key={r.id}>
                <Td>
                  <span
                    className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-xs font-semibold ${cfg.pill}`}
                  >
                    <span className={`h-1.5 w-1.5 rounded-full ${cfg.dot}`} />
                    {cfg.label}
                  </span>
                </Td>
                <Td>
                  <div className="font-semibold text-sm text-[var(--foreground)]">{userLabel}</div>
                  <div className="mt-0.5 font-mono text-[10px] text-[var(--text-hint)]">
                    {r.user_id.slice(0, 8)}… · {r.id.slice(0, 8)}…
                  </div>
                </Td>
                <Td>
                  <span className="font-bold tabular-nums text-sm" style={{ color: "var(--primary)" }}>
                    {fmtTry(r.amount)}
                  </span>
                  <span className="ml-1 text-xs font-medium text-[var(--text-secondary)]">TL</span>
                </Td>
                <Td>
                  <span className="rounded-lg bg-[var(--background)] border border-[var(--border)] px-2 py-0.5 font-mono text-xs">
                    {r.reference_code}
                  </span>
                </Td>
                <Td>
                  <div className="text-xs text-[var(--foreground)]">{r.bank_name ?? "—"}</div>
                  {r.note && (
                    <div className="mt-0.5 line-clamp-2 text-[11px] text-[var(--text-hint)]">
                      {r.note}
                    </div>
                  )}
                  {r.rejection_reason && (
                    <div className="mt-0.5 text-[11px] text-red-600">
                      Neden: {r.rejection_reason}
                    </div>
                  )}
                  {r.reviewed_at && (
                    <div className="mt-1 text-[11px] text-[var(--text-hint)]">
                      İnceleyen: {r.reviewer?.email || r.reviewer?.full_name || "—"}
                    </div>
                  )}
                </Td>
                <Td>
                  <div className="text-xs text-[var(--text-secondary)] tabular-nums">
                    {new Date(r.created_at).toLocaleDateString("tr-TR")}
                  </div>
                  <div className="mt-0.5 text-[11px] text-[var(--text-hint)]">
                    {new Date(r.created_at).toLocaleTimeString("tr-TR", {
                      hour: "2-digit",
                      minute: "2-digit",
                    })}
                  </div>
                </Td>
                <Td className="text-right">
                  <TopupRequestActions id={r.id} disabled={!canAct} />
                </Td>
              </Tr>
            );
          })}
        </Tbody>
      </DataTable>
    </div>
  );
}

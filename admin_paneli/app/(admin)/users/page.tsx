import { getServiceRoleClient } from "@/lib/supabase/admin";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { UserEditForm, type UserRow } from "@/components/UserEditForm";
import { PageHeader, CountBadge } from "@/components/ui/PageHeader";
import { ErrorCard } from "@/components/ui/DataTable";

export default async function UsersPage() {
  const supabase = await createServerSupabaseClient();
  const {
    data: { user: authUser },
  } = await supabase.auth.getUser();

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("users")
    .select("id, email, full_name, phone, is_admin, balance, created_at")
    .order("created_at", { ascending: false });

  if (error) return <ErrorCard message={error.message} />;

  const rows = (data ?? []) as UserRow[];
  const adminCount = rows.filter((u) => u.is_admin).length;
  const totalBalance = rows.reduce((a, u) => a + (u.balance ?? 0), 0);

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Hesap yönetimi"
        title="Kullanıcılar"
        description="Kullanıcı bilgilerini, bakiyelerini ve rol atamalarını düzenleyin"
        badge={<CountBadge count={rows.length} label="kullanıcı" />}
      />

      <div className="grid grid-cols-3 gap-4">
        {[
          {
            label: "Toplam kullanıcı",
            value: rows.length,
            formatted: String(rows.length),
            color: "text-[var(--foreground)]",
            bg: "bg-[var(--card)]",
          },
          {
            label: "Admin sayısı",
            value: adminCount,
            formatted: String(adminCount),
            color: "text-[var(--primary)]",
            bg: "bg-[var(--sidebar-active)]",
          },
          {
            label: "Toplam bakiye",
            value: totalBalance,
            formatted:
              totalBalance.toLocaleString("tr-TR", {
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              }) + " TL",
            color: "text-blue-700",
            bg: "bg-blue-50",
          },
        ].map((s) => (
          <div
            key={s.label}
            className={`rounded-2xl border border-[var(--border)] ${s.bg} px-5 py-4 shadow-sm`}
          >
            <p className={`text-2xl font-bold tabular-nums ${s.color}`}>{s.formatted}</p>
            <p className="mt-0.5 text-xs font-medium text-[var(--text-secondary)]">{s.label}</p>
          </div>
        ))}
      </div>

      {rows.length === 0 ? (
        <div className="flex flex-col items-center gap-3 rounded-2xl border border-dashed border-[var(--border)] bg-[var(--card)] py-16 text-center shadow-sm">
          <svg
            className="h-12 w-12 text-[var(--border)]"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="1.5"
            aria-hidden
          >
            <path strokeLinecap="round" d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
            <circle cx="9" cy="7" r="4" />
          </svg>
          <p className="text-sm text-[var(--text-secondary)]">Henüz kullanıcı yok</p>
        </div>
      ) : (
        <section className="space-y-2">
          {/* Sütun başlıkları */}
          <div className="hidden sm:grid sm:grid-cols-12 gap-2 rounded-xl bg-[var(--background)] border border-[var(--border)] px-4 py-2 text-xs font-semibold uppercase tracking-wide text-[var(--text-secondary)]">
            <div className="col-span-3">E-posta / ID</div>
            <div className="col-span-2">Ad</div>
            <div className="col-span-2">Telefon</div>
            <div className="col-span-2">Bakiye</div>
            <div className="col-span-1">Admin</div>
            <div className="col-span-2" />
          </div>
          <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-[var(--card)] shadow-sm">
            <div className="min-w-[860px]">
              {rows.map((u) => (
                <UserEditForm key={u.id} user={u} currentUserId={authUser?.id ?? ""} />
              ))}
            </div>
          </div>
        </section>
      )}
    </div>
  );
}

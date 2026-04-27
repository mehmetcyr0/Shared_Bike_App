import { getServiceRoleClient } from "@/lib/supabase/admin";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { UserEditForm, type UserRow } from "@/components/UserEditForm";

export default async function UsersPage() {
  const supabase = await createServerSupabaseClient();
  const { data: { user: authUser } } = await supabase.auth.getUser();

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("users")
    .select("id, email, full_name, phone, is_admin, balance, created_at")
    .order("created_at", { ascending: false });

  if (error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{error.message}</p>;

  const rows = (data ?? []) as UserRow[];

  return (
    <div>
      <div className="mb-5">
        <h1 className="text-2xl font-bold text-[var(--foreground)]">Kullanıcılar</h1>
        <p className="text-sm text-[var(--text-secondary)]">{rows.length} kullanıcı kayıtlı</p>
      </div>
      <div className="overflow-x-auto rounded-2xl border border-[var(--border)] bg-white shadow-sm">
        <div className="min-w-[860px]">
          {rows.map((u) => (
            <UserEditForm key={u.id} user={u} currentUserId={authUser?.id ?? ""} />
          ))}
        </div>
      </div>
    </div>
  );
}

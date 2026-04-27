import { redirect } from "next/navigation";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { getServiceRoleClient } from "@/lib/supabase/admin";

/** Sunucu bileşenlerinde: oturum + is_admin doğrula */
export async function assertAdminSession(): Promise<void> {
  const supabase = await createServerSupabaseClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  try {
    const admin = getServiceRoleClient();
    const { data } = await admin.from("users").select("is_admin").eq("id", user.id).maybeSingle();
    if (!data?.is_admin) redirect("/login?error=unauthorized");
  } catch {
    redirect("/login?error=config");
  }
}

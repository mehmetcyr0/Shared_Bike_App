import { NextResponse } from "next/server";
import { createServerSupabaseClient } from "@/lib/supabase/server";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export type AdminContext = { userId: string };

export async function requireAdmin(): Promise<
  { ok: true; ctx: AdminContext } | { ok: false; response: NextResponse }
> {
  try {
    const supabase = await createServerSupabaseClient();
    const {
      data: { user },
      error: authError,
    } = await supabase.auth.getUser();

    if (authError || !user) {
      return {
        ok: false,
        response: NextResponse.json({ error: "Oturum gerekli" }, { status: 401 }),
      };
    }

    const admin = getServiceRoleClient();
    const { data: row, error } = await admin
      .from("users")
      .select("is_admin")
      .eq("id", user.id)
      .maybeSingle();

    if (error) {
      return {
        ok: false,
        response: NextResponse.json(
          { error: "Kullanıcı doğrulanamadı", detail: error.message },
          { status: 500 }
        ),
      };
    }

    if (!row?.is_admin) {
      return {
        ok: false,
        response: NextResponse.json({ error: "Yetkisiz" }, { status: 403 }),
      };
    }

    return { ok: true, ctx: { userId: user.id } };
  } catch (e) {
    const msg = e instanceof Error ? e.message : "Yapılandırma hatası";
    return {
      ok: false,
      response: NextResponse.json({ error: msg }, { status: 500 }),
    };
  }
}

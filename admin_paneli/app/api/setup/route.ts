import { NextResponse } from "next/server";
import { getServiceRoleClient } from "@/lib/supabase/admin";

/**
 * Geçici kurulum endpoint'i — admin Auth kullanıcısı oluşturur.
 * Kullandıktan sonra bu dosyayı silin.
 * GET /api/setup
 */
export async function GET() {
  const admin = getServiceRoleClient();

  const email = "admin@binelim.com";
  const password = "Admin123!";

  // 1. Auth'ta kullanıcı oluştur (varsa güncelle)
  const { data: existing } = await admin.auth.admin.listUsers();
  const existingUser = existing?.users?.find((u) => u.email === email);

  let authUserId: string;

  if (existingUser) {
    // Şifreyi güncelle
    const { data, error } = await admin.auth.admin.updateUserById(existingUser.id, {
      password,
      email_confirm: true,
    });
    if (error) {
      return NextResponse.json({ error: error.message }, { status: 500 });
    }
    authUserId = data.user.id;
  } else {
    // Yeni oluştur
    const { data, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });
    if (error) {
      return NextResponse.json({ error: error.message }, { status: 500 });
    }
    authUserId = data.user.id;
  }

  // 2. public.users'da aynı id ile admin kaydı olduğundan emin ol
  await admin.from("users").delete().eq("email", email);
  const { error: upsertErr } = await admin.from("users").insert({
    id: authUserId,
    email,
    full_name: "Admin Kullanıcı",
    phone: "+90 555 987 6543",
    password_hash: "",
    is_admin: true,
    balance: 500,
  });

  if (upsertErr) {
    return NextResponse.json({ error: upsertErr.message }, { status: 500 });
  }

  return NextResponse.json({
    ok: true,
    message: `Admin kullanıcı hazır. E-posta: ${email} — Şifre: ${password}`,
    userId: authUserId,
  });
}

import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function GET() {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("users")
    .select("id, email, full_name, phone, is_admin, balance, created_at")
    .order("created_at", { ascending: false });

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }
  return NextResponse.json(data ?? []);
}

export async function PATCH(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  const userId = body?.id as string | undefined;
  if (!userId) {
    return NextResponse.json({ error: "id gerekli" }, { status: 400 });
  }

  if (userId === gate.ctx.userId && body?.is_admin === false) {
    return NextResponse.json({ error: "Kendi admin yetkinizi kaldıramazsınız" }, { status: 400 });
  }

  const patch: Record<string, unknown> = {};
  if ("full_name" in body) patch.full_name = body.full_name == null ? null : String(body.full_name);
  if ("phone" in body) patch.phone = body.phone == null ? null : String(body.phone);
  if ("is_admin" in body) patch.is_admin = Boolean(body.is_admin);
  if ("balance" in body && body.balance != null) {
    patch.balance = Number(body.balance);
  }

  if (Object.keys(patch).length === 0) {
    return NextResponse.json({ error: "Güncellenecek alan yok" }, { status: 400 });
  }

  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("users").update(patch).eq("id", userId).select().single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json(data);
}

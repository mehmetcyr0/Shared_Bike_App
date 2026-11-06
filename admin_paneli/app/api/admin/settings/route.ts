import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function GET() {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("app_settings")
    .select("*")
    .order("updated_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }
  return NextResponse.json(data);
}

export async function PATCH(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  if (!body?.id) {
    return NextResponse.json({ error: "Kayıt id gerekli (app_settings.id)" }, { status: 400 });
  }

  const patch: Record<string, unknown> = {
    updated_at: new Date().toISOString(),
  };
  if ("price_per_minute" in body) patch.price_per_minute = Number(body.price_per_minute);
  if ("min_topup" in body) patch.min_topup = Number(body.min_topup);
  if ("max_topup" in body) patch.max_topup = Number(body.max_topup);
  if ("min_rental_balance" in body) patch.min_rental_balance = Number(body.min_rental_balance);
  if ("topup_recipient_name" in body) patch.topup_recipient_name = body.topup_recipient_name == null ? null : String(body.topup_recipient_name);
  if ("topup_bank_name" in body) patch.topup_bank_name = body.topup_bank_name == null ? null : String(body.topup_bank_name);
  if ("topup_iban" in body) patch.topup_iban = body.topup_iban == null ? null : String(body.topup_iban);

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("app_settings")
    .update(patch)
    .eq("id", String(body.id))
    .select()
    .single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json(data);
}

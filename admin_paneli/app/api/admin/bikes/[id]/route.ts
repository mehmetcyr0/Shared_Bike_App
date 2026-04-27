import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

type Ctx = { params: Promise<{ id: string }> };

export async function PATCH(request: Request, ctx: Ctx) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const { id } = await ctx.params;
  const body = await request.json().catch(() => null);
  if (!body || typeof body !== "object") {
    return NextResponse.json({ error: "Geçersiz gövde" }, { status: 400 });
  }

  const patch: Record<string, unknown> = {};
  if ("qr_code" in body) patch.qr_code = String(body.qr_code);
  if ("station_id" in body) {
    patch.station_id = body.station_id === null || body.station_id === "" ? null : String(body.station_id);
  }
  if ("slot_number" in body) {
    const sn = body.slot_number;
    patch.slot_number = sn === null || sn === "" ? null : parseInt(String(sn), 10);
  }
  if ("is_active" in body) patch.is_active = Boolean(body.is_active);
  if ("is_reserved" in body) patch.is_reserved = Boolean(body.is_reserved);

  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("bikes").update(patch).eq("id", id).select().single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }

  await admin.rpc("sync_stations_available_bikes");
  return NextResponse.json(data);
}

export async function DELETE(_request: Request, ctx: Ctx) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const { id } = await ctx.params;
  const admin = getServiceRoleClient();
  const { error } = await admin.from("bikes").delete().eq("id", id);

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }

  await admin.rpc("sync_stations_available_bikes");
  return NextResponse.json({ ok: true });
}

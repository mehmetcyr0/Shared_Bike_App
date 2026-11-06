import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { assertSlotAvailable, syncStationSlotForBike } from "@/lib/bike-slot";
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
  if ("nfc_uid" in body) {
    patch.nfc_uid = body.nfc_uid === null || body.nfc_uid === "" ? null : String(body.nfc_uid).trim();
  }
  if ("is_active" in body) patch.is_active = Boolean(body.is_active);
  if ("is_reserved" in body) patch.is_reserved = Boolean(body.is_reserved);

  const admin = getServiceRoleClient();

  const { data: current } = await admin.from("bikes").select("station_id, slot_number").eq("id", id).maybeSingle();

  const nextStation =
    "station_id" in patch ? (patch.station_id as string | null) : (current?.station_id as string | null) ?? null;
  const nextSlot =
    "slot_number" in patch
      ? (patch.slot_number as number | null)
      : (current?.slot_number as number | null) ?? null;

  if (nextStation && nextSlot != null) {
    const slotCheck = await assertSlotAvailable(admin, nextStation, nextSlot, id);
    if (!slotCheck.ok) {
      return NextResponse.json({ error: slotCheck.error }, { status: 400 });
    }
  }

  const { data, error } = await admin.from("bikes").update(patch).eq("id", id).select().single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }

  await syncStationSlotForBike(
    admin,
    data.station_id as string | null,
    data.slot_number as number | null,
    id
  );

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

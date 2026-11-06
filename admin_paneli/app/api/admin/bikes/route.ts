import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { assertSlotAvailable, syncStationSlotForBike } from "@/lib/bike-slot";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function GET() {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("bikes").select("*").order("qr_code", { ascending: true });

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }
  return NextResponse.json(data ?? []);
}

export async function POST(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  if (!body?.qr_code) {
    return NextResponse.json({ error: "qr_code gerekli" }, { status: 400 });
  }

  const stationId = body.station_id != null && body.station_id !== "" ? String(body.station_id) : null;
  const slotNumber =
    body.slot_number != null && body.slot_number !== ""
      ? parseInt(String(body.slot_number), 10)
      : null;

  if ((stationId === null) !== (slotNumber === null)) {
    return NextResponse.json(
      { error: "station_id ve slot_number birlikte verilmeli veya ikisi de boş (depo)" },
      { status: 400 }
    );
  }

  const admin = getServiceRoleClient();

  if (stationId != null && slotNumber != null) {
    const slotCheck = await assertSlotAvailable(admin, stationId, slotNumber);
    if (!slotCheck.ok) {
      return NextResponse.json({ error: slotCheck.error }, { status: 400 });
    }
  }

  const nfcUid = body.nfc_uid != null && body.nfc_uid !== "" ? String(body.nfc_uid).trim() : null;
  const { data, error } = await admin
    .from("bikes")
    .insert({
      qr_code: String(body.qr_code),
      nfc_uid: nfcUid,
      station_id: stationId,
      slot_number: slotNumber,
      is_active: body.is_active !== false,
      is_reserved: Boolean(body.is_reserved),
    })
    .select()
    .single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }

  if (stationId && slotNumber != null) {
    await syncStationSlotForBike(admin, stationId, slotNumber, data.id);
  }

  if (stationId) {
    await admin.rpc("sync_stations_available_bikes");
  }

  return NextResponse.json(data);
}

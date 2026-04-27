import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function GET() {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("stations")
    .select("*")
    .order("name", { ascending: true });

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }
  return NextResponse.json(data ?? []);
}

export async function POST(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  if (!body?.name || body.latitude == null || body.longitude == null || body.total_slots == null || !body.iot_device_id) {
    return NextResponse.json(
      { error: "name, latitude, longitude, total_slots, iot_device_id gerekli" },
      { status: 400 }
    );
  }

  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("stations")
    .insert({
      name: String(body.name),
      address: body.address != null ? String(body.address) : null,
      latitude: Number(body.latitude),
      longitude: Number(body.longitude),
      total_slots: Math.max(0, parseInt(String(body.total_slots), 10)),
      iot_device_id: String(body.iot_device_id),
      iot_status: body.iot_status != null ? String(body.iot_status) : "offline",
      available_bikes: body.available_bikes != null ? Math.max(0, parseInt(String(body.available_bikes), 10)) : 0,
    })
    .select()
    .single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json(data);
}

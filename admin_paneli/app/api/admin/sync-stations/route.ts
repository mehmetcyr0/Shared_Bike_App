import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function POST() {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const admin = getServiceRoleClient();
  const { error } = await admin.rpc("sync_stations_available_bikes");

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json({ ok: true });
}

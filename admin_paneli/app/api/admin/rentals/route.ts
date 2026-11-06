import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function GET(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const { searchParams } = new URL(request.url);
  const status = searchParams.get("status");
  const limit = Math.min(200, Math.max(10, parseInt(searchParams.get("limit") ?? "50", 10)));

  const admin = getServiceRoleClient();
  let q = admin.from("rentals").select("*").order("start_time", { ascending: false }).limit(limit);

  if (status && status !== "all") {
    q = q.eq("status", status);
  }

  const { data, error } = await q;

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }
  return NextResponse.json(data ?? []);
}

export async function PATCH(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  const id = body?.id as string | undefined;
  const action = body?.action as "complete" | "cancel" | undefined;

  if (!id || !action) {
    return NextResponse.json({ error: "id ve action gerekli" }, { status: 400 });
  }

  const admin = getServiceRoleClient();

  if (action === "complete") {
    const stationEndId = body?.station_end_id as string | undefined;
    const slotNumber = body?.slot_number != null ? Number(body.slot_number) : 1;
    const chargeBalance = body?.charge_balance !== false;

    const { data, error } = await admin.rpc("admin_end_rental", {
      p_rental_id: id,
      p_admin_id: gate.ctx.userId,
      p_station_end_id: stationEndId ?? null,
      p_slot_number: Number.isFinite(slotNumber) ? slotNumber : 1,
      p_charge_balance: chargeBalance,
    });

    if (error) {
      return NextResponse.json({ error: error.message }, { status: 400 });
    }
    return NextResponse.json({ ok: true, data });
  }

  if (action === "cancel") {
    const { data, error } = await admin.rpc("admin_cancel_rental", {
      p_rental_id: id,
      p_admin_id: gate.ctx.userId,
    });

    if (error) {
      return NextResponse.json({ error: error.message }, { status: 400 });
    }
    return NextResponse.json({ ok: true, data });
  }

  return NextResponse.json({ error: "Geçersiz action" }, { status: 400 });
}

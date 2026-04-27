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
  const keys = [
    "name",
    "address",
    "latitude",
    "longitude",
    "total_slots",
    "available_bikes",
    "iot_device_id",
    "iot_status",
    "last_heartbeat",
  ] as const;

  for (const k of keys) {
    if (k in body && body[k as keyof typeof body] !== undefined) {
      const v = body[k as keyof typeof body];
      if (k === "total_slots" || k === "available_bikes") {
        patch[k] = Math.max(0, parseInt(String(v), 10));
      } else if (k === "latitude" || k === "longitude") {
        patch[k] = Number(v);
      } else if (k === "last_heartbeat") {
        patch[k] = v === null ? null : String(v);
      } else {
        patch[k] = v == null ? null : String(v);
      }
    }
  }

  if (Object.keys(patch).length === 0) {
    return NextResponse.json({ error: "Güncellenecek alan yok" }, { status: 400 });
  }

  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("stations").update(patch).eq("id", id).select().single();

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json(data);
}

export async function DELETE(_request: Request, ctx: Ctx) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const { id } = await ctx.params;
  const admin = getServiceRoleClient();
  const { error } = await admin.from("stations").delete().eq("id", id);

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 400 });
  }
  return NextResponse.json({ ok: true });
}

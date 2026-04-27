import { NextResponse } from "next/server";
import { requireAdmin } from "@/lib/admin-api";
import { getServiceRoleClient } from "@/lib/supabase/admin";

export async function PATCH(request: Request) {
  const gate = await requireAdmin();
  if (!gate.ok) return gate.response;

  const body = await request.json().catch(() => null);
  const id = body?.id as string | undefined;
  const action = body?.action as "approve" | "reject" | undefined;
  const reason = body?.reason as string | undefined;

  if (!id || !action) {
    return NextResponse.json({ error: "id ve action gerekli" }, { status: 400 });
  }

  const admin = getServiceRoleClient();

  if (action === "approve") {
    const { data, error } = await admin.rpc("approve_topup_request", {
      p_request_id: id,
      p_admin_id: gate.ctx.userId,
    });
    if (error) return NextResponse.json({ error: error.message }, { status: 400 });
    return NextResponse.json({ ok: true, data });
  }

  if (action === "reject") {
    const { data, error } = await admin.rpc("reject_topup_request", {
      p_request_id: id,
      p_admin_id: gate.ctx.userId,
      p_reason: reason ?? "",
    });
    if (error) return NextResponse.json({ error: error.message }, { status: 400 });
    return NextResponse.json({ ok: true, data });
  }

  return NextResponse.json({ error: "Geçersiz action" }, { status: 400 });
}


import { SupabaseClient } from "@supabase/supabase-js";

/** Slotta baska bisiklet var mi? (excludeBikeId: guncellemede mevcut bisiklet) */
export async function assertSlotAvailable(
  admin: SupabaseClient,
  stationId: string,
  slotNumber: number,
  excludeBikeId?: string
): Promise<{ ok: true } | { ok: false; error: string }> {
  let q = admin
    .from("bikes")
    .select("id, qr_code")
    .eq("station_id", stationId)
    .eq("slot_number", slotNumber)
    .eq("is_active", true)
    .eq("is_reserved", false);

  if (excludeBikeId) {
    q = q.neq("id", excludeBikeId);
  }

  const { data, error } = await q.limit(1);
  if (error) {
    return { ok: false, error: error.message };
  }

  const occupant = data?.[0] as { id: string; qr_code: string } | undefined;
  if (occupant) {
    return {
      ok: false,
      error: `Slot ${slotNumber} dolu (${occupant.qr_code}). Her slotta yalnızca 1 bisiklet olabilir.`,
    };
  }

  return { ok: true };
}

/** Bisiklet slot atamasindan sonra station_slots senkronu */
export async function syncStationSlotForBike(
  admin: SupabaseClient,
  stationId: string | null,
  slotNumber: number | null,
  bikeId: string
) {
  if (!stationId || slotNumber == null) {
    await admin
      .from("station_slots")
      .update({ current_bike_id: null, updated_at: new Date().toISOString() })
      .eq("current_bike_id", bikeId);
    return;
  }

  await admin
    .from("station_slots")
    .update({ current_bike_id: null, updated_at: new Date().toISOString() })
    .eq("current_bike_id", bikeId);

  await admin
    .from("station_slots")
    .update({ current_bike_id: bikeId, updated_at: new Date().toISOString() })
    .eq("station_id", stationId)
    .eq("slot_number", slotNumber);
}

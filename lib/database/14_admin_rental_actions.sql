-- Admin panel: kiralama bitir / iptal (service role + p_admin_id)
-- Supabase SQL Editor'da calistirin.

CREATE OR REPLACE FUNCTION public.admin_end_rental(
  p_rental_id uuid,
  p_admin_id uuid,
  p_station_end_id uuid DEFAULT NULL,
  p_slot_number integer DEFAULT 1,
  p_charge_balance boolean DEFAULT true
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  settings public.app_settings;
  v_station_end uuid;
  v_minutes int;
  v_total numeric;
BEGIN
  IF NOT public.is_admin(p_admin_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kiralama bulunamadi';
  END IF;
  IF r.status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'Kiralama aktif degil';
  END IF;

  v_station_end := COALESCE(p_station_end_id, r.station_start_id);
  IF v_station_end IS NULL THEN
    RAISE EXCEPTION 'Bitis istasyonu gerekli';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.bikes b
    WHERE b.station_id = v_station_end
      AND b.slot_number = GREATEST(1, COALESCE(p_slot_number, 1))
      AND b.is_active = true
      AND b.is_reserved = false
      AND b.id IS DISTINCT FROM r.bike_id
      AND NOT EXISTS (
        SELECT 1 FROM public.rentals r2
        WHERE r2.bike_id = b.id AND r2.status = 'active'
      )
  ) THEN
    RAISE EXCEPTION 'Slot dolu — bu slotta baska bisiklet var';
  END IF;

  SELECT * INTO settings FROM public.app_settings LIMIT 1;
  v_minutes := GREATEST(1, EXTRACT(EPOCH FROM (now() - COALESCE(r.start_time, now())))::int / 60);
  v_total := round(v_minutes * COALESCE(settings.price_per_minute, 1.50), 2);

  UPDATE public.rentals
  SET
    station_end_id = v_station_end,
    end_time = now(),
    status = 'completed',
    total_price = v_total
  WHERE id = p_rental_id;

  IF p_charge_balance AND v_total > 0 THEN
    UPDATE public.users
    SET balance = balance - v_total
    WHERE id = r.user_id;

    INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
    VALUES (
      r.user_id,
      r.id,
      v_total,
      'payment',
      'Admin kiralama bitirme — ' || v_minutes || ' dk'
    );
  END IF;

  UPDATE public.bikes
  SET
    station_id = v_station_end,
    slot_number = GREATEST(1, COALESCE(p_slot_number, 1)),
    is_reserved = false
  WHERE id = r.bike_id;

  IF to_regclass('public.station_slots') IS NOT NULL THEN
    UPDATE public.station_slots
    SET current_bike_id = r.bike_id, updated_at = now()
    WHERE station_id = v_station_end
      AND slot_number = GREATEST(1, COALESCE(p_slot_number, 1));
  END IF;

  PERFORM public.sync_stations_available_bikes();

  RETURN json_build_object(
    'id', r.id,
    'status', 'completed',
    'total_price', v_total,
    'minutes', v_minutes,
    'station_end_id', v_station_end
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_cancel_rental(
  p_rental_id uuid,
  p_admin_id uuid
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
BEGIN
  IF NOT public.is_admin(p_admin_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kiralama bulunamadi';
  END IF;
  IF r.status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'Kiralama aktif degil';
  END IF;

  UPDATE public.rentals
  SET status = 'cancelled', end_time = now(), total_price = 0
  WHERE id = p_rental_id;

  UPDATE public.bikes
  SET is_reserved = false
  WHERE id = r.bike_id;

  PERFORM public.sync_stations_available_bikes();

  RETURN json_build_object('id', r.id, 'status', 'cancelled');
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_end_rental(uuid, uuid, uuid, integer, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_cancel_rental(uuid, uuid) TO authenticated;

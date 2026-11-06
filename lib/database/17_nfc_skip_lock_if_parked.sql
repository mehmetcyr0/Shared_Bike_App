-- NFC: bisiklet zaten slotta park edilmisse tekrar kilitleme (lock=false)
-- Supabase SQL Editor'da calistirin.

CREATE OR REPLACE FUNCTION public.station_nfc_return(
  p_station_id uuid,
  p_slot_number integer,
  p_device_secret text,
  p_nfc_uid text
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_slot station_slots%ROWTYPE;
  v_bike bikes%ROWTYPE;
  v_rental rentals%ROWTYPE;
  v_price_per_min numeric(10,2);
  v_minutes integer;
  v_total numeric(10,2);
  v_user_balance numeric(12,2);
  v_occupant uuid;
BEGIN
  SELECT * INTO v_slot
  FROM public.station_slots
  WHERE station_id = p_station_id
    AND slot_number = p_slot_number;

  IF v_slot.id IS NULL THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'slot_not_found');
  END IF;

  IF trim(v_slot.iot_device_id) IS DISTINCT FROM trim(p_device_secret) THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'auth_failed');
  END IF;

  SELECT * INTO v_bike
  FROM public.bikes
  WHERE lower(replace(nfc_uid, ':', '')) = lower(replace(p_nfc_uid, ':', ''));

  IF v_bike.id IS NULL THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'bike_not_found');
  END IF;

  SELECT b.id INTO v_occupant
  FROM public.bikes b
  WHERE b.station_id = p_station_id
    AND b.slot_number = p_slot_number
    AND b.is_active = true
    AND b.is_reserved = false
    AND b.id IS DISTINCT FROM v_bike.id
    AND NOT EXISTS (
      SELECT 1 FROM public.rentals r
      WHERE r.bike_id = b.id AND r.status = 'active'
    )
  LIMIT 1;

  IF v_occupant IS NOT NULL
     OR (v_slot.current_bike_id IS NOT NULL AND v_slot.current_bike_id IS DISTINCT FROM v_bike.id) THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'slot_occupied');
  END IF;

  SELECT * INTO v_rental
  FROM public.rentals
  WHERE bike_id = v_bike.id
    AND status = 'active'
  ORDER BY start_time DESC
  LIMIT 1;

  IF v_rental.id IS NULL THEN
    -- Zaten bu slotta park edilmis: tekrar kilitleme
    IF v_bike.station_id = p_station_id
       AND v_bike.slot_number = p_slot_number
       AND NOT v_bike.is_reserved THEN
      IF v_slot.current_bike_id IS DISTINCT FROM v_bike.id THEN
        UPDATE public.station_slots
        SET current_bike_id = v_bike.id, updated_at = now()
        WHERE id = v_slot.id;
      END IF;

      RETURN json_build_object(
        'success', true,
        'lock', false,
        'rental_ended', false,
        'already_parked', true,
        'info', 'already_parked'
      );
    END IF;

    UPDATE public.bikes
    SET station_id = p_station_id, slot_number = p_slot_number, is_reserved = false
    WHERE id = v_bike.id;

    UPDATE public.station_slots
    SET current_bike_id = v_bike.id, updated_at = now()
    WHERE id = v_slot.id;

    PERFORM sync_stations_available_bikes();

    RETURN json_build_object(
      'success', true,
      'lock', true,
      'rental_ended', false,
      'already_parked', false,
      'info', 'no_active_rental'
    );
  END IF;

  SELECT price_per_minute INTO v_price_per_min
  FROM public.app_settings
  LIMIT 1;

  IF v_price_per_min IS NULL THEN
    v_price_per_min := 1.50;
  END IF;

  v_minutes := GREATEST(1, EXTRACT(EPOCH FROM (now() - v_rental.start_time)) / 60)::integer;
  v_total := v_minutes * v_price_per_min;

  UPDATE public.rentals
  SET status = 'completed',
      end_time = now(),
      station_end_id = p_station_id,
      total_price = v_total
  WHERE id = v_rental.id;

  SELECT balance INTO v_user_balance FROM public.users WHERE id = v_rental.user_id;

  UPDATE public.users
  SET balance = balance - v_total
  WHERE id = v_rental.user_id;

  INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
  VALUES (v_rental.user_id, v_rental.id, -v_total, 'payment',
    'Kiralama #' || left(v_rental.id::text, 8) || ' — ' || v_minutes || ' dk');

  UPDATE public.bikes
  SET station_id = p_station_id,
      slot_number = p_slot_number,
      is_reserved = false
  WHERE id = v_bike.id;

  UPDATE public.station_slots
  SET current_bike_id = v_bike.id, updated_at = now()
  WHERE id = v_slot.id;

  PERFORM sync_stations_available_bikes();

  RETURN json_build_object(
    'success', true,
    'lock', true,
    'rental_ended', true,
    'already_parked', false,
    'rental_id', v_rental.id,
    'user_id', v_rental.user_id,
    'total_price', v_total,
    'minutes', v_minutes
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.station_nfc_return(uuid, integer, text, text) TO anon, authenticated;

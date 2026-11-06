-- Binelim: NFC ile fiziksel iade sistemi
-- Her slot = bir Deneyap kart (RC522 + step motor)
-- Kaynak: lib/database/09_nfc_dock.sql

-- ---------------------------------------------------------------------------
-- station_slots tablosu (01_schema.sql icinde de var; idempotent)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.station_slots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid NOT NULL REFERENCES public.stations (id) ON DELETE CASCADE,
  slot_number integer NOT NULL,
  iot_device_id text NOT NULL UNIQUE,
  pending_unlock boolean NOT NULL DEFAULT false,
  pending_lock boolean NOT NULL DEFAULT false,
  current_bike_id uuid REFERENCES public.bikes (id) ON DELETE SET NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (station_id, slot_number)
);

CREATE INDEX IF NOT EXISTS idx_station_slots_bike
  ON public.station_slots (current_bike_id);

-- bikes.nfc_uid (idempotent)
ALTER TABLE public.bikes ADD COLUMN IF NOT EXISTS nfc_uid text UNIQUE;

-- ===========================================================================
-- station_slot_poll: Deneyap her slottan bunu cagırır (unlock/lock bayraklari)
-- ===========================================================================
CREATE OR REPLACE FUNCTION public.station_slot_poll(
  p_station_id uuid,
  p_slot_number integer,
  p_device_secret text
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_slot station_slots%ROWTYPE;
BEGIN
  SELECT * INTO v_slot
  FROM public.station_slots
  WHERE station_id = p_station_id
    AND slot_number = p_slot_number;

  IF v_slot.id IS NULL THEN
    RETURN json_build_object('unlock', false, 'lock', false, 'error', 'slot_not_found');
  END IF;

  IF trim(v_slot.iot_device_id) IS DISTINCT FROM trim(p_device_secret) THEN
    RETURN json_build_object('unlock', false, 'lock', false, 'error', 'auth_failed');
  END IF;

  IF v_slot.pending_unlock THEN
    UPDATE public.station_slots
    SET pending_unlock = false, updated_at = now()
    WHERE id = v_slot.id;
    RETURN json_build_object('unlock', true, 'lock', false);
  END IF;

  IF v_slot.pending_lock THEN
    UPDATE public.station_slots
    SET pending_lock = false, updated_at = now()
    WHERE id = v_slot.id;
    RETURN json_build_object('unlock', false, 'lock', true);
  END IF;

  RETURN json_build_object('unlock', false, 'lock', false);
END;
$$;

-- ===========================================================================
-- station_nfc_return: NFC okunduğunda kiralama otomatik bitirilir
-- ===========================================================================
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
BEGIN
  -- 1. Slot ve cihaz dogrulama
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

  -- 2. NFC UID ile bisikleti bul
  SELECT * INTO v_bike
  FROM public.bikes
  WHERE lower(replace(nfc_uid, ':', '')) = lower(replace(p_nfc_uid, ':', ''));

  IF v_bike.id IS NULL THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'bike_not_found');
  END IF;

  -- Slot dolu mu? (baska bisiklet veya current_bike_id)
  IF EXISTS (
    SELECT 1 FROM public.bikes b
    WHERE b.station_id = p_station_id
      AND b.slot_number = p_slot_number
      AND b.is_active = true
      AND b.is_reserved = false
      AND b.id IS DISTINCT FROM v_bike.id
      AND NOT EXISTS (
        SELECT 1 FROM public.rentals r
        WHERE r.bike_id = b.id AND r.status = 'active'
      )
  ) OR (
    v_slot.current_bike_id IS NOT NULL
    AND v_slot.current_bike_id IS DISTINCT FROM v_bike.id
  ) THEN
    RETURN json_build_object('success', false, 'lock', false, 'error', 'slot_occupied');
  END IF;

  -- 3. Aktif kiralamayi bul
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

    -- Aktif kiralama yok — bisikleti park et ve kilitle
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

  -- 4. Ucret hesapla
  SELECT price_per_minute INTO v_price_per_min
  FROM public.app_settings
  LIMIT 1;

  IF v_price_per_min IS NULL THEN
    v_price_per_min := 1.50;
  END IF;

  v_minutes := GREATEST(1, EXTRACT(EPOCH FROM (now() - v_rental.start_time)) / 60)::integer;
  v_total := v_minutes * v_price_per_min;

  -- 5. Kiralamayi bitir
  UPDATE public.rentals
  SET status = 'completed',
      end_time = now(),
      station_end_id = p_station_id,
      total_price = v_total
  WHERE id = v_rental.id;

  -- 6. Bakiye dus (negatife gidebilir — kullanici borclu kalir)
  SELECT balance INTO v_user_balance FROM public.users WHERE id = v_rental.user_id;

  UPDATE public.users
  SET balance = balance - v_total
  WHERE id = v_rental.user_id;

  INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
  VALUES (v_rental.user_id, v_rental.id, -v_total, 'payment',
    'Kiralama #' || left(v_rental.id::text, 8) || ' — ' || v_minutes || ' dk');

  -- 7. Bisikleti park et
  UPDATE public.bikes
  SET station_id = p_station_id,
      slot_number = p_slot_number,
      is_reserved = false
  WHERE id = v_bike.id;

  -- 8. Slot guncelle
  UPDATE public.station_slots
  SET current_bike_id = v_bike.id, updated_at = now()
  WHERE id = v_slot.id;

  -- 9. Istasyon sayaclarini guncelle
  PERFORM sync_stations_available_bikes();

  -- 10. Basari + kilitle komutu
  RETURN json_build_object(
    'success', true,
    'lock', true,
    'rental_ended', true,
    'rental_id', v_rental.id,
    'user_id', v_rental.user_id,
    'total_price', v_total,
    'minutes', v_minutes
  );
END;
$$;

-- ===========================================================================
-- GRANTS
-- ===========================================================================
GRANT EXECUTE ON FUNCTION public.station_slot_poll(uuid, integer, text) TO anon;
GRANT EXECUTE ON FUNCTION public.station_slot_poll(uuid, integer, text) TO authenticated;

GRANT EXECUTE ON FUNCTION public.station_nfc_return(uuid, integer, text, text) TO anon;
GRANT EXECUTE ON FUNCTION public.station_nfc_return(uuid, integer, text, text) TO authenticated;

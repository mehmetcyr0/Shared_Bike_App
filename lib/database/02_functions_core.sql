-- Istasyon, kiralama, bakiye RPC

-- ---------------------------------------------------------------------------
-- Ayarlar
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_app_settings()
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  s public.app_settings;
BEGIN
  SELECT * INTO s
  FROM public.app_settings
  ORDER BY updated_at DESC NULLS LAST, id DESC
  LIMIT 1;
  IF NOT FOUND THEN
    RETURN json_build_object(
      'price_per_minute', 1.50,
      'min_topup', 10,
      'max_topup', 500,
      'min_rental_balance', 5,
      'topup_recipient_name', 'BINELIM YAZILIM LTD',
      'topup_bank_name', 'Demo Bank',
      'topup_iban', 'TR00 0000 0000 0000 0000 0000 00'
    );
  END IF;

  RETURN json_build_object(
    'id', s.id,
    'price_per_minute', s.price_per_minute,
    'min_topup', s.min_topup,
    'max_topup', s.max_topup,
    'min_rental_balance', s.min_rental_balance,
    'topup_recipient_name', s.topup_recipient_name,
    'topup_bank_name', s.topup_bank_name,
    'topup_iban', s.topup_iban,
    'updated_at', s.updated_at
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Bakiye
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_user_balance(p_user_id uuid)
RETURNS numeric
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  bal numeric;
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;
  IF p_user_id IS DISTINCT FROM v_user_id AND NOT public.is_admin(v_user_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  SELECT balance INTO bal FROM public.users WHERE id = COALESCE(p_user_id, v_user_id);
  RETURN COALESCE(bal, 0);
END;
$$;

CREATE OR REPLACE FUNCTION public.execute_topup(p_user_id uuid, p_amount numeric)
RETURNS numeric
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  new_bal numeric;
  settings public.app_settings;
BEGIN
  IF auth.uid() IS NOT NULL
     AND auth.uid() IS DISTINCT FROM p_user_id
     AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Gecersiz tutar';
  END IF;

  SELECT * INTO settings FROM public.app_settings LIMIT 1;
  IF p_amount < COALESCE(settings.min_topup, 10) OR p_amount > COALESCE(settings.max_topup, 500) THEN
    RAISE EXCEPTION 'Tutar limit disinda';
  END IF;

  UPDATE public.users
  SET balance = balance + p_amount
  WHERE id = p_user_id
  RETURNING balance INTO new_bal;

  INSERT INTO public.transactions (user_id, amount, type, description)
  VALUES (p_user_id, p_amount, 'topup', 'Bakiye yukleme');

  RETURN new_bal;
END;
$$;

CREATE OR REPLACE FUNCTION public.execute_deduction(
  p_user_id uuid,
  p_amount numeric,
  p_rental_id uuid DEFAULT NULL
)
RETURNS numeric
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  new_bal numeric;
  cur numeric;
BEGIN
  IF auth.uid() IS NOT NULL
     AND auth.uid() IS DISTINCT FROM p_user_id
     AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Gecersiz tutar';
  END IF;

  SELECT balance INTO cur FROM public.users WHERE id = p_user_id FOR UPDATE;
  IF cur IS NULL THEN
    RAISE EXCEPTION 'Kullanici bulunamadi';
  END IF;
  IF cur < p_amount THEN
    RAISE EXCEPTION 'Yetersiz bakiye';
  END IF;

  UPDATE public.users
  SET balance = balance - p_amount
  WHERE id = p_user_id
  RETURNING balance INTO new_bal;

  INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
  VALUES (p_user_id, p_rental_id, p_amount, 'payment', 'Kiralama ucreti');

  RETURN new_bal;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_transactions(p_user_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS DISTINCT FROM p_user_id AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  RETURN COALESCE(
    (
      SELECT json_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT id, user_id, rental_id, amount, type, description, created_at
        FROM public.transactions
        WHERE user_id = p_user_id
        ORDER BY created_at DESC
        LIMIT 200
      ) t
    ),
    '[]'::json
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Istasyon / bisiklet
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.sync_stations_available_bikes()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.stations s
  SET available_bikes = COALESCE(
    (
      SELECT count(*)::int
      FROM public.bikes b
      WHERE b.station_id = s.id
        AND b.is_active = true
        AND b.is_reserved = false
        AND NOT EXISTS (
          SELECT 1 FROM public.rentals r
          WHERE r.bike_id = b.id AND r.status = 'active'
        )
    ),
    0
  )
  WHERE s.id IS NOT NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_stations_with_bikes()
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  PERFORM public.sync_stations_available_bikes();

  RETURN COALESCE(
    (
      SELECT json_agg(
        json_build_object(
          'id', s.id,
          'name', s.name,
          'address', s.address,
          'latitude', s.latitude,
          'longitude', s.longitude,
          'total_slots', s.total_slots,
          'available_bikes', s.available_bikes,
          'iot_device_id', s.iot_device_id,
          'iot_status', s.iot_status,
          'last_heartbeat', s.last_heartbeat
        )
        ORDER BY s.name
      )
      FROM public.stations s
    ),
    '[]'::json
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.get_bikes_at_station(p_station_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN COALESCE(
    (
      SELECT json_agg(
        json_build_object(
          'id', picked.id,
          'qr_code', picked.qr_code,
          'nfc_uid', picked.nfc_uid,
          'station_id', picked.station_id,
          'slot_number', picked.slot_number,
          'is_active', picked.is_active,
          'is_reserved', picked.is_reserved
        )
        ORDER BY picked.slot_number NULLS LAST, picked.qr_code
      )
      FROM (
        SELECT DISTINCT ON (b.slot_number)
          b.id,
          b.qr_code,
          b.nfc_uid,
          b.station_id,
          b.slot_number,
          b.is_active,
          b.is_reserved
        FROM public.bikes b
        WHERE b.station_id = p_station_id
          AND b.is_active = true
          AND b.is_reserved = false
          AND NOT EXISTS (
            SELECT 1 FROM public.rentals r
            WHERE r.bike_id = b.id AND r.status = 'active'
          )
        ORDER BY b.slot_number NULLS LAST, b.qr_code
      ) picked
    ),
    '[]'::json
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.find_bike_by_qr(p_qr_code text)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  b public.bikes;
BEGIN
  SELECT * INTO b
  FROM public.bikes
  WHERE upper(trim(qr_code)) = upper(trim(p_qr_code))
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  RETURN json_build_object(
    'id', b.id,
    'qr_code', b.qr_code,
    'station_id', b.station_id,
    'slot_number', b.slot_number,
    'is_active', b.is_active,
    'is_reserved', b.is_reserved,
    'is_available', b.is_active AND NOT b.is_reserved AND NOT EXISTS (
      SELECT 1 FROM public.rentals r WHERE r.bike_id = b.id AND r.status = 'active'
    )
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Kiralama yardimci: JSON satir
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._rental_to_json(p_rental_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SET search_path = public
AS $$
DECLARE
  r public.rentals;
BEGIN
  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  RETURN json_build_object(
    'id', r.id,
    'user_id', r.user_id,
    'bike_id', r.bike_id,
    'station_start_id', r.station_start_id,
    'station_end_id', r.station_end_id,
    'start_time', r.start_time,
    'end_time', r.end_time,
    'status', r.status,
    'total_price', r.total_price,
    'distance_meters', r.distance_meters,
    'track_status', r.track_status,
    'route_polyline', r.route_polyline,
    'station_start_name', (SELECT name FROM public.stations WHERE id = r.station_start_id),
    'station_end_name', (SELECT name FROM public.stations WHERE id = r.station_end_id),
    'bike_qr_code', (SELECT qr_code FROM public.bikes WHERE id = r.bike_id)
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.start_rental(
  p_user_id uuid,
  p_bike_id uuid,
  p_station_id uuid
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  settings public.app_settings;
  bal numeric;
  bike_row public.bikes;
  rental_id uuid;
  v_slot_id uuid;
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  IF EXISTS (SELECT 1 FROM public.rentals WHERE user_id = v_user_id AND status = 'active') THEN
    RAISE EXCEPTION 'Zaten aktif bir kiralamaniz var';
  END IF;

  SELECT * INTO bike_row FROM public.bikes WHERE id = p_bike_id FOR UPDATE;
  IF NOT FOUND OR NOT bike_row.is_active THEN
    RAISE EXCEPTION 'Bisiklet musait degil';
  END IF;

  IF bike_row.is_reserved THEN
    RAISE EXCEPTION 'Bisiklet baska kiralamada';
  END IF;

  IF EXISTS (SELECT 1 FROM public.rentals WHERE bike_id = p_bike_id AND status = 'active') THEN
    RAISE EXCEPTION 'Bisiklet baska kiralamada';
  END IF;

  SELECT * INTO settings FROM public.app_settings LIMIT 1;
  SELECT balance INTO bal FROM public.users WHERE id = v_user_id;
  IF COALESCE(bal, 0) < COALESCE(settings.min_rental_balance, 5) THEN
    RAISE EXCEPTION 'Yetersiz bakiye';
  END IF;

  INSERT INTO public.rentals (user_id, bike_id, station_start_id, status, start_time, total_price)
  VALUES (v_user_id, p_bike_id, p_station_id, 'active', now(), 0)
  RETURNING id INTO rental_id;

  -- Slot: istasyon + slot numarasi (bisiklet satiri silinmeden once)
  SELECT id INTO v_slot_id
  FROM public.station_slots
  WHERE station_id = COALESCE(bike_row.station_id, p_station_id)
    AND slot_number = bike_row.slot_number
    AND bike_row.slot_number IS NOT NULL;

  IF v_slot_id IS NULL THEN
    SELECT id INTO v_slot_id
    FROM public.station_slots
    WHERE current_bike_id = p_bike_id;
  END IF;

  UPDATE public.bikes SET is_reserved = true, station_id = NULL, slot_number = NULL
  WHERE id = p_bike_id;

  IF v_slot_id IS NOT NULL THEN
    UPDATE public.station_slots
    SET pending_unlock = true, current_bike_id = NULL, updated_at = now()
    WHERE id = v_slot_id;
  ELSE
    INSERT INTO public.station_unlock_pending (station_id, pending, updated_at)
    VALUES (p_station_id, true, now())
    ON CONFLICT (station_id)
      DO UPDATE SET pending = true, pending_lock = false, updated_at = now();
  END IF;

  PERFORM public.sync_stations_available_bikes();

  RETURN public._rental_to_json(rental_id);
END;
$$;

CREATE OR REPLACE FUNCTION public.end_rental(
  p_rental_id uuid,
  p_station_end_id uuid,
  p_slot_number integer DEFAULT 1
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  settings public.app_settings;
  minutes int;
  price numeric;
BEGIN
  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kiralama bulunamadi';
  END IF;
  IF auth.uid() IS DISTINCT FROM r.user_id THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;
  IF r.status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'Kiralama aktif degil';
  END IF;

  SELECT * INTO settings FROM public.app_settings LIMIT 1;
  minutes := GREATEST(1, EXTRACT(EPOCH FROM (now() - COALESCE(r.start_time, now())))::int / 60);
  price := round(minutes * COALESCE(settings.price_per_minute, 1.50), 2);

  UPDATE public.rentals
  SET
    station_end_id = p_station_end_id,
    end_time = now(),
    status = 'completed',
    total_price = price
  WHERE id = p_rental_id;

  UPDATE public.bikes
  SET
    station_id = p_station_end_id,
    slot_number = p_slot_number,
    is_reserved = false
  WHERE id = r.bike_id;

  PERFORM public.sync_stations_available_bikes();

  RETURN public._rental_to_json(p_rental_id);
END;
$$;

CREATE OR REPLACE FUNCTION public.cancel_rental(p_rental_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
BEGIN
  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN;
  END IF;
  IF auth.uid() IS DISTINCT FROM r.user_id AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  UPDATE public.rentals
  SET status = 'cancelled', end_time = now()
  WHERE id = p_rental_id;

  UPDATE public.bikes SET is_reserved = false WHERE id = r.bike_id;
  PERFORM public.sync_stations_available_bikes();
END;
$$;

CREATE OR REPLACE FUNCTION public.get_active_rental(p_user_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  rid uuid;
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;
  IF p_user_id IS DISTINCT FROM v_user_id AND NOT public.is_admin(v_user_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  SELECT id INTO rid
  FROM public.rentals
  WHERE user_id = v_user_id AND status = 'active'
  ORDER BY start_time DESC
  LIMIT 1;

  IF rid IS NULL THEN
    RETURN NULL;
  END IF;

  RETURN public._rental_to_json(rid);
END;
$$;

CREATE OR REPLACE FUNCTION public.get_rental_history(p_user_id uuid)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS DISTINCT FROM p_user_id THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  RETURN COALESCE(
    (
      SELECT json_agg(public._rental_to_json(r.id) ORDER BY r.start_time DESC)
      FROM public.rentals r
      WHERE r.user_id = p_user_id
        AND r.status IN ('completed', 'cancelled')
      LIMIT 100
    ),
    '[]'::json
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.cancel_user_active_rentals(p_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  cnt int := 0;
  rec record;
BEGIN
  IF auth.uid() IS DISTINCT FROM p_user_id AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  FOR rec IN
    SELECT id FROM public.rentals WHERE user_id = p_user_id AND status = 'active'
  LOOP
    PERFORM public.cancel_rental(rec.id);
    cnt := cnt + 1;
  END LOOP;

  RETURN cnt;
END;
$$;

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

  UPDATE public.bikes SET is_reserved = false WHERE id = r.bike_id;

  PERFORM public.sync_stations_available_bikes();

  RETURN json_build_object('id', r.id, 'status', 'cancelled');
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_app_settings() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_user_balance(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.execute_topup(uuid, numeric) TO authenticated;
GRANT EXECUTE ON FUNCTION public.execute_deduction(uuid, numeric, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_transactions(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_stations_with_bikes() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_bikes_at_station(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.find_bike_by_qr(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sync_stations_available_bikes() TO authenticated;
GRANT EXECUTE ON FUNCTION public.start_rental(uuid, uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.end_rental(uuid, uuid, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_rental(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_active_rental(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_rental_history(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_user_active_rentals(uuid) TO authenticated;

-- Admin panel (p_admin_id ile; service role cagirir)
GRANT EXECUTE ON FUNCTION public.admin_end_rental(uuid, uuid, uuid, integer, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_cancel_rental(uuid, uuid) TO authenticated;

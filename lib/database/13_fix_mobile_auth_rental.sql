-- MOBIL — kiralama Yetkisiz + slot cakismasi + oturum RPC
-- 12_mobile_fix_bundle.sql calistirdiktan SONRA veya tek basina calistirin.

-- =============================================================================
-- 1) Kiralama / bakiye: JWT (auth.uid()) kaynak; client p_user_id ikinci planda
-- =============================================================================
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
    RAISE EXCEPTION 'Oturum gerekli — cikis yapip tekrar giris yapin';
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
    RAISE EXCEPTION 'Yetersiz bakiye. Minimum % TL gerekli', COALESCE(settings.min_rental_balance, 5);
  END IF;

  INSERT INTO public.rentals (user_id, bike_id, station_start_id, status, start_time, total_price)
  VALUES (v_user_id, p_bike_id, p_station_id, 'active', now(), 0)
  RETURNING id INTO rental_id;

  UPDATE public.bikes SET is_reserved = true, station_id = NULL, slot_number = NULL
  WHERE id = p_bike_id;

  SELECT id INTO v_slot_id
  FROM public.station_slots
  WHERE current_bike_id = p_bike_id;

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
          'id', b.id,
          'qr_code', b.qr_code,
          'nfc_uid', b.nfc_uid,
          'station_id', b.station_id,
          'slot_number', b.slot_number,
          'is_active', b.is_active,
          'is_reserved', b.is_reserved
        )
        ORDER BY b.slot_number NULLS LAST, b.qr_code
      )
      FROM public.bikes b
      WHERE b.station_id = p_station_id
        AND b.is_active = true
        AND b.is_reserved = false
        AND NOT EXISTS (
          SELECT 1 FROM public.rentals r
          WHERE r.bike_id = b.id AND r.status = 'active'
        )
    ),
    '[]'::json
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.start_rental(uuid, uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_active_rental(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_user_balance(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_bikes_at_station(uuid) TO anon, authenticated;

-- =============================================================================
-- 2) Slot cakismasi: istasyon basina benzersiz slot numarasi
-- =============================================================================
WITH ranked AS (
  SELECT
    b.id,
    ROW_NUMBER() OVER (
      PARTITION BY b.station_id
      ORDER BY b.slot_number NULLS LAST, b.qr_code
    )::int AS new_slot
  FROM public.bikes b
  WHERE b.is_active = true
    AND b.station_id IS NOT NULL
)
UPDATE public.bikes b
SET slot_number = r.new_slot
FROM ranked r
WHERE b.id = r.id
  AND (b.slot_number IS DISTINCT FROM r.new_slot);

-- Aktif kiralamadaki bisikletler rezerve degilse duzelt
UPDATE public.bikes b
SET is_reserved = true,
    station_id = NULL,
    slot_number = NULL
WHERE EXISTS (
  SELECT 1 FROM public.rentals r
  WHERE r.bike_id = b.id AND r.status = 'active'
)
AND (NOT b.is_reserved OR b.station_id IS NOT NULL);

SELECT public.sync_stations_available_bikes();

-- =============================================================================
-- 3) auth.users <-> public.users eslesmesi (email cakismasi guvenli)
--    Ornek: seed demo@binelim.com (eski uuid) + auth.users (yeni uuid)
-- =============================================================================
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT
      u.id AS auth_id,
      u.email,
      u.raw_user_meta_data,
      p.id AS old_id,
      p.balance,
      p.is_admin,
      p.full_name,
      p.phone
    FROM auth.users u
    INNER JOIN public.users p
      ON lower(trim(p.email)) = lower(trim(u.email))
    WHERE u.id IS DISTINCT FROM p.id
  LOOP
    IF EXISTS (SELECT 1 FROM public.users WHERE id = r.auth_id) THEN
      -- auth id zaten var: verileri birlestir, FK tasi, eski satiri sil
      UPDATE public.users
      SET
        balance = GREATEST(balance, COALESCE(r.balance, 0)),
        is_admin = is_admin OR COALESCE(r.is_admin, false),
        full_name = COALESCE(
          NULLIF(trim(full_name), ''),
          NULLIF(trim(r.raw_user_meta_data ->> 'full_name'), ''),
          r.full_name,
          ''
        ),
        phone = COALESCE(
          NULLIF(trim(phone), ''),
          NULLIF(trim(r.raw_user_meta_data ->> 'phone'), ''),
          r.phone,
          ''
        )
      WHERE id = r.auth_id;

      UPDATE public.rentals SET user_id = r.auth_id WHERE user_id = r.old_id;
      UPDATE public.transactions SET user_id = r.auth_id WHERE user_id = r.old_id;
      UPDATE public.topup_requests SET user_id = r.auth_id WHERE user_id = r.old_id;
      UPDATE public.topup_requests SET reviewed_by = r.auth_id WHERE reviewed_by = r.old_id;

      IF to_regclass('public.rental_track_points') IS NOT NULL THEN
        EXECUTE 'UPDATE public.rental_track_points SET user_id = $1 WHERE user_id = $2'
          USING r.auth_id, r.old_id;
      END IF;

      DELETE FROM public.users WHERE id = r.old_id;
      CONTINUE;
    END IF;

    -- Eski satirin emailini gecici degistir (unique constraint bosalsin)
    UPDATE public.users
    SET email = 'legacy+' || replace(r.old_id::text, '-', '') || '@merged.local'
    WHERE id = r.old_id;

    INSERT INTO public.users (id, email, full_name, phone, password_hash, balance, is_admin)
    VALUES (
      r.auth_id,
      r.email,
      COALESCE(NULLIF(trim(r.raw_user_meta_data ->> 'full_name'), ''), r.full_name, ''),
      COALESCE(NULLIF(trim(r.raw_user_meta_data ->> 'phone'), ''), r.phone, ''),
      '',
      COALESCE(r.balance, 0),
      COALESCE(r.is_admin, false)
    );

    UPDATE public.rentals SET user_id = r.auth_id WHERE user_id = r.old_id;
    UPDATE public.transactions SET user_id = r.auth_id WHERE user_id = r.old_id;
    UPDATE public.topup_requests SET user_id = r.auth_id WHERE user_id = r.old_id;
    UPDATE public.topup_requests SET reviewed_by = r.auth_id WHERE reviewed_by = r.old_id;

    IF to_regclass('public.rental_track_points') IS NOT NULL THEN
      EXECUTE 'UPDATE public.rental_track_points SET user_id = $1 WHERE user_id = $2'
        USING r.auth_id, r.old_id;
    END IF;

    DELETE FROM public.users WHERE id = r.old_id;
  END LOOP;
END $$;

-- Hâlâ eksik profil (id yok, email de baska satirda yok)
INSERT INTO public.users (id, email, full_name, phone, password_hash)
SELECT
  u.id,
  u.email,
  COALESCE(u.raw_user_meta_data ->> 'full_name', ''),
  COALESCE(u.raw_user_meta_data ->> 'phone', ''),
  ''
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.users p WHERE p.id = u.id)
  AND NOT EXISTS (
    SELECT 1 FROM public.users p
    WHERE lower(trim(p.email)) = lower(trim(u.email))
  )
ON CONFLICT (id) DO NOTHING;

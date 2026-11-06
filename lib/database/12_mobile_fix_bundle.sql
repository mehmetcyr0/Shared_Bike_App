-- MOBIL UYGULAMA — Supabase SQL Editor'da TEK SEFERDE calistirin
-- Duzeltir:
--   is_admin() is not unique (42725) — cift overload silindi
--   UPDATE requires a WHERE clause (21000) — sync_stations duzeltildi
--   permission denied for table stations (42501) — GRANT + RLS

-- =============================================================================
-- 1) is_admin: argumansiz cift overload sil; uuid surumu REPLACE (DROP degil)
-- =============================================================================
DROP FUNCTION IF EXISTS public.is_admin();

CREATE OR REPLACE FUNCTION public.is_admin(p_user_id uuid DEFAULT NULL)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT u.is_admin FROM public.users u
     WHERE u.id = COALESCE(p_user_id, auth.uid())),
    false
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_admin(uuid) TO authenticated;

-- =============================================================================
-- 2) RLS: is_admin() yerine is_admin(auth.uid()) — belirsizlik yok
-- =============================================================================
DROP POLICY IF EXISTS topup_requests_select_own ON public.topup_requests;
CREATE POLICY topup_requests_select_own ON public.topup_requests
  FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS topup_requests_update_own_pending ON public.topup_requests;
CREATE POLICY topup_requests_update_own_pending ON public.topup_requests
  FOR UPDATE
  USING (user_id = auth.uid() OR public.is_admin(auth.uid()))
  WITH CHECK (user_id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS transactions_select_own ON public.transactions;
CREATE POLICY transactions_select_own ON public.transactions
  FOR SELECT USING (user_id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS users_select_own ON public.users;
CREATE POLICY users_select_own ON public.users
  FOR SELECT USING (id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS users_update_own ON public.users;
CREATE POLICY users_update_own ON public.users
  FOR UPDATE USING (id = auth.uid() OR public.is_admin(auth.uid()));

-- =============================================================================
-- 3) stations / bikes: okuma izni
-- =============================================================================
GRANT SELECT ON TABLE public.stations TO authenticated;
GRANT SELECT ON TABLE public.bikes TO authenticated;

ALTER TABLE public.stations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS stations_select_authenticated ON public.stations;
DROP POLICY IF EXISTS "Anyone can view stations" ON public.stations;
CREATE POLICY stations_select_authenticated ON public.stations
  FOR SELECT TO authenticated USING (true);

ALTER TABLE public.bikes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS bikes_select_authenticated ON public.bikes;
DROP POLICY IF EXISTS "Anyone can view bikes" ON public.bikes;
CREATE POLICY bikes_select_authenticated ON public.bikes
  FOR SELECT TO authenticated USING (true);

-- =============================================================================
-- 4) sync_stations: Supabase safe-update icin WHERE zorunlu
-- =============================================================================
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

CREATE OR REPLACE FUNCTION public.get_user_balance(p_user_id uuid)
RETURNS numeric
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  bal numeric;
BEGIN
  IF auth.uid() IS DISTINCT FROM p_user_id
     AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;
  SELECT balance INTO bal FROM public.users WHERE id = p_user_id;
  RETURN COALESCE(bal, 0);
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_stations_with_bikes() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_bikes_at_station(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.find_bike_by_qr(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sync_stations_available_bikes() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_user_balance(uuid) TO authenticated;

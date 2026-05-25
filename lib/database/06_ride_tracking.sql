-- Binelim: Kiralama sirasinda telefon GPS ile surus takibi (Strava mantigi)
-- Tek kaynak: lib/database/06_ride_tracking.sql
-- Supabase SQL Editor'da 01-05 sonrasi calistirin.

-- ---------------------------------------------------------------------------
-- 1) rentals ozet kolonlari
-- ---------------------------------------------------------------------------
ALTER TABLE public.rentals
  ADD COLUMN IF NOT EXISTS distance_meters numeric(10, 2),
  ADD COLUMN IF NOT EXISTS avg_speed_kmh numeric(6, 2),
  ADD COLUMN IF NOT EXISTS max_speed_kmh numeric(6, 2),
  ADD COLUMN IF NOT EXISTS track_status text NOT NULL DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS route_polyline text,
  ADD COLUMN IF NOT EXISTS start_lat double precision,
  ADD COLUMN IF NOT EXISTS start_lng double precision,
  ADD COLUMN IF NOT EXISTS end_lat double precision,
  ADD COLUMN IF NOT EXISTS end_lng double precision;

ALTER TABLE public.rentals
  DROP CONSTRAINT IF EXISTS rentals_track_status_check;

ALTER TABLE public.rentals
  ADD CONSTRAINT rentals_track_status_check
  CHECK (track_status IN ('none', 'recording', 'completed', 'failed'));

-- ---------------------------------------------------------------------------
-- 2) GPS nokta tablosu
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.rental_track_points (
  id bigserial PRIMARY KEY,
  rental_id uuid NOT NULL REFERENCES public.rentals (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  latitude double precision NOT NULL,
  longitude double precision NOT NULL,
  accuracy_m real,
  altitude_m real,
  speed_mps real,
  heading real,
  seq integer NOT NULL,
  UNIQUE (rental_id, seq)
);

CREATE INDEX IF NOT EXISTS idx_rental_track_points_rental
  ON public.rental_track_points (rental_id, seq);

-- ---------------------------------------------------------------------------
-- 3) Yardimci: haversine (metre)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.haversine_meters (
  lat1 double precision,
  lon1 double precision,
  lat2 double precision,
  lon2 double precision
) RETURNS double precision
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT 6371000.0 * 2 * asin(
    sqrt(
      power(sin(radians(lat2 - lat1) / 2), 2)
      + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lon2 - lon1) / 2), 2)
    )
  );
$$;

-- Kiralama sahibi mi + aktif mi
CREATE OR REPLACE FUNCTION public._rental_track_guard (p_rental_id uuid)
RETURNS public.rentals
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  uid uuid;
BEGIN
  uid := auth.uid();
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  SELECT * INTO r FROM public.rentals WHERE id = p_rental_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kiralama bulunamadi';
  END IF;
  IF r.user_id IS DISTINCT FROM uid THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;
  RETURN r;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4) RPC: takibi baslat
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.start_rental_track (
  p_rental_id uuid,
  p_lat double precision DEFAULT NULL,
  p_lng double precision DEFAULT NULL
) RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  uid uuid;
BEGIN
  r := public._rental_track_guard(p_rental_id);
  uid := auth.uid();

  IF r.status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'Kiralama aktif degil';
  END IF;

  UPDATE public.rentals
  SET
    track_status = 'recording',
    start_lat = COALESCE(p_lat, start_lat),
    start_lng = COALESCE(p_lng, start_lng)
  WHERE id = p_rental_id;

  IF p_lat IS NOT NULL AND p_lng IS NOT NULL THEN
    INSERT INTO public.rental_track_points (
      rental_id, user_id, latitude, longitude, seq, recorded_at
    ) VALUES (
      p_rental_id, uid, p_lat, p_lng, 0, now()
    )
    ON CONFLICT (rental_id, seq) DO NOTHING;
  END IF;

  RETURN json_build_object('ok', true, 'rental_id', p_rental_id);
END;
$$;

-- ---------------------------------------------------------------------------
-- 5) RPC: batch nokta ekle
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.append_rental_track_points (
  p_rental_id uuid,
  p_points jsonb
) RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  uid uuid;
  pt jsonb;
  n int := 0;
BEGIN
  r := public._rental_track_guard(p_rental_id);
  uid := auth.uid();

  IF r.status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'Kiralama aktif degil';
  END IF;

  IF p_points IS NULL OR jsonb_typeof(p_points) <> 'array' THEN
    RAISE EXCEPTION 'p_points dizisi gerekli';
  END IF;

  FOR pt IN SELECT * FROM jsonb_array_elements(p_points)
  LOOP
    INSERT INTO public.rental_track_points (
      rental_id,
      user_id,
      latitude,
      longitude,
      accuracy_m,
      altitude_m,
      speed_mps,
      heading,
      seq,
      recorded_at
    ) VALUES (
      p_rental_id,
      uid,
      (pt ->> 'lat')::double precision,
      (pt ->> 'lng')::double precision,
      NULLIF(pt ->> 'accuracy_m', '')::real,
      NULLIF(pt ->> 'altitude_m', '')::real,
      NULLIF(pt ->> 'speed_mps', '')::real,
      NULLIF(pt ->> 'heading', '')::real,
      (pt ->> 'seq')::integer,
      COALESCE((pt ->> 'recorded_at')::timestamptz, now())
    )
    ON CONFLICT (rental_id, seq) DO NOTHING;

    n := n + 1;
  END LOOP;

  RETURN json_build_object('ok', true, 'batch_size', n);
END;
$$;

-- Sunucu tarafinda mesafe (filtreli)
CREATE OR REPLACE FUNCTION public._compute_track_distance_m (p_rental_id uuid)
RETURNS double precision
LANGUAGE plpgsql
STABLE
SET search_path = public
AS $$
DECLARE
  rec record;
  prev_lat double precision;
  prev_lng double precision;
  total double precision := 0;
  seg double precision;
  spd_kmh double precision;
  has_prev boolean := false;
BEGIN
  FOR rec IN
    SELECT latitude, longitude, accuracy_m, speed_mps
    FROM public.rental_track_points
    WHERE rental_id = p_rental_id
    ORDER BY seq ASC
  LOOP
    IF rec.accuracy_m IS NOT NULL AND rec.accuracy_m > 50 THEN
      CONTINUE;
    END IF;

    IF rec.speed_mps IS NOT NULL THEN
      spd_kmh := rec.speed_mps * 3.6;
      IF spd_kmh > 60 THEN
        CONTINUE;
      END IF;
    END IF;

    IF has_prev THEN
      seg := public.haversine_meters(prev_lat, prev_lng, rec.latitude, rec.longitude);
      IF seg >= 5 THEN
        total := total + seg;
        prev_lat := rec.latitude;
        prev_lng := rec.longitude;
      END IF;
    ELSE
      prev_lat := rec.latitude;
      prev_lng := rec.longitude;
      has_prev := true;
    END IF;
  END LOOP;

  RETURN round(total::numeric, 2);
END;
$$;

-- ---------------------------------------------------------------------------
-- 6) RPC: takibi sonlandir
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.finalize_rental_track (
  p_rental_id uuid,
  p_client_distance_m double precision DEFAULT NULL,
  p_route_polyline text DEFAULT NULL,
  p_end_lat double precision DEFAULT NULL,
  p_end_lng double precision DEFAULT NULL
) RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
  dist double precision;
  max_spd double precision;
  avg_spd double precision;
  dur_sec double precision;
BEGIN
  r := public._rental_track_guard(p_rental_id);

  dist := public._compute_track_distance_m(p_rental_id);

  IF p_client_distance_m IS NOT NULL AND p_client_distance_m > 0 THEN
    IF dist = 0 OR abs(p_client_distance_m - dist) / greatest(dist, 1) <= 0.15 THEN
      dist := round(p_client_distance_m::numeric, 2);
    END IF;
  END IF;

  SELECT max(speed_mps) * 3.6 INTO max_spd
  FROM public.rental_track_points
  WHERE rental_id = p_rental_id AND speed_mps IS NOT NULL;

  SELECT
    extract(epoch FROM (max(recorded_at) - min(recorded_at)))
  INTO dur_sec
  FROM public.rental_track_points
  WHERE rental_id = p_rental_id;

  IF dur_sec IS NOT NULL AND dur_sec > 0 AND dist > 0 THEN
    avg_spd := (dist / 1000.0) / (dur_sec / 3600.0);
  END IF;

  UPDATE public.rentals
  SET
    distance_meters = dist,
    max_speed_kmh = round(max_spd::numeric, 2),
    avg_speed_kmh = round(avg_spd::numeric, 2),
    route_polyline = COALESCE(p_route_polyline, route_polyline),
    end_lat = COALESCE(p_end_lat, end_lat),
    end_lng = COALESCE(p_end_lng, end_lng),
    track_status = CASE
      WHEN dist > 0 OR p_route_polyline IS NOT NULL THEN 'completed'
      ELSE 'failed'
    END
  WHERE id = p_rental_id;

  RETURN json_build_object(
    'ok', true,
    'rental_id', p_rental_id,
    'distance_meters', dist,
    'track_status', (SELECT track_status FROM public.rentals WHERE id = p_rental_id)
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 7) RPC: rota ozeti getir
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_rental_track (p_rental_id uuid)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  r public.rentals;
BEGIN
  r := public._rental_track_guard(p_rental_id);

  RETURN json_build_object(
    'rental_id', r.id,
    'track_status', r.track_status,
    'distance_meters', r.distance_meters,
    'avg_speed_kmh', r.avg_speed_kmh,
    'max_speed_kmh', r.max_speed_kmh,
    'route_polyline', r.route_polyline,
    'start_lat', r.start_lat,
    'start_lng', r.start_lng,
    'end_lat', r.end_lat,
    'end_lng', r.end_lng,
    'points', COALESCE(
      (
        SELECT json_agg(
          json_build_object(
            'lat', latitude,
            'lng', longitude,
            'seq', seq,
            'recorded_at', recorded_at
          )
          ORDER BY seq
        )
        FROM public.rental_track_points
        WHERE rental_id = p_rental_id
      ),
      '[]'::json
    )
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 8) RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.rental_track_points ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rental_track_points_select_own ON public.rental_track_points;
CREATE POLICY rental_track_points_select_own ON public.rental_track_points
  FOR SELECT
  USING (user_id = auth.uid());

DROP POLICY IF EXISTS rental_track_points_insert_own ON public.rental_track_points;
CREATE POLICY rental_track_points_insert_own ON public.rental_track_points
  FOR INSERT
  WITH CHECK (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.rentals r
      WHERE r.id = rental_id
        AND r.user_id = auth.uid()
        AND r.status = 'active'
    )
  );

-- rentals: kullanici kendi satirinda track ozetini okuyabilsin (RPC disinda)
DROP POLICY IF EXISTS rentals_select_own_track ON public.rentals;
CREATE POLICY rentals_select_own_track ON public.rentals
  FOR SELECT
  USING (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 9) Yetkiler
-- ---------------------------------------------------------------------------
GRANT SELECT, INSERT ON public.rental_track_points TO authenticated;
GRANT USAGE, SELECT ON SEQUENCE public.rental_track_points_id_seq TO authenticated;

GRANT EXECUTE ON FUNCTION public.start_rental_track TO authenticated;
GRANT EXECUTE ON FUNCTION public.append_rental_track_points TO authenticated;
GRANT EXECUTE ON FUNCTION public.finalize_rental_track TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_rental_track TO authenticated;

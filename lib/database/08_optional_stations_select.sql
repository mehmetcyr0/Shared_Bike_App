-- Opsiyonel: mobil istemcinin stations tablosuna dogrudan SELECT yapabilmesi
-- Kaynak: docs/supabase_rls_stations.md

DROP POLICY IF EXISTS stations_select_authenticated ON public.stations;
CREATE POLICY stations_select_authenticated ON public.stations
  FOR SELECT
  TO authenticated
  USING (true);

-- Anonim anahtar ile de gerekirse:
-- DROP POLICY IF EXISTS stations_select_anon ON public.stations;
-- CREATE POLICY stations_select_anon ON public.stations
--   FOR SELECT TO anon USING (true);

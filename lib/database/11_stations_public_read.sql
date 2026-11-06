-- Hizli duzeltme: normal kullanicilar istasyon/bisiklet listesini goremiyorsa
-- Supabase SQL Editor'da tek seferde calistirin.

ALTER TABLE public.stations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS stations_select_authenticated ON public.stations;
CREATE POLICY stations_select_authenticated ON public.stations
  FOR SELECT
  TO authenticated
  USING (true);

ALTER TABLE public.bikes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS bikes_select_authenticated ON public.bikes;
CREATE POLICY bikes_select_authenticated ON public.bikes
  FOR SELECT
  TO authenticated
  USING (true);

-- RPC'ler (mobil harita/liste)
GRANT EXECUTE ON FUNCTION public.get_stations_with_bikes() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_bikes_at_station(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.find_bike_by_qr(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sync_stations_available_bikes() TO authenticated;

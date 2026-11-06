-- Opsiyonel: mobil istemcinin stations tablosuna dogrudan SELECT yapabilmesi
-- Not: Bu politika artik 04_rls_policies.sql icinde de tanimli.
-- Eski kurulumlar icin 11_stations_public_read.sql kullanin.

DROP POLICY IF EXISTS stations_select_authenticated ON public.stations;
CREATE POLICY stations_select_authenticated ON public.stations
  FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS bikes_select_authenticated ON public.bikes;
CREATE POLICY bikes_select_authenticated ON public.bikes
  FOR SELECT
  TO authenticated
  USING (true);

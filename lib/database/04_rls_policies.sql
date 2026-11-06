-- GRANT ve RLS (Binelim: cogu islem RPC ile; tablolar icin temel erisim)

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

-- Tablo yetkileri (RLS acik tablolarda politika da gerekir)
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;

-- ---------------------------------------------------------------------------
-- app_settings: IBAN / fiyat bilgisi (mobil okuyabilsin)
-- ---------------------------------------------------------------------------
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS app_settings_select_public ON public.app_settings;
CREATE POLICY app_settings_select_public ON public.app_settings
  FOR SELECT
  TO anon, authenticated
  USING (true);

GRANT SELECT ON TABLE public.app_settings TO anon, authenticated;

-- ---------------------------------------------------------------------------
-- topup_requests: RLS acik
-- ---------------------------------------------------------------------------
REVOKE ALL ON TABLE public.topup_requests FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.topup_requests TO anon, authenticated;
GRANT ALL ON TABLE public.topup_requests TO service_role;

ALTER TABLE public.topup_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS topup_requests_select_own ON public.topup_requests;
CREATE POLICY topup_requests_select_own ON public.topup_requests
  FOR SELECT
  USING (user_id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS topup_requests_insert_own ON public.topup_requests;
CREATE POLICY topup_requests_insert_own ON public.topup_requests
  FOR INSERT
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS topup_requests_update_own_pending ON public.topup_requests;
CREATE POLICY topup_requests_update_own_pending ON public.topup_requests
  FOR UPDATE
  USING (user_id = auth.uid() OR public.is_admin(auth.uid()))
  WITH CHECK (user_id = auth.uid() OR public.is_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- rental_track_points (06 ile uyumlu)
-- ---------------------------------------------------------------------------
ALTER TABLE public.rental_track_points ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rental_track_points_select_own ON public.rental_track_points;
CREATE POLICY rental_track_points_select_own ON public.rental_track_points
  FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS rental_track_points_insert_own ON public.rental_track_points;
CREATE POLICY rental_track_points_insert_own ON public.rental_track_points
  FOR INSERT
  WITH CHECK (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.rentals r
      WHERE r.id = rental_id AND r.user_id = auth.uid() AND r.status = 'active'
    )
  );

-- Kiralama ozeti (track alanlari)
DROP POLICY IF EXISTS rentals_select_own_track ON public.rentals;
CREATE POLICY rentals_select_own_track ON public.rentals
  FOR SELECT USING (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- transactions: kullanici kendi islemlerini okuyabilsin
-- ---------------------------------------------------------------------------
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS transactions_select_own ON public.transactions;
CREATE POLICY transactions_select_own ON public.transactions
  FOR SELECT USING (user_id = auth.uid() OR public.is_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- users: profil okuma (kendi satiri)
-- ---------------------------------------------------------------------------
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS users_select_own ON public.users;
CREATE POLICY users_select_own ON public.users
  FOR SELECT USING (id = auth.uid() OR public.is_admin(auth.uid()));

DROP POLICY IF EXISTS users_update_own ON public.users;
CREATE POLICY users_update_own ON public.users
  FOR UPDATE USING (id = auth.uid() OR public.is_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- stations / bikes: normal kullanicilar harita ve listede gorebilsin
-- ---------------------------------------------------------------------------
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

-- app_settings: tek kaynak satiri + mobil/admin ayni veriyi okusun
-- Admin panelde IBAN guncelledikten sonra mobilde eski (Demo) gorunuyorsa calistirin.

-- 1) Birden fazla satir varsa en guncel olani tut (admin PATCH updated_at yazar)
DELETE FROM public.app_settings
WHERE id NOT IN (
  SELECT id
  FROM public.app_settings
  ORDER BY updated_at DESC NULLS LAST, id DESC
  LIMIT 1
);

-- 2) get_app_settings: her zaman en guncel satir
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

GRANT EXECUTE ON FUNCTION public.get_app_settings() TO anon, authenticated;

-- 3) Mobil dogrudan tablo okuyabilsin (RPC hata verirse yedek)
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS app_settings_select_public ON public.app_settings;
CREATE POLICY app_settings_select_public ON public.app_settings
  FOR SELECT
  TO anon, authenticated
  USING (true);

GRANT SELECT ON TABLE public.app_settings TO anon, authenticated;

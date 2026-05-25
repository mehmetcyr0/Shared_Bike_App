-- =====================================================
-- BINELIM - RPC Functions
-- =====================================================

-- Kullanici kayit fonksiyonu (password hashing ile)
CREATE OR REPLACE FUNCTION public.register_user(
    p_email TEXT,
    p_password TEXT,
    p_full_name TEXT,
    p_phone TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_user_id UUID;
    v_user JSON;
BEGIN
    -- Email kontrolu
    IF EXISTS (SELECT 1 FROM public.users WHERE email = LOWER(p_email)) THEN
        RAISE EXCEPTION 'Bu e-posta adresi zaten kayitli';
    END IF;

    -- Kullanici olustur
    INSERT INTO public.users (email, password_hash, full_name, phone)
    VALUES (LOWER(p_email), crypt(p_password, gen_salt('bf')), p_full_name, p_phone)
    RETURNING id INTO v_user_id;

    -- Bakiye hesabı kullanıcının içinde (varsayılan 0)
    -- INSERT INTO public.user_balances ... (silindi)

    -- Kullanici bilgilerini dondur
    SELECT json_build_object(
        'id', u.id,
        'email', u.email,
        'full_name', u.full_name,
        'phone', u.phone,
        'is_admin', u.is_admin,
        'created_at', u.created_at
    ) INTO v_user
    FROM public.users u
    WHERE u.id = v_user_id;

    RETURN v_user;
END;
$$;

-- Kullanici giris fonksiyonu
CREATE OR REPLACE FUNCTION public.login_user(
    p_email TEXT,
    p_password TEXT
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_user JSON;
BEGIN
    SELECT json_build_object(
        'id', u.id,
        'email', u.email,
        'full_name', u.full_name,
        'phone', u.phone,
        'is_admin', u.is_admin,
        'created_at', u.created_at
    ) INTO v_user
    FROM public.users u
    WHERE u.email = LOWER(p_email)
    AND u.password_hash = crypt(p_password, u.password_hash);

    IF v_user IS NULL THEN
        RAISE EXCEPTION 'E-posta veya sifre hatali';
    END IF;

    RETURN v_user;
END;
$$;

-- Istasyon listesi (bisiklet sayilari ile)
CREATE OR REPLACE FUNCTION public.get_stations_with_bikes()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_agg(
        json_build_object(
            'id', s.id,
            'name', s.name,
            'address', s.address,
            'latitude', s.latitude,
            'longitude', s.longitude,
            'total_slots', s.total_slots,
            'iot_device_id', s.iot_device_id,
            'iot_status', s.iot_status,
            'last_heartbeat', s.last_heartbeat,
            'created_at', s.created_at,
            'available_bikes', COALESCE(bike_counts.count, 0)
        )
        ORDER BY s.name
    ) INTO v_result
    FROM public.stations s
    LEFT JOIN (
        SELECT station_id, COUNT(*) as count
        FROM public.bikes
        WHERE is_active = true AND is_reserved = false AND station_id IS NOT NULL
        GROUP BY station_id
    ) bike_counts ON s.id = bike_counts.station_id;

    RETURN COALESCE(v_result, '[]'::json);
END;
$$;

-- Istasyondaki bisikletler
CREATE OR REPLACE FUNCTION public.get_bikes_at_station(p_station_id UUID)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_agg(
        json_build_object(
            'id', b.id,
            'qr_code', b.qr_code,
            'station_id', b.station_id,
            'slot_number', b.slot_number,
            'is_active', b.is_active,
            'is_reserved', b.is_reserved,
            'created_at', b.created_at
        )
        ORDER BY b.slot_number
    ) INTO v_result
    FROM public.bikes b
    WHERE b.station_id = p_station_id
    AND b.is_active = true
    AND b.is_reserved = false;

    RETURN COALESCE(v_result, '[]'::json);
END;
$$;

-- QR kodundan bisiklet bul
CREATE OR REPLACE FUNCTION public.find_bike_by_qr(p_qr_code TEXT)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'id', b.id,
        'qr_code', b.qr_code,
        'station_id', b.station_id,
        'slot_number', b.slot_number,
        'is_active', b.is_active,
        'is_reserved', b.is_reserved,
        'created_at', b.created_at
    ) INTO v_result
    FROM public.bikes b
    WHERE UPPER(b.qr_code) = UPPER(p_qr_code);

    RETURN v_result;
END;
$$;

-- Kiralama baslat
CREATE OR REPLACE FUNCTION public.start_rental(
    p_user_id UUID,
    p_bike_id UUID,
    p_station_id UUID
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_rental_id UUID;
    v_rental JSON;
    v_bike RECORD;
    v_balance NUMERIC;
BEGIN
    -- Bisiklet kontrolu
    SELECT * INTO v_bike FROM public.bikes WHERE id = p_bike_id;
    
    IF v_bike IS NULL THEN
        RAISE EXCEPTION 'Bisiklet bulunamadi';
    END IF;
    
    IF NOT v_bike.is_active THEN
        RAISE EXCEPTION 'Bu bisiklet aktif degil';
    END IF;
    
    IF v_bike.is_reserved THEN
        RAISE EXCEPTION 'Bu bisiklet zaten kullaniliyor';
    END IF;

    -- Bakiye kontrolu (app_settings.min_rental_balance)
    SELECT balance INTO v_balance FROM public.users WHERE id = p_user_id;
    IF COALESCE(v_balance, 0) < (SELECT COALESCE(min_rental_balance, 5) FROM public.app_settings LIMIT 1) THEN
        RAISE EXCEPTION 'Yetersiz bakiye. Minimum kiralama bakiyesi gerekli.';
    END IF;

    -- Aktif kiralama kontrolu
    IF EXISTS (SELECT 1 FROM public.rentals WHERE user_id = p_user_id AND status = 'active') THEN
        RAISE EXCEPTION 'Zaten aktif bir kiralamaniz var';
    END IF;

    -- Kiralama olustur
    INSERT INTO public.rentals (user_id, bike_id, station_start_id, status)
    VALUES (p_user_id, p_bike_id, p_station_id, 'active')
    RETURNING id INTO v_rental_id;

    -- Bisikleti rezerve et ve istasyondan cikar
    UPDATE public.bikes
    SET is_reserved = true, station_id = NULL, slot_number = NULL
    WHERE id = p_bike_id;

    -- Kiralama bilgilerini dondur
    SELECT json_build_object(
        'id', r.id,
        'user_id', r.user_id,
        'bike_id', r.bike_id,
        'station_start_id', r.station_start_id,
        'station_end_id', r.station_end_id,
        'start_time', r.start_time,
        'end_time', r.end_time,
        'status', r.status,
        'total_price', r.total_price,
        'station_start_name', ss.name,
        'bike_qr_code', b.qr_code
    ) INTO v_rental
    FROM public.rentals r
    JOIN public.stations ss ON r.station_start_id = ss.id
    JOIN public.bikes b ON r.bike_id = b.id
    WHERE r.id = v_rental_id;

    RETURN v_rental;
END;
$$;

-- Kiralama bitir
CREATE OR REPLACE FUNCTION public.end_rental(
    p_rental_id UUID,
    p_station_end_id UUID,
    p_slot_number INTEGER DEFAULT 1
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_rental RECORD;
    v_duration_minutes INTEGER;
    v_price NUMERIC;
    v_result JSON;
BEGIN
    -- Kiralama kontrolu
    SELECT * INTO v_rental FROM public.rentals WHERE id = p_rental_id AND status = 'active';
    
    IF v_rental IS NULL THEN
        RAISE EXCEPTION 'Aktif kiralama bulunamadi';
    END IF;

    -- Sure hesapla (dakika)
    v_duration_minutes := GREATEST(1, EXTRACT(EPOCH FROM (NOW() - v_rental.start_time)) / 60);
    
    -- Ucret hesapla (app_settings.price_per_minute)
    v_price := v_duration_minutes * (SELECT COALESCE(price_per_minute, 1.50) FROM public.app_settings LIMIT 1);
    v_price := GREATEST(v_price, (SELECT COALESCE(price_per_minute, 1.50) FROM public.app_settings LIMIT 1));

    -- Kiralamayı guncelle
    UPDATE public.rentals
    SET 
        station_end_id = p_station_end_id,
        end_time = NOW(),
        status = 'completed',
        total_price = v_price
    WHERE id = p_rental_id;

    -- Bisikleti istasyona birak
    UPDATE public.bikes
    SET 
        is_reserved = false,
        station_id = p_station_end_id,
        slot_number = p_slot_number
    WHERE id = v_rental.bike_id;

    -- Sonucu dondur
    SELECT json_build_object(
        'id', r.id,
        'user_id', r.user_id,
        'bike_id', r.bike_id,
        'station_start_id', r.station_start_id,
        'station_end_id', r.station_end_id,
        'start_time', r.start_time,
        'end_time', r.end_time,
        'status', r.status,
        'total_price', r.total_price,
        'station_start_name', ss.name,
        'station_end_name', se.name,
        'bike_qr_code', b.qr_code
    ) INTO v_result
    FROM public.rentals r
    JOIN public.stations ss ON r.station_start_id = ss.id
    LEFT JOIN public.stations se ON r.station_end_id = se.id
    JOIN public.bikes b ON r.bike_id = b.id
    WHERE r.id = p_rental_id;

    RETURN v_result;
END;
$$;

-- Aktif kiralama getir (LEFT JOIN: istasyon/bisiklet silinmis olsa da kayit doner)
CREATE OR REPLACE FUNCTION public.get_active_rental(p_user_id UUID)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'id', r.id,
        'user_id', r.user_id,
        'bike_id', r.bike_id,
        'station_start_id', r.station_start_id,
        'station_end_id', r.station_end_id,
        'start_time', r.start_time,
        'end_time', r.end_time,
        'status', r.status,
        'total_price', r.total_price,
        'station_start_name', COALESCE(ss.name, 'Bilinmeyen Istasyon'),
        'bike_qr_code', COALESCE(b.qr_code, 'Bilinmeyen')
    ) INTO v_result
    FROM public.rentals r
    LEFT JOIN public.stations ss ON r.station_start_id = ss.id
    LEFT JOIN public.bikes b ON r.bike_id = b.id
    WHERE r.user_id = p_user_id AND r.status = 'active'
    LIMIT 1;

    RETURN v_result;
END;
$$;

-- Kiralama gecmisi
CREATE OR REPLACE FUNCTION public.get_rental_history(p_user_id UUID)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_agg(
        json_build_object(
            'id', r.id,
            'user_id', r.user_id,
            'bike_id', r.bike_id,
            'station_start_id', r.station_start_id,
            'station_end_id', r.station_end_id,
            'start_time', r.start_time,
            'end_time', r.end_time,
            'status', r.status,
            'total_price', r.total_price,
            'station_start_name', ss.name,
            'station_end_name', se.name,
            'bike_qr_code', b.qr_code
        )
        ORDER BY r.start_time DESC
    ) INTO v_result
    FROM public.rentals r
    JOIN public.stations ss ON r.station_start_id = ss.id
    LEFT JOIN public.stations se ON r.station_end_id = se.id
    JOIN public.bikes b ON r.bike_id = b.id
    WHERE r.user_id = p_user_id;

    RETURN COALESCE(v_result, '[]'::json);
END;
$$;

-- Aktif kiralamayi iptal et
CREATE OR REPLACE FUNCTION public.cancel_rental(p_rental_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_bike_id UUID;
BEGIN
    SELECT bike_id INTO v_bike_id FROM public.rentals WHERE id = p_rental_id AND status = 'active';
    IF v_bike_id IS NULL THEN
        RAISE EXCEPTION 'Aktif kiralama bulunamadi';
    END IF;

    UPDATE public.bikes SET is_reserved = false WHERE id = v_bike_id;
    UPDATE public.rentals SET status = 'cancelled', end_time = NOW() WHERE id = p_rental_id;
END;
$$;

-- JWT'den e-posta claim'ini oku (Supabase Auth)
CREATE OR REPLACE FUNCTION public.get_jwt_email()
RETURNS TEXT
LANGUAGE sql
STABLE
AS $$
  SELECT NULLIF(
    LOWER(
      COALESCE(
        (current_setting('request.jwt.claims', true)::json ->> 'email'),
        (auth.jwt() ->> 'email')
      )
    ),
    ''
  );
$$;

-- Auth kullanıcısını public.users ile e-posta üzerinden eşleştir (seed UUID farklı olabilir)
CREATE OR REPLACE FUNCTION public.get_user_profile_for_auth()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_email TEXT;
  v_user JSON;
BEGIN
  v_email := public.get_jwt_email();
  IF v_email IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT json_build_object(
    'id', u.id,
    'email', u.email,
    'full_name', u.full_name,
    'phone', u.phone,
    'is_admin', u.is_admin,
    'created_at', u.created_at
  )
  INTO v_user
  FROM public.users u
  WHERE LOWER(u.email) = v_email
  LIMIT 1;

  RETURN v_user;
END;
$$;

-- IBAN ile bakiye yükleme talebi oluştur (RLS yerine RPC kullan)
-- Not: Bu fonksiyon, çağıranın JWT'sindeki email claim'ini kullanır (public.users.id seed'den farklı olabilir).
CREATE OR REPLACE FUNCTION public.create_topup_request(
  p_amount NUMERIC,
  p_reference_code TEXT,
  p_bank_name TEXT DEFAULT NULL,
  p_note TEXT DEFAULT NULL
)
RETURNS public.topup_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_email TEXT;
  v_user_id UUID;
  v_row public.topup_requests;
BEGIN
  v_email := public.get_jwt_email();
  IF v_email IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  SELECT u.id INTO v_user_id
  FROM public.users u
  WHERE LOWER(u.email) = v_email
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Profil bulunamadı';
  END IF;

  INSERT INTO public.topup_requests (
    user_id,
    amount,
    reference_code,
    bank_name,
    note,
    status
  )
  VALUES (
    v_user_id,
    p_amount,
    p_reference_code,
    NULLIF(TRIM(p_bank_name), ''),
    NULLIF(TRIM(p_note), ''),
    'pending'
  )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

-- Kullanıcının kendi taleplerini listele (RLS yerine RPC)
CREATE OR REPLACE FUNCTION public.list_my_topup_requests()
RETURNS SETOF public.topup_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_email TEXT;
  v_user_id UUID;
BEGIN
  v_email := public.get_jwt_email();
  IF v_email IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  SELECT u.id INTO v_user_id
  FROM public.users u
  WHERE LOWER(u.email) = v_email
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Profil bulunamadı';
  END IF;

  RETURN QUERY
  SELECT *
  FROM public.topup_requests tr
  WHERE tr.user_id = v_user_id
  ORDER BY tr.created_at DESC;
END;
$$;

-- Kullanıcı pending talebini iptal et (RLS yerine RPC)
CREATE OR REPLACE FUNCTION public.cancel_my_topup_request(p_request_id UUID)
RETURNS public.topup_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_email TEXT;
  v_user_id UUID;
  v_row public.topup_requests;
BEGIN
  v_email := public.get_jwt_email();
  IF v_email IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  SELECT u.id INTO v_user_id
  FROM public.users u
  WHERE LOWER(u.email) = v_email
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Profil bulunamadı';
  END IF;

  UPDATE public.topup_requests
  SET status = 'cancelled'
  WHERE id = p_request_id AND user_id = v_user_id AND status = 'pending'
  RETURNING * INTO v_row;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Talep bulunamadı veya iptal edilemez';
  END IF;

  RETURN v_row;
END;
$$;

-- Kullaniciya ait tum aktif kiralamalari iptal et (eski/orphan kayitlar icin)
CREATE OR REPLACE FUNCTION public.cancel_user_active_rentals(p_user_id UUID)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    r RECORD;
    v_count INTEGER := 0;
BEGIN
    FOR r IN
        SELECT id, bike_id, station_start_id FROM public.rentals
        WHERE user_id = p_user_id AND status = 'active'
    LOOP
        UPDATE public.bikes
        SET is_reserved = false, station_id = r.station_start_id, slot_number = 1
        WHERE id = r.bike_id;
        UPDATE public.rentals SET status = 'cancelled', end_time = NOW() WHERE id = r.id;
        v_count := v_count + 1;
    END LOOP;
    RETURN v_count;
END;
$$;

-- Bakiye getir (users tablosundan)
CREATE OR REPLACE FUNCTION public.get_user_balance(p_user_id UUID)
RETURNS NUMERIC
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_balance NUMERIC;
BEGIN
    SELECT balance INTO v_balance FROM public.users WHERE id = p_user_id;
    RETURN COALESCE(v_balance, 0);
END;
$$;

-- Uygulama ayarlarini getir (tek satir)
CREATE OR REPLACE FUNCTION public.get_app_settings()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_row RECORD;
BEGIN
    SELECT price_per_minute, min_topup, max_topup, min_rental_balance, topup_recipient_name, topup_bank_name, topup_iban
    INTO v_row FROM public.app_settings LIMIT 1;
    IF v_row IS NULL THEN
        RETURN json_build_object(
            'price_per_minute', 1.50,
            'min_topup', 10.00,
            'max_topup', 500.00,
            'min_rental_balance', 5.00,
            'topup_recipient_name', NULL,
            'topup_bank_name', NULL,
            'topup_iban', NULL
        );
    END IF;
    RETURN json_build_object(
        'price_per_minute', COALESCE(v_row.price_per_minute, 1.50),
        'min_topup', COALESCE(v_row.min_topup, 10.00),
        'max_topup', COALESCE(v_row.max_topup, 500.00),
        'min_rental_balance', COALESCE(v_row.min_rental_balance, 5.00),
        'topup_recipient_name', v_row.topup_recipient_name,
        'topup_bank_name', v_row.topup_bank_name,
        'topup_iban', v_row.topup_iban
    );
END;
$$;

-- Tutar yukle (bakiye ekle) - min/max app_settings'den
CREATE OR REPLACE FUNCTION public.execute_topup(
    p_user_id UUID,
    p_amount NUMERIC
)
RETURNS NUMERIC
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_new_balance NUMERIC;
    v_min_topup NUMERIC;
    v_max_topup NUMERIC;
BEGIN
    IF p_amount <= 0 THEN
        RAISE EXCEPTION 'Gecersiz tutar';
    END IF;

    SELECT COALESCE(min_topup, 10), COALESCE(max_topup, 500)
    INTO v_min_topup, v_max_topup FROM public.app_settings LIMIT 1;
    IF v_min_topup IS NULL THEN v_min_topup := 10; END IF;
    IF v_max_topup IS NULL THEN v_max_topup := 500; END IF;

    IF p_amount < v_min_topup THEN
        RAISE EXCEPTION 'Minimum % TL yuklenebilir', v_min_topup;
    END IF;
    IF p_amount > v_max_topup THEN
        RAISE EXCEPTION 'Maksimum % TL yuklenebilir', v_max_topup;
    END IF;

    -- Bakiye guncelle
    UPDATE public.users
    SET balance = COALESCE(balance, 0) + p_amount
    WHERE id = p_user_id
    RETURNING balance INTO v_new_balance;

    -- Islem kaydi olustur
    INSERT INTO public.transactions (user_id, amount, type, description)
    VALUES (p_user_id, p_amount, 'topup', 'Bakiye yükleme');

    RETURN v_new_balance;
END;
$$;

-- Odeme yap (bakiyeden dus)
CREATE OR REPLACE FUNCTION public.execute_deduction(
    p_user_id UUID,
    p_amount NUMERIC,
    p_rental_id UUID DEFAULT NULL
)
RETURNS NUMERIC
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_current_balance NUMERIC;
    v_new_balance NUMERIC;
BEGIN
    -- Mevcut bakiyeyi al
    SELECT balance INTO v_current_balance FROM public.users WHERE id = p_user_id;
    
    IF COALESCE(v_current_balance, 0) < p_amount THEN
        RAISE EXCEPTION 'Yetersiz bakiye';
    END IF;

    -- Bakiyeyi guncelle
    UPDATE public.users
    SET balance = balance - p_amount
    WHERE id = p_user_id
    RETURNING balance INTO v_new_balance;

    -- Islem kaydi olustur
    INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
    VALUES (p_user_id, p_rental_id, p_amount, 'payment', CASE WHEN p_rental_id IS NOT NULL THEN 'Bisiklet kiralama' ELSE 'Odeme' END);

    RETURN v_new_balance;
END;
$$;

-- Islem gecmisi
CREATE OR REPLACE FUNCTION public.get_transactions(p_user_id UUID)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_agg(
        json_build_object(
            'id', t.id,
            'user_id', t.user_id,
            'rental_id', t.rental_id,
            'amount', t.amount,
            'type', t.type,
            'description', t.description,
            'created_at', t.created_at
        )
        ORDER BY t.created_at DESC
    ) INTO v_result
    FROM public.transactions t
    WHERE t.user_id = p_user_id;

    RETURN COALESCE(v_result, '[]'::json);
END;
$$;

-- Aktif kiralamayi iptal et
CREATE OR REPLACE FUNCTION public.cancel_rental(p_rental_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_bike_id UUID;
BEGIN
    SELECT bike_id INTO v_bike_id FROM public.rentals WHERE id = p_rental_id AND status = 'active';
    IF v_bike_id IS NULL THEN
        RAISE EXCEPTION 'Aktif kiralama bulunamadi';
    END IF;
    UPDATE public.bikes SET is_reserved = false WHERE id = v_bike_id;
    UPDATE public.rentals SET status = 'cancelled', end_time = NOW() WHERE id = p_rental_id;
END;
$$;
-- Binelim - Supabase RPC Fonksiyonlari
-- Bu dosyayi Supabase SQL Editor'de calistirin

-- Bakiye ekleme fonksiyonu - min/max app_settings tablosundan (02_functions.sql'de tam versiyonu var)
CREATE OR REPLACE FUNCTION execute_topup(p_user_id UUID, p_amount NUMERIC)
RETURNS NUMERIC
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    new_balance NUMERIC;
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
    IF p_amount < v_min_topup THEN RAISE EXCEPTION 'Minimum % TL yuklenebilir', v_min_topup; END IF;
    IF p_amount > v_max_topup THEN RAISE EXCEPTION 'Maksimum % TL yuklenebilir', v_max_topup; END IF;

    UPDATE public.users
    SET balance = COALESCE(balance, 0) + p_amount
    WHERE id = p_user_id
    RETURNING balance INTO new_balance;
    
    INSERT INTO public.transactions (user_id, amount, type, description)
    VALUES (p_user_id, p_amount, 'topup', 'Bakiye yukleme');
    
    RETURN new_balance;
END;
$$;

-- Bakiye dusme fonksiyonu (Nihai benzersiz isim)
CREATE OR REPLACE FUNCTION execute_deduction(p_user_id UUID, p_amount NUMERIC, p_rental_id UUID DEFAULT NULL)
RETURNS NUMERIC
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    current_balance NUMERIC;
    new_balance NUMERIC;
BEGIN
    SELECT balance INTO current_balance
    FROM public.users
    WHERE id = p_user_id;
    
    IF current_balance IS NULL OR current_balance < p_amount THEN
        RAISE EXCEPTION 'Yetersiz bakiye';
    END IF;
    
    UPDATE public.users
    SET balance = balance - p_amount
    WHERE id = p_user_id
    RETURNING balance INTO new_balance;
    
    -- Islem kaydi
    INSERT INTO public.transactions (user_id, rental_id, amount, type, description)
    VALUES (p_user_id, p_rental_id, p_amount, 'payment', CASE WHEN p_rental_id IS NOT NULL THEN 'Bisiklet kiralama' ELSE 'Odeme' END);
    
    RETURN new_balance;
END;
$$;

-- Istasyondaki musait bisiklet sayisi
CREATE OR REPLACE FUNCTION get_available_bikes_count(p_station_id UUID)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    bike_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO bike_count
    FROM bikes
    WHERE station_id = p_station_id
      AND is_active = true
      AND is_reserved = false;
    
    RETURN bike_count;
END;
$$;

-- Istasyondaki bos slot sayisi
CREATE OR REPLACE FUNCTION get_empty_slots_count(p_station_id UUID)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    total_slots INTEGER;
    used_slots INTEGER;
BEGIN
    SELECT total_slots INTO total_slots
    FROM stations
    WHERE id = p_station_id;
    
    SELECT COUNT(*) INTO used_slots
    FROM bikes
    WHERE station_id = p_station_id;
    
    RETURN total_slots - used_slots;
END;
$$;

-- Row Level Security (RLS) Politikalari
-- Users tablosu
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own profile" ON users;
CREATE POLICY "Users can view own profile"
    ON users FOR SELECT
    USING (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update own profile" ON users;
CREATE POLICY "Users can update own profile"
    ON users FOR UPDATE
    USING (auth.uid() = id);

-- Rentals tablosu
ALTER TABLE rentals ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own rentals" ON rentals;
CREATE POLICY "Users can view own rentals"
    ON rentals FOR SELECT
    USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can create own rentals" ON rentals;
CREATE POLICY "Users can create own rentals"
    ON rentals FOR INSERT
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own rentals" ON rentals;
CREATE POLICY "Users can update own rentals"
    ON rentals FOR UPDATE
    USING (auth.uid() = user_id);

-- User balances tablosu (silindi)

-- Transactions tablosu
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own transactions" ON transactions;
CREATE POLICY "Users can view own transactions"
    ON transactions FOR SELECT
    USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert own transactions" ON transactions;
CREATE POLICY "Users can insert own transactions"
    ON transactions FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Stations tablosu (herkes gorebilir)
ALTER TABLE stations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view stations" ON stations;
CREATE POLICY "Anyone can view stations"
    ON stations FOR SELECT
    TO authenticated
    USING (true);

-- Bikes tablosu (herkes gorebilir)
ALTER TABLE bikes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view bikes" ON bikes;
CREATE POLICY "Anyone can view bikes"
    ON bikes FOR SELECT
    TO authenticated
    USING (true);

-- Ornek veri ekleme
-- Istasyonlar
INSERT INTO stations (id, name, address, latitude, longitude, total_slots, iot_device_id, iot_status)
VALUES 
    ('00000000-0000-0000-0000-000000000001', 'Mus Alparslan Universitesi Merkez Istasyon', 'MAU Kampusu, Mus', 38.7430, 41.5060, 15, 'IOT_MAU_001', 'online'),
    ('00000000-0000-0000-0000-000000000002', 'Kutuphane Istasyonu', 'Merkez Kutuphane Yani, MAU', 38.7445, 41.5075, 10, 'IOT_MAU_002', 'online'),
    ('00000000-0000-0000-0000-000000000003', 'Yemekhane Istasyonu', 'Merkez Yemekhane, MAU', 38.7420, 41.5045, 8, 'IOT_MAU_003', 'online')
ON CONFLICT DO NOTHING;

-- Bisikletler (her istasyona ornek bisikletler)
INSERT INTO bikes (id, qr_code, station_id, slot_number, is_active, is_reserved)
SELECT 
    gen_random_uuid(),
    'MAU-' || LPAD(ROW_NUMBER() OVER ()::TEXT, 3, '0'),
    '00000000-0000-0000-0000-000000000001',
    ROW_NUMBER() OVER (),
    true,
    false
FROM generate_series(1, 10)
ON CONFLICT DO NOTHING;

INSERT INTO bikes (id, qr_code, station_id, slot_number, is_active, is_reserved)
SELECT 
    gen_random_uuid(),
    'MAU-1' || LPAD(ROW_NUMBER() OVER ()::TEXT, 2, '0'),
    '00000000-0000-0000-0000-000000000002',
    ROW_NUMBER() OVER (),
    true,
    false
FROM generate_series(1, 6)
ON CONFLICT DO NOTHING;

INSERT INTO bikes (id, qr_code, station_id, slot_number, is_active, is_reserved)
SELECT 
    gen_random_uuid(),
    'MAU-2' || LPAD(ROW_NUMBER() OVER ()::TEXT, 2, '0'),
    '00000000-0000-0000-0000-000000000003',
    ROW_NUMBER() OVER (),
    true,
    false
FROM generate_series(1, 4)
ON CONFLICT DO NOTHING;

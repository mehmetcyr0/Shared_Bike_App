-- Demo veri (gelistirme / bitirme projesi)

INSERT INTO public.app_settings (
  price_per_minute,
  min_topup,
  max_topup,
  min_rental_balance,
  topup_recipient_name,
  topup_bank_name,
  topup_iban
)
SELECT 1.50, 10, 500, 5,
  'BINELIM YAZILIM LTD',
  'Demo Bank',
  'TR00 0000 0000 0000 0000 0000 00'
WHERE NOT EXISTS (SELECT 1 FROM public.app_settings LIMIT 1);

-- Admin kullanici (auth.users ile eslesmeli — kayit sonrasi id guncelleyin)
INSERT INTO public.users (id, email, password_hash, full_name, phone, is_admin, balance)
VALUES (
  '00000000-0000-0000-0000-000000000001',
  'admin@binelim.com',
  '',
  'Admin',
  '',
  true,
  1000
)
ON CONFLICT (email) DO UPDATE SET
  full_name = EXCLUDED.full_name,
  is_admin = EXCLUDED.is_admin,
  balance = GREATEST(public.users.balance, EXCLUDED.balance);

-- Ornek istasyon (Mus)
INSERT INTO public.stations (id, name, address, latitude, longitude, total_slots, available_bikes, iot_device_id, iot_status)
VALUES (
  '11111111-1111-1111-1111-111111111102',
  'Ali Hocanın Odası',
  'Mus Universitesi',
  38.7430,
  41.5060,
  8,
  0,
  'IOT-MUS-002',
  'online'
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  iot_device_id = EXCLUDED.iot_device_id;

INSERT INTO public.stations (id, name, address, latitude, longitude, total_slots, available_bikes, iot_device_id, iot_status)
VALUES (
  '11111111-1111-1111-1111-111111111101',
  'Merkez Istasyon',
  'Mus merkez',
  38.7500,
  41.5100,
  10,
  0,
  'IOT-MUS-001',
  'offline'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.bikes (qr_code, station_id, slot_number, is_active, is_reserved)
VALUES
  ('BNL-001-001', '11111111-1111-1111-1111-111111111102', 1, true, false),
  ('BNL-002-001', '11111111-1111-1111-1111-111111111102', 2, true, false),
  ('MAU-203', '11111111-1111-1111-1111-111111111102', 3, true, false)
ON CONFLICT (qr_code) DO UPDATE SET
  station_id = EXCLUDED.station_id,
  slot_number = EXCLUDED.slot_number,
  is_active = EXCLUDED.is_active;

-- IoT slot kayitlari (Deneyap NFC / station_slot_poll / station_nfc_return)
INSERT INTO public.station_slots (station_id, slot_number, iot_device_id, current_bike_id)
SELECT
  s.id,
  n.slot_number,
  'SLOT-MUS-002-' || lpad(n.slot_number::text, 2, '0'),
  (
    SELECT b.id FROM public.bikes b
    WHERE b.station_id = s.id AND b.slot_number = n.slot_number AND b.is_active = true
    LIMIT 1
  )
FROM public.stations s
CROSS JOIN generate_series(1, 8) AS n(slot_number)
WHERE s.id = '11111111-1111-1111-1111-111111111102'::uuid
ON CONFLICT (station_id, slot_number) DO UPDATE SET
  iot_device_id = EXCLUDED.iot_device_id,
  updated_at = now();

SELECT public.sync_stations_available_bikes();

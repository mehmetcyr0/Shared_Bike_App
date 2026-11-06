-- IoT / NFC: station_slots kayitlari (slot_not_found hatasi icin)
-- Deneyap firmware: STATION_ID + SLOT_NUMBER + DEVICE_SECRET
-- Ornek: Ali Hocanin Odasi slot 1 -> SLOT-MUS-002-01
--
-- Supabase SQL Editor'da calistirin (09_nfc_dock.sql sonrasi).

-- Tablo yoksa olustur (09 ile ayni)
CREATE TABLE IF NOT EXISTS public.station_slots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  station_id uuid NOT NULL REFERENCES public.stations (id) ON DELETE CASCADE,
  slot_number integer NOT NULL,
  iot_device_id text NOT NULL UNIQUE,
  pending_unlock boolean NOT NULL DEFAULT false,
  pending_lock boolean NOT NULL DEFAULT false,
  current_bike_id uuid REFERENCES public.bikes (id) ON DELETE SET NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (station_id, slot_number)
);

-- ---------------------------------------------------------------------------
-- Ali Hocanin Odasi (IOT-MUS-002) — 8 slot
-- Slot 1 DEVICE_SECRET firmware ile: SLOT-MUS-002-01
-- ---------------------------------------------------------------------------
INSERT INTO public.station_slots (station_id, slot_number, iot_device_id, current_bike_id)
SELECT
  s.id,
  n.slot_number,
  'SLOT-MUS-002-' || lpad(n.slot_number::text, 2, '0'),
  (
    SELECT b.id
    FROM public.bikes b
    WHERE b.station_id = s.id
      AND b.slot_number = n.slot_number
      AND b.is_active = true
    ORDER BY b.qr_code
    LIMIT 1
  )
FROM public.stations s
CROSS JOIN generate_series(1, 8) AS n(slot_number)
WHERE s.id = '11111111-1111-1111-1111-111111111102'::uuid
ON CONFLICT (station_id, slot_number) DO UPDATE SET
  iot_device_id = EXCLUDED.iot_device_id,
  current_bike_id = COALESCE(
    station_slots.current_bike_id,
    EXCLUDED.current_bike_id
  ),
  updated_at = now();

-- Merkez istasyon (IOT-MUS-001) — 10 slot (gelecek cihazlar icin)
INSERT INTO public.station_slots (station_id, slot_number, iot_device_id, current_bike_id)
SELECT
  s.id,
  n.slot_number,
  'SLOT-MUS-001-' || lpad(n.slot_number::text, 2, '0'),
  (
    SELECT b.id
    FROM public.bikes b
    WHERE b.station_id = s.id
      AND b.slot_number = n.slot_number
      AND b.is_active = true
    ORDER BY b.qr_code
    LIMIT 1
  )
FROM public.stations s
CROSS JOIN generate_series(1, 10) AS n(slot_number)
WHERE s.id = '11111111-1111-1111-1111-111111111101'::uuid
ON CONFLICT (station_id, slot_number) DO UPDATE SET
  iot_device_id = EXCLUDED.iot_device_id,
  current_bike_id = COALESCE(
    station_slots.current_bike_id,
    EXCLUDED.current_bike_id
  ),
  updated_at = now();

-- NFC UID: zaten kayitliysa tekrar yazma (bikes_nfc_uid_key cakismasi olmaz)
-- Kart 3A:D8:0B:16 baska bisikletteyse asagidaki SELECT hangisi oldugunu gosterir
UPDATE public.bikes b
SET nfc_uid = '3A:D8:0B:16'
WHERE b.qr_code = 'BNL-001-003'
  AND (
    b.nfc_uid IS NULL
    OR b.nfc_uid = ''
    OR lower(replace(b.nfc_uid, ':', '')) = lower(replace('3A:D8:0B:16', ':', ''))
  )
  AND NOT EXISTS (
    SELECT 1
    FROM public.bikes other
    WHERE other.id <> b.id
      AND lower(replace(other.nfc_uid, ':', '')) = lower(replace('3A:D8:0B:16', ':', ''))
  );

-- Kontrol: slotlar + NFC UID hangi bisikette?
SELECT
  ss.slot_number,  ss.iot_device_id,
  s.name AS istasyon,
  b.qr_code AS bisiklet,
  b.nfc_uid
FROM public.station_slots ss
JOIN public.stations s ON s.id = ss.station_id
LEFT JOIN public.bikes b ON b.id = ss.current_bike_id
WHERE s.iot_device_id = 'IOT-MUS-002'
ORDER BY ss.slot_number;

-- NFC kart hangi bisiklete bagli?
SELECT id, qr_code, nfc_uid, station_id, slot_number
FROM public.bikes
WHERE lower(replace(nfc_uid, ':', '')) = lower(replace('3A:D8:0B:16', ':', ''))
   OR qr_code = 'BNL-001-003';
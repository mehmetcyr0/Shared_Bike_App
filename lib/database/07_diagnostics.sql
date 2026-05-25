-- Teşhis sorgulari (SQL Editor — uretimde calistirmayin)
-- Kaynak: esp/station_lock/diagnostics.sql + genel kontroller

-- RPC var mi?
SELECT proname
FROM pg_proc
WHERE proname IN (
    'station_poll_unlock',
    'station_queue_unlock',
    'station_queue_lock',
    'start_rental_track',
    'finalize_rental_track'
  )
ORDER BY 1;

-- Istasyonlar ve IoT
SELECT id, name, iot_device_id, iot_status, available_bikes
FROM public.stations
ORDER BY name;

-- Kilit kuyrugu
SELECT * FROM public.station_unlock_pending;

-- Bisiklet / istasyon eslesmesi
SELECT b.id, b.qr_code, b.station_id, b.slot_number, s.name AS istasyon
FROM public.bikes b
LEFT JOIN public.stations s ON s.id = b.station_id
WHERE b.is_active = TRUE
ORDER BY s.name NULLS LAST, b.qr_code;

-- Slot cakismasi
SELECT b.station_id,
       s.name AS istasyon,
       b.slot_number,
       COUNT(*) AS bisiklet_sayisi,
       string_agg(b.qr_code, ', ' ORDER BY b.qr_code) AS qr_kodlari
FROM public.bikes b
LEFT JOIN public.stations s ON s.id = b.station_id
WHERE b.is_active = TRUE
  AND b.station_id IS NOT NULL
  AND b.slot_number IS NOT NULL
GROUP BY b.station_id, s.name, b.slot_number
HAVING COUNT(*) > 1;

-- Aktif kiralamalar
SELECT r.id, r.user_id, u.email, r.start_time, b.qr_code
FROM public.rentals r
JOIN public.users u ON u.id = r.user_id
JOIN public.bikes b ON b.id = r.bike_id
WHERE r.status = 'active';

-- Son surus takibi
SELECT id, track_status, distance_meters, start_time, end_time
FROM public.rentals
WHERE track_status IS DISTINCT FROM 'none'
ORDER BY start_time DESC
LIMIT 20;

-- Manuel poll test (uuid ve sifreyi degistirin):
-- SELECT public.station_poll_unlock(
--   '11111111-1111-1111-1111-111111111102'::uuid,
--   'IOT-MUS-002'
-- );

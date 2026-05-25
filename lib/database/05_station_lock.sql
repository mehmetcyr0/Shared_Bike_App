-- Binelim: Istasyon kilidi (ESP32) — yalnızca istasyon bazlı acma
-- Tek kaynak: lib/database/05_station_lock.sql
--
-- ESP poll (`station_poll_unlock`) ONCE `stations.iot_device_id` ile cihaz sifresini
-- karsilastirir; bos/uyusmuyorsa her zaman unlock:false, lock:false doner.
-- Kirala sonrasi kilit acilmiyorsa: stations.id = ESP STATION_ID, iot_device_id = ESP STATION_DEVICE_SECRET.
--
-- Bir istasyonda ileride birden fazla bisiklet park edilebilir. Hangi bisikletin hangi
-- slotta oldugu icin ileride istasyon tarafina NFC okuyucu + bisiklet NFC etiketi eklenecek;
-- simdilik bisiklet/slot bu katmanda yok: tek bir bayrak, "bu istasyon kilidi acilsin".
--
-- Mobil: kiralama baslangici station_queue_unlock(station_id)
--       ayni istasyona iade + kiralama bitisi station_queue_lock(station_id)
-- Cihaz: periyodik station_poll_unlock(station_id, device_secret) -> { unlock, lock }

-- Bekleyen istasyon kilidi acma / kapatma talepleri
CREATE TABLE IF NOT EXISTS public.station_unlock_pending (
  station_id UUID PRIMARY KEY REFERENCES public.stations (id) ON DELETE CASCADE,
  pending BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW ()
);

ALTER TABLE public.station_unlock_pending
  ADD COLUMN IF NOT EXISTS pending_lock BOOLEAN NOT NULL DEFAULT FALSE;

-- ESP32: anon key + stations.iot_device_id ile kimlik dogrulama
CREATE OR REPLACE FUNCTION public.station_poll_unlock (p_station_id UUID, p_device_secret TEXT)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  dev TEXT;
BEGIN
  SELECT iot_device_id INTO dev
  FROM public.stations
  WHERE id = p_station_id;

  IF dev IS NULL OR length(trim(dev)) = 0 THEN
    RETURN json_build_object('unlock', false, 'lock', false);
  END IF;

  IF trim(dev) IS DISTINCT FROM trim(p_device_secret) THEN
    RETURN json_build_object('unlock', false, 'lock', false);
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.station_unlock_pending
    WHERE station_id = p_station_id
      AND pending = TRUE
  ) THEN
    UPDATE public.station_unlock_pending
    SET
      pending = FALSE,
      updated_at = NOW()
    WHERE station_id = p_station_id;

    RETURN json_build_object('unlock', true, 'lock', false);
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.station_unlock_pending
    WHERE station_id = p_station_id
      AND pending_lock = TRUE
  ) THEN
    UPDATE public.station_unlock_pending
    SET
      pending_lock = FALSE,
      updated_at = NOW()
    WHERE station_id = p_station_id;

    RETURN json_build_object('unlock', false, 'lock', true);
  END IF;

  RETURN json_build_object('unlock', false, 'lock', false);
END;
$$;

-- Mobil uygulama: secilen istasyon için kilidi ac talebi (bisiklet kimligi yok)
CREATE OR REPLACE FUNCTION public.station_queue_unlock (p_station_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.station_unlock_pending (station_id, pending, updated_at)
  VALUES (p_station_id, TRUE, NOW())
  ON CONFLICT (station_id)
    DO UPDATE SET
      pending = TRUE,
      pending_lock = FALSE,
      updated_at = EXCLUDED.updated_at;
END;
$$;

-- Mobil: kiralama ayni istasyonda bittiginde kilidi kapat (motor ters yon)
CREATE OR REPLACE FUNCTION public.station_queue_lock (p_station_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.station_unlock_pending (station_id, pending, pending_lock, updated_at)
  VALUES (p_station_id, FALSE, TRUE, NOW())
  ON CONFLICT (station_id)
    DO UPDATE SET
      pending_lock = TRUE,
      pending = FALSE,
      updated_at = EXCLUDED.updated_at;
END;
$$;

GRANT EXECUTE ON FUNCTION public.station_poll_unlock (UUID, TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.station_poll_unlock (UUID, TEXT) TO authenticated;

GRANT EXECUTE ON FUNCTION public.station_queue_unlock (UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.station_queue_lock (UUID) TO authenticated;

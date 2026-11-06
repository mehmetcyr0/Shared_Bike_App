-- Binelim: Temel veritabanı şeması
-- Supabase SQL Editor'da ilk kurulumda çalıştırın.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ---------------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.users (
  id uuid PRIMARY KEY,
  email text NOT NULL UNIQUE,
  password_hash text NOT NULL DEFAULT '',
  full_name text,
  phone text,
  is_admin boolean NOT NULL DEFAULT false,
  balance numeric(12, 2) NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- app_settings
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.app_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  price_per_minute numeric(10, 2) NOT NULL DEFAULT 1.50,
  min_topup numeric(10, 2) NOT NULL DEFAULT 10,
  max_topup numeric(10, 2) NOT NULL DEFAULT 500,
  min_rental_balance numeric(10, 2) NOT NULL DEFAULT 5,
  topup_recipient_name text,
  topup_bank_name text,
  topup_iban text,
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.app_settings
  ADD COLUMN IF NOT EXISTS topup_recipient_name text,
  ADD COLUMN IF NOT EXISTS topup_bank_name text,
  ADD COLUMN IF NOT EXISTS topup_iban text;

-- ---------------------------------------------------------------------------
-- stations
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.stations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  address text,
  latitude numeric(10, 6) NOT NULL,
  longitude numeric(10, 6) NOT NULL,
  total_slots integer NOT NULL DEFAULT 10,
  available_bikes integer NOT NULL DEFAULT 0,
  iot_device_id text UNIQUE,
  iot_status text DEFAULT 'offline',
  last_heartbeat timestamptz,
  created_at timestamptz DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- bikes
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.bikes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  qr_code text NOT NULL UNIQUE,
  nfc_uid text UNIQUE,
  station_id uuid REFERENCES public.stations (id) ON DELETE SET NULL,
  slot_number integer,
  is_active boolean NOT NULL DEFAULT true,
  is_reserved boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE public.bikes ADD COLUMN IF NOT EXISTS nfc_uid text UNIQUE;

-- station_id ve slot_number birlikte dolu veya birlikte bos olmali
ALTER TABLE public.bikes DROP CONSTRAINT IF EXISTS slot_station_consistency;
ALTER TABLE public.bikes ADD CONSTRAINT slot_station_consistency CHECK (
  (station_id IS NULL AND slot_number IS NULL)
  OR (station_id IS NOT NULL AND slot_number IS NOT NULL)
);

-- ---------------------------------------------------------------------------
-- rentals
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.rentals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
  bike_id uuid NOT NULL REFERENCES public.bikes (id) ON DELETE RESTRICT,
  station_start_id uuid NOT NULL REFERENCES public.stations (id) ON DELETE RESTRICT,
  station_end_id uuid REFERENCES public.stations (id) ON DELETE SET NULL,
  start_time timestamptz DEFAULT now(),
  end_time timestamptz,
  status text NOT NULL DEFAULT 'active',
  total_price numeric(10, 2) NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  CONSTRAINT rentals_status_check CHECK (status IN ('active', 'completed', 'cancelled'))
);

ALTER TABLE public.rentals
  ADD COLUMN IF NOT EXISTS distance_meters numeric(10, 2),
  ADD COLUMN IF NOT EXISTS avg_speed_kmh numeric(6, 2),
  ADD COLUMN IF NOT EXISTS max_speed_kmh numeric(6, 2),
  ADD COLUMN IF NOT EXISTS track_status text NOT NULL DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS route_polyline text,
  ADD COLUMN IF NOT EXISTS start_lat double precision,
  ADD COLUMN IF NOT EXISTS start_lng double precision,
  ADD COLUMN IF NOT EXISTS end_lat double precision,
  ADD COLUMN IF NOT EXISTS end_lng double precision;

ALTER TABLE public.rentals
  DROP CONSTRAINT IF EXISTS rentals_track_status_check;

ALTER TABLE public.rentals
  ADD CONSTRAINT rentals_track_status_check
  CHECK (track_status IN ('none', 'recording', 'completed', 'failed'));

-- ---------------------------------------------------------------------------
-- transactions
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
  rental_id uuid REFERENCES public.rentals (id) ON DELETE SET NULL,
  amount numeric(10, 2) NOT NULL,
  type text NOT NULL,
  description text,
  created_at timestamptz DEFAULT now(),
  CONSTRAINT transactions_type_check CHECK (type IN ('payment', 'topup', 'refund'))
);

-- ---------------------------------------------------------------------------
-- maintenance_logs
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.maintenance_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  bike_id uuid NOT NULL REFERENCES public.bikes (id) ON DELETE CASCADE,
  maintenance_date timestamptz,
  performed_by text,
  notes text,
  created_at timestamptz DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- topup_requests (IBAN ile bakiye yükleme talebi)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.topup_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
  amount numeric(10, 2) NOT NULL,
  reference_code text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  bank_name text,
  note text,
  receipt_path text,
  rejection_reason text,
  reviewed_by uuid REFERENCES public.users (id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  CONSTRAINT topup_requests_status_check CHECK (
    status IN ('pending', 'approved', 'rejected', 'cancelled')
  )
);

CREATE INDEX IF NOT EXISTS idx_topup_requests_user_created
  ON public.topup_requests (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_topup_requests_status_created
  ON public.topup_requests (status, created_at DESC);

-- ---------------------------------------------------------------------------
-- rental_track_points (GPS — ayrıntı: 06_ride_tracking.sql)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.rental_track_points (
  id bigserial PRIMARY KEY,
  rental_id uuid NOT NULL REFERENCES public.rentals (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  latitude double precision NOT NULL,
  longitude double precision NOT NULL,
  accuracy_m real,
  altitude_m real,
  speed_mps real,
  heading real,
  seq integer NOT NULL,
  UNIQUE (rental_id, seq)
);

CREATE INDEX IF NOT EXISTS idx_rental_track_points_rental
  ON public.rental_track_points (rental_id, seq);

-- ---------------------------------------------------------------------------
-- station_unlock_pending (eski — geriye uyumluluk; yeni sistem station_slots kullanir)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.station_unlock_pending (
  station_id uuid PRIMARY KEY REFERENCES public.stations (id) ON DELETE CASCADE,
  pending boolean NOT NULL DEFAULT false,
  pending_lock boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- station_slots (NFC dock sistemi — her slot = bir Deneyap kart)
-- Ayrintı: 09_nfc_dock.sql
-- ---------------------------------------------------------------------------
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

CREATE INDEX IF NOT EXISTS idx_station_slots_bike ON public.station_slots (current_bike_id);

-- Istasyon slotunda yalnizca 1 aktif bisiklet (park)
CREATE UNIQUE INDEX IF NOT EXISTS idx_bikes_one_per_slot
  ON public.bikes (station_id, slot_number)
  WHERE station_id IS NOT NULL
    AND slot_number IS NOT NULL
    AND is_active = true;

CREATE INDEX IF NOT EXISTS idx_rentals_user_status ON public.rentals (user_id, status);
CREATE INDEX IF NOT EXISTS idx_bikes_station ON public.bikes (station_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user ON public.transactions (user_id, created_at DESC);

# Binelim — Supabase veritabanı (tek kaynak)

Tüm PostgreSQL şema, RPC, RLS ve teşhis SQL dosyaları bu klasördedir.

## Kurulum sırası (Supabase SQL Editor)

Yeni proje veya sıfırdan kurulumda dosyaları **numara sırasıyla** çalıştırın:

| Sıra | Dosya | İçerik |
|------|--------|--------|
| 1 | `01_schema.sql` | Tablolar, indeksler, temel kısıtlar |
| 2 | `02_functions_auth.sql` | Auth trigger + kullanıcı profil RPC |
| 3 | `02_functions_core.sql` | İstasyon, kiralama, bakiye RPC |
| 4 | `02_functions_topup.sql` | IBAN yükleme talepleri RPC |
| 5 | `03_seed_data.sql` | Demo istasyon / bisiklet / ayarlar (opsiyonel) |
| 6 | `04_rls_policies.sql` | GRANT + RLS politikaları |
| 7 | `05_station_lock.sql` | ESP32 istasyon kilidi |
| 8 | `06_ride_tracking.sql` | GPS sürüş takibi |
| 9 | `07_diagnostics.sql` | Teşhis sorguları (**üretimde çalıştırmayın**) |
| 10 | `09_nfc_dock.sql` | NFC slot dock + iade RPC |
| — | `10_fix_is_admin.sql` | `is_admin()` eksikse (bakiye hatası 42883) |
| — | `12_mobile_fix_bundle.sql` | **Mobil: is_admin + istasyon RPC + RLS (tek dosya)** |
| — | `18_app_settings_sync.sql` | **IBAN admin→mobil: tek satır, get_app_settings, RLS SELECT** |

`08_optional_stations_select.sql` — yalnızca mobilde `stations` tablosuna doğrudan SELECT istiyorsanız.

## Eski konumlar

| Eski yol | Yeni yol |
|----------|----------|
| `supabase/migrations/20260515_rental_ride_tracking.sql` | `06_ride_tracking.sql` |
| `esp/station_lock/supabase_station_poll_unlock.sql` | `05_station_lock.sql` |
| `esp/station_lock/diagnostics.sql` | `07_diagnostics.sql` (birleştirildi) |

## Mobil / admin tarafından kullanılan RPC özeti

- **Auth:** `get_user_profile_for_auth`, `update_user_profile`
- **İstasyon:** `get_stations_with_bikes`, `get_bikes_at_station`, `find_bike_by_qr`, `sync_stations_available_bikes`
- **Kiralama:** `start_rental`, `end_rental`, `cancel_rental`, `get_active_rental`, `get_rental_history`, `cancel_user_active_rentals`
- **Cüzdan:** `get_user_balance`, `execute_topup`, `execute_deduction`, `get_transactions`, `get_app_settings` (IBAN: `topup_recipient_name`, `topup_bank_name`, `topup_iban` → `app_settings`; mobil: `lib/screens/wallet/README.md`)
- **Yükleme talebi:** `create_topup_request`, `list_my_topup_requests`, `cancel_my_topup_request`, `approve_topup_request`, `reject_topup_request`
- **Kilit:** `station_queue_unlock`, `station_queue_lock`, `station_poll_unlock`
- **Sürüş:** `start_rental_track`, `append_rental_track_points`, `finalize_rental_track`, `get_rental_track`

## Not

Canlı Supabase projesinde tablolar zaten varsa yalnızca **eksik** migration dosyalarını (ör. `06_ride_tracking.sql`) çalıştırın; `01_schema.sql` tamamını tekrar çalıştırmak çakışma üretebilir.

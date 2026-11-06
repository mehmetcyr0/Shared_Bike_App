# Cüzdan ekranları — veri kaynakları

## IBAN ve ödeme bilgileri

Yalnızca **Bakiye Yükle** (`topup_screen.dart`) ekranında gösterilir.

| Alan | Kaynak |
|------|--------|
| Alıcı, banka, IBAN | Supabase RPC `get_app_settings` → `app_settings` tablosu |
| Min/max yükleme | Aynı RPC |
| Yedek (RPC hata) | `SupabaseConfig` sabitleri (`lib/config/supabase_config.dart`) |

Akış: `TopUpScreen` → `AppConfigService.getSettings(forceRefresh: true)` → `rpc('get_app_settings')`.

Admin panel **Ayarlar** ekranı `app_settings` tablosunu günceller; mobil bir sonraki RPC ile yeni değerleri alır.

## Diğer ekranlar

| Ekran | RPC / servis |
|-------|----------------|
| `wallet_screen.dart` | `get_user_balance`, `get_transactions` (`BalanceService`) |
| `topup_requests_screen.dart` | `list_my_topup_requests` (`TopupRequestService`) |
| Talep oluşturma | `create_topup_request` (IBAN göstermez; havale sonrası onay) |

SQL: `lib/database/02_functions_core.sql` (`get_app_settings`), `02_functions_topup.sql`.

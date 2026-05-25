# Binelim

Paylaşımlı bisiklet kiralama uygulaması.

Bu proje bir **bitirme projesi**dir ve **geliştirilmeye devam etmektedir**.

## Proje Kapsamı

- **Mobil uygulama (Flutter)** — Kullanıcıların bisiklet kiralaması, istasyon ve harita görüntülemesi, cüzdan ve profil yönetimi.
- **Admin paneli** — (Planlanan / geliştirme aşamasında)
- **IoT entegrasyonu** — İstasyon ve bisiklet sensörleri, cihaz yönetimi. (Planlanan / geliştirme aşamasında)
- **Backend** — Veritabanı, API ve iş kuralları; admin paneli ve IoT ile birlikte tek bir sistem olarak tamamlanacak.

Mobil uygulama şu an **Supabase** (auth, PostgreSQL, RPC) ile çalışmaktadır; admin paneli, IoT katmanı ve backend geliştirmeleriyle bütünleşik bir yapı hedeflenmektedir.

### Supabase Auth (Kayıt + Şifre Sıfırlama)

Kayıt ve "Şifremi unuttum" e-postasının çalışması için:

1. **Supabase Dashboard** → **Authentication** → **Providers** → **Email**: "Enable Email signup" açık olsun.
2. **Veritabanını kurun**: **SQL Editor** → [`lib/database/README.md`](lib/database/README.md) dosyasındaki sırayla SQL dosyalarını çalıştırın. Özellikle `02_functions_auth.sql` içindeki `handle_new_auth_user` trigger'ı, `auth.users` → `public.users` senkronunu sağlar.
3. **Redirect URL** (şifre sıfırlama): **Authentication** → **URL Configuration** → **Redirect URLs** listesine `binelim://auth/callback` ekleyin.

Yeni kayıtlar hem Authentication sayfasında hem `public.users` tablosunda görünür; şifre sıfırlama e-postası gönderilir. Eski yalnızca `public.users`'a eklenen hesaplar için "Şifremi unuttum" e-postası gelmez (giriş yapıp kullanmaya devam edebilirler).

**Şifre sıfırlama (mobil):** E-postadaki link uygulamayı deep link ile açar; kullanıcı uygulama içinde yeni şifresini girer. Akış ve gerekçe: `docs/supabase_deeplink_password_reset.md`.

## Teknolojiler

- **Flutter** — Mobil uygulama
- **Supabase** — Kimlik doğrulama, PostgreSQL, RPC
- **Harita** — flutter_map, OpenStreetMap
- **QR / Kamera** — mobile_scanner

## Varlıklar (Assets)

### Demo klasörü — Resimler ve GIF'ler

`lib/assets/demo` klasöründeki uygulama ekran görüntüleri ve tanıtım görselleri:

| Görsel | Açıklama |
|--------|----------|
| ![Splash](lib/assets/demo/splashscreen.gif) | Açılış ekranı (splash) |
| ![Ana sayfa](lib/assets/demo/homescreen.jpg) | Ana sayfa |
| ![İstasyondan bisiklet kirala](lib/assets/demo/rent%20a%20bike%20screen.jpg) | Bisiklet kirala ekranı |
| ![QR tarayıcı](lib/assets/demo/qr_scanner_screen.jpg) | QR tarayıcı ekranı |
| ![Aktif kiralama](lib/assets/demo/active%20rent%20screen.jpg) | Aktif kiralama ekranı |
| ![İstasyon listesi](lib/assets/demo/stations%20list.jpg) | İstasyon listesi |
| ![Cüzdan](lib/assets/demo/wallet%20screen.jpg) | Cüzdan ekranı |
| ![Profil](lib/assets/demo/profile_screen.jpg) | Profil ekranı |





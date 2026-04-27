# Supabase + Flutter: Şifre Sıfırlama ve Deep Link Akışı

Mobil uygulamada "Şifremi unuttum" ile e-posta gönderildikten sonra kullanıcı **linke tıklar**; link **uygulamayı açar** (deep link). Uygulama URL’deki token ile oturum oluşturur, ardından kullanıcı **uygulama içinde** yeni şifresini girer ve şifre güncellenir. Yani butona basınca şifre tek başına değişmez; deep link şarttır.

---

## Akış Özeti

1. Kullanıcı uygulamada "Şifremi Unuttum" → e-posta girer → `resetPasswordForEmail(email)` çağrılır.
2. Supabase e-posta gönderir; link `redirectTo` ile verilen adrese gider (örn. `binelim://auth/callback`). E-posta metni ve şablon: `docs/supabase_email_reset_password.md`.
3. Kullanıcı e-postadaki linke tıklar → cihaz **Binelim uygulamasını** açar (deep link).
4. Uygulama açılırken gelen URL okunur → **PKCE:** `exchangeCodeForSession(code)` ile oturum kurulur (query param kesilmez).
5. URL’de `type=recovery` varsa ilk ekran **Yeni şifre belirle** (ResetPasswordScreen) olur.
6. Kullanıcı yeni şifreyi iki kez girer → **Şifreyi güncelle** → `updateUser(UserAttributes(password: ...))` ile şifre Supabase Auth’da güncellenir.
7. `get_user_profile_for_auth` RPC ile `public.users` profil bilgisi alınır, yerel oturum (AuthService + SharedPreferences) yazılır ve kullanıcı ana sayfaya yönlendirilir.

---

## Neden Deep Link Şart?

- E-postadaki link **tarayıcıda** veya **uygulamada** açılabilir. Mobilde hedef **uygulama** olmalı.
- Link, Supabase’in ürettiği `access_token` ve `refresh_token`’ı **hash fragment** içinde taşır (örn. `binelim://auth/callback#access_token=...&type=recovery&...`).
- Uygulama bu URL’i alıp `getSessionFromUrl(uri)` ile işlemezse Supabase oturumu oluşmaz; `updateUser()` çağrılamaz.
- Bu yüzden **deep link** (custom scheme `binelim://`) tanımlanıp, uygulama açıldığında bu URL işlenir; böylece token ile oturum oluşturulur ve kullanıcı uygulama içinde yeni şifresini girebilir.

---

## Projede Yapılan Yapılandırmalar

### 1. Redirect URL (Supabase)

- **Authentication** → **URL Configuration** → **Redirect URLs**
- Eklenen adres: `binelim://auth/callback`
- E-postadaki "Şifremi sıfırla" linki bu adrese yönlendirilir.

### 2. Android Deep Link

- **android/app/src/main/AndroidManifest.xml**
- `MainActivity` içinde `intent-filter`:
  - `data android:scheme="binelim" android:host="auth" android:pathPrefix="/callback"`
- Böylece `binelim://auth/callback` ve alt path’ler uygulamayı açar.

### 3. iOS Deep Link

- **ios/Runner/Info.plist**
- `CFBundleURLTypes` → scheme: `binelim`, URL name: `auth`
- `binelim://...` linkleri Binelim uygulamasını açar.

### 4. Uygulama Tarafı (Flutter)

- **main.dart**: Uygulama başlarken gelen URI alınır. **PKCE:** URL’de `code` varsa `exchangeCodeForSession(code)` ile oturum kurulur; `type=recovery` ise `ResetPasswordScreen` açılır. Eski implicit link (`#access_token=...`) de desteklenir.
- **ResetPasswordScreen**: Kullanıcı yeni şifreyi girer; `updateUser(UserAttributes(password: ...))` ile güncelleme yapılır, ardından `get_user_profile_for_auth` ile yerel oturum senkronize edilir ve ana sayfaya geçilir.

### 5. Bağımlılık

- **pubspec.yaml**: `app_links` paketi eklenir; `getInitialLink()` ile cold start’ta gelen deep link okunur.

---

## PKCE ile neden daha güvenilir?

Şifre sıfırlama için **PKCE** kullanılıyor. Redirect URL’de token **hash fragment** (`#access_token=...`) yerine **query parametresi** (`?code=...`) ile gelir. Çoğu Android/iOS ve e-posta uygulaması query parametresini kesmediği için link düzgün işlenir ve şifre ekranı açılır.

- **Yapılandırma:** `SupabaseConfig.initialize()` içinde `FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce, pkceAsyncStorage: SharedPreferencesGotrueAsyncStorage())`.
- **Deep link işleme:** URL’de `code` varsa `exchangeCodeForSession(code)` çağrılır; `type=recovery` ise ResetPasswordScreen açılır.
- **Aynı cihaz:** Code verifier, “Şifremi unuttum” tıklandığında cihazda saklanır; linke tıklama da **aynı cihazda** olmalı (farklı cihazda tıklanırsa kod değişimi başarısız olur).

## Eski davranış: Sadece uygulama açılıyor (implicit / fragment kesilirse)

PKCE’ye geçmeden önce bazı cihazlarda **fragment** (`#access_token=...`) gelmiyordu. PKCE ile bu büyük ölçüde giderildi. Hâlâ `binelim://auth/callback` gelip `code` gelmezse **«Şifre sıfırlama linki açılamadı»** ekranı gösterilir; kullanıcı giriş sayfasına gidip tekrar «Şifremi unuttum» ile yeni link isteyebilir.

## Test İpuçları

- Gerçek cihazda veya emülatörde e-posta ile şifre sıfırlama isteği gönderin.
- E-postadaki linke tıklayın; **Binelim uygulaması** açılmalı (tarayıcı veya başka uygulama değil).
- Uygulama kapalıyken (cold start) linke tıklanırsa doğrudan **Yeni şifre belirle** ekranı gelmeli.
- Fragment gelmezse **«Şifre sıfırlama linki açılamadı»** ekranı gelir; girişe gidip tekrar deneyin.
- Yeni şifre kaydedildikten sonra giriş yapıp aynı şifre ile tekrar giriş deneyin.

---

## Özet

| Adım | Ne olur? |
|------|----------|
| E-postadaki buton/link | Supabase’in ürettiği URL’e gider; URL token içerir, şifreyi tek başına değiştirmez. |
| Link tıklanınca | Cihaz `binelim://auth/callback?code=...` ile uygulamayı açar (deep link). |
| Uygulama açılınca | `exchangeCodeForSession(code)` ile Auth oturumu oluşur; `type=recovery` ise ResetPasswordScreen açılır. |
| Kullanıcı şifre girer | `updateUser(password)` ile şifre Supabase’de güncellenir; yerel oturum senkronize edilir. |

Bu akış, Supabase + Flutter dokümantasyonu ve “Handling initial deeplink in password recovery” (supabase-flutter #937) gibi kaynaklarla uyumludur.

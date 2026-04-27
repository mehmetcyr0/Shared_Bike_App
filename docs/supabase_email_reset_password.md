# Supabase — Şifre Sıfırlama E-posta Şablonu

**Authentication → Email Templates → Reset password** alanına aşağıdaki metni kopyalayın.

Şifre sıfırlama linki, uygulamada `resetPasswordForEmail` çağrılırken verilen `redirectTo` adresine gider (`binelim://auth/callback`). Bu adres **Redirect URLs** listesinde olmalı; mobilde link uygulamayı açar (deep link). Akış: `docs/supabase_deeplink_password_reset.md`.

---

## Subject (Konu)

```
Binelim — Şifrenizi sıfırlayın
```

İsterseniz kısa alternatif: `Şifre sıfırlama bağlantınız`

---

## Body (HTML)

Supabase Go template sözdizimi kullanılır; değişkende **boşluk** önemli: `{{ .ConfirmationURL }}`.

```html
<h2>Şifre Sıfırlama</h2>

<p>Merhaba,</p>

<p>Binelim hesabınız için şifre sıfırlama talebinde bulundunuz. Aşağıdaki bağlantıya tıklayarak uygulamada yeni şifrenizi belirleyebilirsiniz.</p>

<p><a href="{{ .ConfirmationURL }}" style="display: inline-block; padding: 12px 24px; background-color: #2E7D32; color: white; text-decoration: none; border-radius: 8px; font-weight: bold;">Şifremi sıfırla</a></p>

<p>Bu bağlantı tek kullanımlıktır ve sınırlı süre geçerlidir.</p>

<p>Eğer bu talebi siz yapmadıysanız, bu e-postayı dikkate almayın; şifreniz değişmeyecektir.</p>

<p style="color: #666; font-size: 12px; margin-top: 24px;">— Binelim Ekibi</p>
```

---

## Notlar

- **`{{ .ConfirmationURL }}`** — Supabase’in resmi değişkeni; link otomatik doldurulur. Silmeyin; boşluklu yazın (`{{ .ConfirmationURL }}`).
- **Redirect URL:** Authentication → URL Configuration → Redirect URLs’e `binelim://auth/callback` ekleyin; link mobilde uygulamayı açacak şekilde üretilir.
- Yeşil buton rengi (`#2E7D32`) uygulamanızdaki `AppTheme.primaryGreen` ile uyumludur.
- Sade metin link isterseniz buton yerine:  
  `<p><a href="{{ .ConfirmationURL }}">Şifremi sıfırla</a></p>`

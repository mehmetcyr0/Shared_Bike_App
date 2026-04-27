# Binelim — Proje Durumu (Haftalık Plan ile Eşleştirme)

**IoT Destekli Paylaşımlı Bisiklet Sistemi** proje planınız PDF’te (örn. `IoT-Destekli-Paylasimli-Bisiklet-Sistemi.pdf`). Bu dosya, uygulamanın **şu anki tamamlanan özelliklerini** listeler; PDF’teki haftalara kendiniz eşleştirebilirsiniz.

---

## ✅ Tamamlananlar (Mobil Uygulama)

| Alan | Özellik | Durum |
|------|---------|--------|
| **Auth** | Kayıt (Supabase Auth + `public.users` trigger) | ✅ |
| **Auth** | Giriş (Supabase Auth + legacy RPC fallback) | ✅ |
| **Auth** | Çıkış, oturum kalıcılığı (SharedPreferences) | ✅ |
| **Auth** | Şifremi unuttum (e-posta + deep link + PKCE) | ✅ |
| **Auth** | Profil düzenleme (ad, telefon) | ✅ |
| **Harita** | İstasyonların haritada gösterilmesi | ✅ |
| **Harita** | Kullanıcı konumunun gösterilmesi | ✅ |
| **Harita** | Konum izni, yenile (API’den veri) | ✅ |
| **İstasyon** | İstasyon listesi, detay, müsait bisiklet / boş slot | ✅ |
| **Kiralama** | QR ile bisiklet kirala (kamera + manuel giriş) | ✅ |
| **Kiralama** | Aktif kiralama ekranı, anlık süre/ücret | ✅ |
| **Kiralama** | Kiralama bitir (başka istasyona bırakma) | ✅ |
| **Kiralama** | Kiralama geçmişi | ✅ |
| **Cüzdan** | Bakiye görüntüleme, yükleme (top-up) | ✅ |
| **Cüzdan** | İşlem geçmişi | ✅ |
| **Profil** | Kullanıcı bilgisi, cüzdan özeti | ✅ |
| **Backend** | Veritabanı şeması (users, stations, bikes, rentals, transactions, app_settings) | ✅ |
| **Backend** | RPC’ler (auth, kiralama, bakiye, profil, istasyon sayıları) | ✅ |
| **Backend** | Seed data, trigger (auth → public.users) | ✅ |
| **Genel** | Türkçe arayüz, tema, splash (Lottie) | ✅ |

---

## ⏳ Planlanan / Eksik (README’ye Göre)

| Alan | Özellik | Durum |
|------|---------|--------|
| **Admin paneli** | Yönetim arayüzü | Planlanan |
| **IoT** | İstasyon/bisiklet sensörleri, cihaz yönetimi | Planlanan |
| **Backend** | Admin + IoT ile tam entegrasyon | Devam ediyor |

---

## Hangi Hafta Olduğunuzu Bulmak İçin

1. **PDF’i açın** (`IoT-Destekli-Paylasimli-Bisiklet-Sistemi.pdf`).
2. **Haftalık çizelge / Gantt / iş paketleri** bölümünü bulun (örn. “Hafta 1–2: Analiz”, “Hafta 3–4: Veritabanı”, “Hafta 5–6: Mobil uygulama”, “Hafta 7–8: Admin”, “Hafta 9–10: IoT / Test”).
3. **Yukarıdaki “Tamamlananlar”** listesini bu haftalara göre işaretleyin:
   - Örn. “Mobil uygulama temel akışı” Hafta 5–6’da ise ve sizde bitti ise → en az **Hafta 6** tamamlanmış demektir.
   - Admin ve IoT “Planlanan”da kaldığı için, planınızda admin/IoT haftaları henüz gelmemiş olabilir.

**Tahmini (genel bitirme projelerine göre):**  
Mobil uygulama (auth, harita, istasyon, kiralama, cüzdan, profil) ve backend (şema + RPC) bittiği için çoğu planda bu **orta–ileri haftalara** (örn. 5.–7. veya 6.–8. hafta) denk gelir. Kesin numara için PDF’teki hafta tanımlarınızı kullanmanız gerekir.

---

## PDF’teki Haftaları Paylaşırsanız

PDF’teki **hafta listesini** (veya ilgili sayfayı metin olarak) buraya yapıştırırsanız, “Şu anki duruma göre yaklaşık X. haftasınız” şeklinde doğrudan eşleştirme çıkarabilirim.

Örnek format:
- Hafta 1: …
- Hafta 2: …
- …

# Binelim istasyon kilidi — DENEYAP IDE

Bu proje **ESP32** kullandığından, **Deneyap Kart** ile de aynı Arduino API’leri kullanılır. Kaynak sketch repoda tek yerde durur:

`esp/station_lock/station_lock.ino`  
(+ aynı klasörde `config.h`, `secrets.h`)

DENEYAP IDE’den bu klasörü veya `.ino` dosyasını açmanız yeterli; ayrı bir “ESP özel” kod kopyasına gerek yok.

## 1. Board paketi ve IDE

1. [DENEYAP IDE](https://docs.deneyapkart.org/) veya Arduino IDE + [Deneyap kart paketi](https://github.com/deneyapkart/deneyapkart-arduino-core/blob/master/README.md) (Additional Board Manager URLs: `package_deneyapkart_index.json`).
2. **Araçlar → Kart →** elinizdeki modele göre **Deneyap Kart**, **Deneyap Kart 1A**, **Deneyap Mini** veya **Deneyap Mini v2** seçin. Hepsi bu çekirdekte **ESP32 / ESP32-S2** üzerinde çalıştığı için `WiFi` + `HTTPClient` aynıdır; yalnızca **GPIO numaraları** kart bazında değişir (aşağıda).
3. Doğru **COM port** ve gerekiyorsa yükleme hızını seçin.

## 2. Kütüphane

Arduino Library Manager’dan **ArduinoJson** (Benoit Blanchon, v6 veya v7 — sketch `StaticJsonDocument` kullanır) yükleyin.

## 3. Gizli ayarlar

`esp/station_lock/secrets_example.h` dosyasını `secrets.h` olarak kopyalayın; `WIFI_*`, `SUPABASE_*`, `STATION_ID`, `STATION_DEVICE_SECRET` değerlerini doldurun. **`secrets.h` repo’ya eklemeyin.**

## 4. Pinler (`config.h`)

Varsayılan `PIN_IN1` … `PIN_IN4` klasik **ESP32** GPIO değerleridir. **Deneyap Kart**’ta aynı rakamları kullanmaya devam edebilirsiniz; kart üzerindeki **D** etiketleri şöyledir:

| IN  | GPIO | Deneyap Kart (DYDK) D etiketi |
|-----|------|-------------------------------|
| IN1 | 18   | D6                            |
| IN2 | 19   | D5                            |
| IN3 | 21   | D4                            |
| IN4 | 22   | D1                            |

**Deneyap Mini / Mini v2 (ESP32-S2):** pin şeması farklıdır; örneğin D9→GPIO26, D11→18, D12→17 gibi. `config.h` içinde kullanacağınız dört çıkışı **sizin kartınızın** `pins_arduino.h` / teknik dokümana göre yazın. Boot / USB / dolu periphery pinlerinden kaçının.

Bağlantı ters çalışıyorsa `config.h` içindeki bobin sırası yorumundaki swap örneğini deneyin.

## 5. Wi‑Fi ve sunucu

- Ağınızın **2,4 GHz** olması gerekir (ESP32 için).
- Sketch, Supabase `station_poll_unlock` RPC’sine HTTPS ile POST atar; `SUPABASE_URL` ve `SUPABASE_ANON_KEY` Flutter’daki proje ile aynı olmalıdır.

## 6. Seri monitör

115200 baud. Komutlar: `SCAN`, `MOTORTEST`, `SPIN` (test). Detaylar `station_lock.ino` içindeki yorumlarda.

## 7. NFC iade (`station_nfc_return`) — `slot_not_found` hatasi

Deneyap sketch (`Kod-*.cpp`) su degerleri Supabase'e gonderir:

| Sketch | Veritabani |
|--------|------------|
| `STATION_ID` | `stations.id` |
| `SLOT_NUMBER` | `station_slots.slot_number` |
| `DEVICE_SECRET` | `station_slots.iot_device_id` |

**Her fiziksel slot icin** `station_slots` tablosunda bir satir olmali. Ornek (Ali Hocanin Odasi, slot 1):

```sql
-- lib/database/15_station_slots_setup.sql dosyasini SQL Editor'da calistirin
```

Firmware ornegi: `STATION_ID=11111111-...-1102`, `SLOT_NUMBER=1`, `DEVICE_SECRET=SLOT-MUS-002-01`

Bisiklet karti admin panelde **NFC UID** alanina yazilmali (ornek: `3A:D8:0B:16`).

## Özet

| Ne | Nerede |
|----|--------|
| Sketch | `esp/station_lock/station_lock.ino` |
| Motor / zamanlama | `esp/station_lock/config.h` |
| WiFi & Supabase & istasyon kimliği | `esp/station_lock/secrets.h` |

DENEYAP IDE’de **kartı Deneyap olarak seçip** bu dosyayı derleyip yüklemeniz yeterli; “ESP klasörü” yalnızca dizin adıdır, donanım olarak Deneyap Kart da ESP32’dir.

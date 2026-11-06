/**
 * Binelim — NFC Dock Istasyon Kilidi
 * Deneyap Kart | 28BYJ-48 + ULN2003 | RC522 NFC Okuyucu
 *
 * Her slot icin bir Deneyap kart:
 *   - Step motor: kilidi ac/kapa
 *   - RC522: bisiklet NFC etiketini oku
 *
 * Akis:
 *   Kiralama baslangici: Uygulama -> start_rental -> pending_unlock=true
 *                        Deneyap poll -> unlock:true -> motor ac
 *   Iade: Bisiklet slota konur -> RC522 NFC UID okur
 *         Deneyap -> station_nfc_return POST -> kiralama biter + lock:true -> motor kapa
 *
 * Kutuphane: ArduinoJson, MFRC522 (SPI)
 *
 * Seri komutlar (115200 baud):
 *   SCAN      — WiFi tarama
 *   MOTORTEST — bobin testi
 *   SPIN      — 1 tam tur
 *   LOCK      — kilitle yonune dondur
 *   UNLOCK    — ac yonune dondur (test)
 *   NFCTEST   — RC522 kart okuma testi (bekle ve oku)
 */

// ─────────────────────────────────────────────
//  KUTUPHANELER
// ─────────────────────────────────────────────
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <SPI.h>
#include <MFRC522.h>
#include <cstring>
#include <stdarg.h>

#if defined(ARDUINO_ARCH_ESP32)
  #include <esp_wifi.h>
#endif

// ─────────────────────────────────────────────
//  GIZLI BILGILER  ← kendi degerlerinizi yazin
// ─────────────────────────────────────────────
#define WIFI_SSID             "TurkTelekom_ZTB471_2.4GHz"
#define WIFI_PASSWORD         "Semihkalpsefa"

#define SUPABASE_URL          "https://uapcvukdrwwzrhpfwltv.supabase.co"
#define SUPABASE_ANON_KEY     "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVhcGN2dWtkcnd3enJocGZ3bHR2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI0ODQ3MDMsImV4cCI6MjA4ODA2MDcwM30.BRnisWulfNuLeuR52NZ4RE59a0kfGWXPIpZ9iWi356c"

/** Bu istasyonun UUID'si — Supabase stations.id */
#define STATION_ID            "11111111-1111-1111-1111-111111111102"

/** Bu slotun numarasi (1, 2, 3...) */
#define SLOT_NUMBER           1

/** station_slots.iot_device_id ile birebir ayni */
#define DEVICE_SECRET         "SLOT-MUS-002-01"

// ─────────────────────────────────────────────
//  STEP MOTOR PINLERI (Deneyap: D12 D13 D14 D15)
// ─────────────────────────────────────────────
#define PIN_IN1  D12
#define PIN_IN2  D13
#define PIN_IN3  D14
#define PIN_IN4  D15

// ─────────────────────────────────────────────
//  RC522 NFC PINLERI (SPI)
// ─────────────────────────────────────────────
#define RC522_SS_PIN   D8   // GPIO 21
#define RC522_RST_PIN  D4   // GPIO 26

// ─────────────────────────────────────────────
//  MOTOR AYARLARI
// ─────────────────────────────────────────────
#define MOTOR_USE_HALF_STEP   1
#define STEP_DELAY_FULL_MS   10
#define STEP_DELAY_HALF_MS    8

#define FULL_STEPS_PER_REV  2048
#define HALF_STEPS_PER_REV  2048

#define UNLOCK_REV_NUMERATOR    1
#define UNLOCK_REV_DENOMINATOR  2

#define STEPS_FOR_45_FULL  ((FULL_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)
#define STEPS_FOR_45_HALF  ((HALF_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)

#define SPIN_TEST_STEPS_FULL  FULL_STEPS_PER_REV
#define SPIN_TEST_STEPS_HALF  HALF_STEPS_PER_REV

#define UNLOCK_DIRECTION  ( 1)
#define LOCK_DIRECTION    (-1)

// ─────────────────────────────────────────────
//  SISTEM AYARLARI
// ─────────────────────────────────────────────
#define API_POLL_INTERVAL_MS     2000
#define NFC_CHECK_INTERVAL_MS     300
#define NFC_COOLDOWN_MS          5000
#define UNLOCK_DEBOUNCE_MS       4000
#define HTTP_TIMEOUT_MS         15000
#define WIFI_CONNECT_TIMEOUT_MS 45000
#define WIFI_DNS_TEST_HOST      "uapcvukdrwwzrhpfwltv.supabase.co"

#define MOTOR_BOOT_COIL_TEST    1
#define MOTOR_BOOT_TEST_HOLD_MS 200

#define DEMO_MODE               0

// ─────────────────────────────────────────────
//  GLOBAL NESNELER
// ─────────────────────────────────────────────
MFRC522 mfrc522(RC522_SS_PIN, RC522_RST_PIN);

static const uint8_t kPins[4] = { PIN_IN1, PIN_IN2, PIN_IN3, PIN_IN4 };

static const uint8_t HALF_STEP_SEQ[8][4] = {
  {1,0,0,0},{1,1,0,0},{0,1,0,0},{0,1,1,0},
  {0,0,1,0},{0,0,1,1},{0,0,0,1},{1,0,0,1},
};

static const uint8_t FULL_STEP_SEQ[4][4] = {
  {1,1,0,0},{0,1,1,0},{0,0,1,1},{1,0,0,1},
};

static int8_t g_halfPhase = 0;
static int8_t g_fullPhase = 0;

// ─────────────────────────────────────────────
//  SERI LOG (115200 baud — DENEYAP Seri Monitör)
// ─────────────────────────────────────────────
static void logEvent(const char* tag, const char* msg) {
  Serial.printf("[%lu ms] [%s] %s\n", millis(), tag, msg);
}

static void logEvent(const char* tag, const String& msg) {
  Serial.printf("[%lu ms] [%s] %s\n", millis(), tag, msg.c_str());
}

static void logEventf(const char* tag, const char* fmt, ...) {
  char buf[160];
  va_list args;
  va_start(args, fmt);
  vsnprintf(buf, sizeof(buf), fmt, args);
  va_end(args);
  Serial.printf("[%lu ms] [%s] %s\n", millis(), tag, buf);
}

// ─────────────────────────────────────────────
//  MOTOR YARDIMCI
// ─────────────────────────────────────────────
static void motorResetPhases() { g_halfPhase = 0; g_fullPhase = 0; }

static void motorApplyPattern(const uint8_t pat[4]) {
  for (uint8_t i = 0; i < 4; i++) digitalWrite(kPins[i], pat[i]);
}

static void motorOff() {
  for (uint8_t i = 0; i < 4; i++) digitalWrite(kPins[i], LOW);
}

static void motorCoilLedTest() {
  Serial.println(F("[Motor] Bobin testi: IN1->IN2->IN3->IN4"));
  const uint8_t wave[4][4] = {{1,0,0,0},{0,1,0,0},{0,0,1,0},{0,0,0,1}};
  for (int r = 0; r < 2; r++) {
    for (int i = 0; i < 4; i++) {
      motorApplyPattern(wave[i]);
      delay(MOTOR_BOOT_TEST_HOLD_MS);
    }
  }
  motorOff();
  Serial.println(F("[Motor] Bobin testi bitti."));
}

static void stepMotorHalf(int8_t dir) {
  if (dir != 1 && dir != -1) return;
  g_halfPhase = (int8_t)(((g_halfPhase + dir) % 8 + 8) % 8);
  motorApplyPattern(HALF_STEP_SEQ[g_halfPhase]);
  delay(STEP_DELAY_HALF_MS);
}

static void stepMotorFull(int8_t dir) {
  if (dir != 1 && dir != -1) return;
  g_fullPhase = (int8_t)(((g_fullPhase + dir) % 4 + 4) % 4);
  motorApplyPattern(FULL_STEP_SEQ[g_fullPhase]);
  delay(STEP_DELAY_FULL_MS);
}

static void rotateDegrees45(int8_t dir) {
#if MOTOR_USE_HALF_STEP
  for (uint32_t i = 0; i < (uint32_t)STEPS_FOR_45_HALF; i++) {
    stepMotorHalf(dir);
    if ((i & 31u) == 0u) yield();
  }
#else
  for (uint32_t i = 0; i < (uint32_t)STEPS_FOR_45_FULL; i++) {
    stepMotorFull(dir);
    if ((i & 31u) == 0u) yield();
  }
#endif
}

static void motorSpinTest() {
  Serial.println(F("[Motor] SPIN — 1 tam tur..."));
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  for (uint32_t i = 0; i < (uint32_t)SPIN_TEST_STEPS_HALF; i++) {
    stepMotorHalf(1);
    if ((i & 31u) == 0u) yield();
  }
#else
  for (uint32_t i = 0; i < (uint32_t)SPIN_TEST_STEPS_FULL; i++) {
    stepMotorFull(1);
    if ((i & 31u) == 0u) yield();
  }
#endif
  motorOff();
  Serial.println(F("[Motor] SPIN bitti."));
}

static void performUnlockSequence() {
  motorResetPhases();
  logEvent("KILIT", "Kilit ACILIYOR (unlock)...");
  rotateDegrees45(UNLOCK_DIRECTION);
  motorOff();
  logEvent("KILIT", "Kilit ACILDI — bisiklet cekilebilir.");
}

static void performLockSequence() {
  motorResetPhases();
  logEvent("KILIT", "Kilit KAPANIYOR (lock)...");
  rotateDegrees45(LOCK_DIRECTION);
  motorOff();
  logEvent("KILIT", "Kilit KAPANDI.");
}

// ─────────────────────────────────────────────
//  NFC YARDIMCI
// ─────────────────────────────────────────────
static String uidToHexString(byte *uid, byte size) {
  String s = "";
  for (byte i = 0; i < size; i++) {
    if (i > 0) s += ":";
    if (uid[i] < 0x10) s += "0";
    s += String(uid[i], HEX);
  }
  s.toUpperCase();
  return s;
}

// ─────────────────────────────────────────────
//  WiFi
// ─────────────────────────────────────────────
static const char* wifiStatusMessage(wl_status_t s) {
  switch (s) {
    case WL_IDLE_STATUS:     return "Beklemede";
    case WL_NO_SSID_AVAIL:   return "SSID bulunamadi";
    case WL_SCAN_COMPLETED:  return "Tarama bitti";
    case WL_CONNECTED:       return "Bagli";
    case WL_CONNECT_FAILED:  return "Baglanti basarisiz";
    case WL_CONNECTION_LOST: return "Baglanti koptu";
    case WL_DISCONNECTED:    return "Kopuk";
    default:                 return "Bilinmeyen";
  }
}

#if defined(ARDUINO_ARCH_ESP32)
static void wifiApplyStationOptions() {
  WiFi.setHostname("binelim-slot");
  WiFi.setAutoReconnect(true);
#if defined(WIFI_POWER_19_5dBm)
  WiFi.setTxPower(WIFI_POWER_19_5dBm);
#endif
  wifi_country_t co = {};
  co.cc[0] = 'T'; co.cc[1] = 'R'; co.cc[2] = 0;
  co.schan = 1; co.nchan = 13;
  co.policy = WIFI_COUNTRY_POLICY_AUTO;
  esp_wifi_set_country(&co);
}
#else
static void wifiApplyStationOptions() {}
#endif

static void wifiPrintScanAndHint() {
  Serial.println(F("\n[WiFi] Taraniyor..."));
  WiFi.mode(WIFI_STA);
  int n = WiFi.scanNetworks(false, true);
  Serial.printf("[WiFi] Gorunen ag: %d\n", n);
  String want = String(WIFI_SSID);
  bool found = false;
  for (int i = 0; i < n; i++) {
    String ssid = WiFi.SSID(i);
    if (ssid == want) found = true;
    Serial.printf("  [%2d] %-32s  ch:%2d  RSSI:%4d\n",
                  i+1, ssid.c_str(), WiFi.channel(i), WiFi.RSSI(i));
  }
  if (!found && n > 0)
    Serial.printf("[WiFi] SSID listede YOK: \"%s\"\n", WIFI_SSID);
  WiFi.scanDelete();
}

static bool wifiConnectBlocking(uint32_t timeoutMs, bool printDots, bool scanOnFail) {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  wifiApplyStationOptions();
  WiFi.disconnect(true);
  delay(150);
  Serial.printf("[WiFi] SSID: \"%s\"\n", WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  unsigned long t0 = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < timeoutMs) {
    delay(400);
    if (printDots) Serial.print('.');
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("\n[WiFi] IP: %s  RSSI: %d dBm\n",
                  WiFi.localIP().toString().c_str(), WiFi.RSSI());
    return true;
  }
  Serial.printf("\n[WiFi] Zaman asimi: %s\n", wifiStatusMessage(WiFi.status()));
  if (scanOnFail) wifiPrintScanAndHint();
  return false;
}

static bool ensureWifi(String& errOut) {
  if (WiFi.status() == WL_CONNECTED) return true;
  if (wifiConnectBlocking(25000, false, false)) return true;
  errOut = String("WiFi: ") + wifiStatusMessage(WiFi.status());
  return false;
}

// ─────────────────────────────────────────────
//  API: SLOT POLL (unlock/lock bayragi)
// ─────────────────────────────────────────────
static bool apiSlotPoll(bool& unlockOut, bool& lockOut, String& errOut) {
  unlockOut = false;
  lockOut = false;
  if (!ensureWifi(errOut)) return false;

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(SUPABASE_URL) + "/rest/v1/rpc/station_slot_poll";
  if (!http.begin(client, url)) { errOut = "HTTP begin failed"; return false; }

  http.addHeader("Content-Type",  "application/json");
  http.addHeader("apikey",        SUPABASE_ANON_KEY);
  http.addHeader("Authorization", String("Bearer ") + SUPABASE_ANON_KEY);
  http.setTimeout(HTTP_TIMEOUT_MS);

  StaticJsonDocument<384> req;
  req["p_station_id"]    = STATION_ID;
  req["p_slot_number"]   = SLOT_NUMBER;
  req["p_device_secret"] = DEVICE_SECRET;
  String body;
  serializeJson(req, body);

  int code = http.POST(body);
  String payload = http.getString();
  http.end();

  if (code != 200) { errOut = "HTTP " + String(code) + " " + payload; return false; }

  StaticJsonDocument<256> res;
  DeserializationError e = deserializeJson(res, payload);
  if (e) { errOut = String("JSON: ") + e.c_str(); return false; }

  unlockOut = res["unlock"].as<bool>();
  lockOut   = res["lock"].as<bool>();
  return true;
}

// ─────────────────────────────────────────────
//  API: NFC RETURN (bisiklet iade)
// ─────────────────────────────────────────────
static bool apiNfcReturn(const String& nfcUid, bool& lockOut, String& errOut) {
  lockOut = false;
  if (!ensureWifi(errOut)) return false;

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(SUPABASE_URL) + "/rest/v1/rpc/station_nfc_return";
  if (!http.begin(client, url)) { errOut = "HTTP begin failed"; return false; }

  http.addHeader("Content-Type",  "application/json");
  http.addHeader("apikey",        SUPABASE_ANON_KEY);
  http.addHeader("Authorization", String("Bearer ") + SUPABASE_ANON_KEY);
  http.setTimeout(HTTP_TIMEOUT_MS);

  StaticJsonDocument<384> req;
  req["p_station_id"]    = STATION_ID;
  req["p_slot_number"]   = SLOT_NUMBER;
  req["p_device_secret"] = DEVICE_SECRET;
  req["p_nfc_uid"]       = nfcUid;
  String body;
  serializeJson(req, body);

  int code = http.POST(body);
  String payload = http.getString();
  http.end();

  if (code != 200) { errOut = "HTTP " + String(code) + " " + payload; return false; }

  StaticJsonDocument<512> res;
  DeserializationError e = deserializeJson(res, payload);
  if (e) { errOut = String("JSON: ") + e.c_str(); return false; }

  bool success = res["success"].as<bool>();
  if (!success) {
    const char* error = res["error"] | "unknown";
    errOut = String("API: ") + error;
    return false;
  }

  lockOut = res["lock"].as<bool>();

  bool rentalEnded = res["rental_ended"] | false;
  bool alreadyParked = res["already_parked"] | false;
  if (rentalEnded) {
    float price = res["total_price"] | 0.0f;
    int minutes = res["minutes"] | 0;
    logEventf("NFC", "Sunucu: kiralama bitti — %d dk, %.2f TL", minutes, price);
  } else if (alreadyParked) {
    logEvent("NFC", "Sunucu: bisiklet zaten bu slotta — kilit hareketi yok.");
  } else {
    logEvent("NFC", "Sunucu: bisiklet park edildi (aktif kiralama yoktu).");
  }

  return true;
}

// ─────────────────────────────────────────────
//  DEBOUNCE
// ─────────────────────────────────────────────
static unsigned long g_lastMotorMs     = 0;
static unsigned long g_lastPollErrMs   = 0;
static unsigned long g_lastNfcMs       = 0;
static String        g_lastNfcUid      = "";

static bool motorDebounceOk() {
  if (g_lastMotorMs == 0) return true;
  return (millis() - g_lastMotorMs >= UNLOCK_DEBOUNCE_MS);
}

static bool nfcCooldownOk(const String& uid) {
  if (uid == g_lastNfcUid && millis() - g_lastNfcMs < NFC_COOLDOWN_MS) return false;
  return true;
}

// ─────────────────────────────────────────────
//  SETUP
// ─────────────────────────────────────────────
void setup() {
  Serial.begin(115200);
  delay(200);

  Serial.println(F("=== Binelim NFC Dock Istasyon Kilidi ==="));
  Serial.println(F("Seri Monitör: 115200 baud"));
  logEventf("Config", "STATION_ID=%s", STATION_ID);
  logEventf("Config", "SLOT_NUMBER=%d", SLOT_NUMBER);
  logEventf("Config", "DEVICE_SECRET=%s", DEVICE_SECRET);
  Serial.println();

  // Motor pinleri
  for (uint8_t i = 0; i < 4; i++) pinMode(kPins[i], OUTPUT);
  motorOff();

#if MOTOR_BOOT_COIL_TEST
  motorCoilLedTest();
#endif

  // RC522 baslat
  SPI.begin();
  mfrc522.PCD_Init();
  delay(50);
  byte v = mfrc522.PCD_ReadRegister(MFRC522::VersionReg);
  if (v == 0x00 || v == 0xFF) {
    Serial.println(F("[NFC] RC522 BULUNAMADI! SPI kablo baglantilarini kontrol edin."));
  } else {
    Serial.printf("[NFC] RC522 OK (versiyon: 0x%02X)\n", v);
  }

  // WiFi
#if !DEMO_MODE
  Serial.println(F("\n=== WiFi (yalnizca 2.4 GHz) ==="));
  if (!wifiConnectBlocking(WIFI_CONNECT_TIMEOUT_MS, true, true))
    Serial.println(F("[WiFi] Baslangicta baglananamadi; dongu icinde denenecek."));
  Serial.println(F("\nSeri: SCAN | MOTORTEST | SPIN | LOCK | UNLOCK | NFCTEST"));
#else
  Serial.println(F("DEMO_MODE: Seri UNLOCK/LOCK/NFCTEST ile test"));
#endif
}

// ─────────────────────────────────────────────
//  LOOP
// ─────────────────────────────────────────────
static unsigned long g_lastPollMs     = 0;
static unsigned long g_lastNfcCheckMs = 0;
static unsigned long g_lastHintMs     = 0;

void loop() {
  // --- Seri komutlar ---
  while (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim(); cmd.replace("\r","");
    if (cmd.length() == 0) continue;
    cmd.toUpperCase();

    if (cmd == "SCAN")                             wifiPrintScanAndHint();
    if (cmd == "MOTORTEST" || cmd == "LEDTEST")    motorCoilLedTest();
    if (cmd == "SPIN")                             motorSpinTest();
    if (cmd == "LOCK" || cmd == "KILIT") {
      logEvent("TEST", "Manuel LOCK komutu");
      performLockSequence();
    }
    if (cmd == "UNLOCK") {
      logEvent("TEST", "Manuel UNLOCK komutu");
      performUnlockSequence();
    }
    if (cmd == "NFCTEST") {
      logEvent("NFC", "Kart okuma bekleniyor (5 sn)...");
      unsigned long t0 = millis();
      bool read = false;
      while (millis() - t0 < 5000) {
        if (mfrc522.PICC_IsNewCardPresent() && mfrc522.PICC_ReadCardSerial()) {
          String uid = uidToHexString(mfrc522.uid.uidByte, mfrc522.uid.size);
          logEventf("NFC", "UID okundu: %s (byte: %d)", uid.c_str(), mfrc522.uid.size);
          mfrc522.PICC_HaltA();
          mfrc522.PCD_StopCrypto1();
          read = true;
          break;
        }
        delay(100);
      }
      if (!read) logEvent("NFC", "5 sn icinde kart okunamadi.");
    }
  }

#if DEMO_MODE
  return;
#endif

  unsigned long now = millis();

  // --- NFC OKUMA (her 300ms kontrol) ---
  if (now - g_lastNfcCheckMs >= NFC_CHECK_INTERVAL_MS) {
    g_lastNfcCheckMs = now;

    if (mfrc522.PICC_IsNewCardPresent() && mfrc522.PICC_ReadCardSerial()) {
      String uid = uidToHexString(mfrc522.uid.uidByte, mfrc522.uid.size);
      mfrc522.PICC_HaltA();
      mfrc522.PCD_StopCrypto1();

      Serial.println(F("----------------------------------------"));
      logEventf("NFC", "UID okundu: %s (slot %d)", uid.c_str(), SLOT_NUMBER);
      Serial.println(F("----------------------------------------"));

      if (nfcCooldownOk(uid)) {
        g_lastNfcUid = uid;
        g_lastNfcMs = now;

        logEventf("NFC", "Supabase'e gonderiliyor (station_nfc_return)...");
        String err;
        bool shouldLock = false;
        if (apiNfcReturn(uid, shouldLock, err)) {
          if (shouldLock) {
            logEvent("NFC", "Sunucu: iade kabul edildi — kilit kapatilacak.");
            logEvent("KILIT", "Bisiklet birakildi — kilit kapatiliyor.");
            performLockSequence();
            g_lastMotorMs = millis();
          } else {
            logEvent("NFC", "Sunucu: OK — kilit zaten kapali / hareket gerekmiyor.");
          }
        } else {
          logEventf("NFC", "HATA — UID=%s | %s", uid.c_str(), err.c_str());
        }
      } else {
        logEventf("NFC", "Cooldown — UID=%s tekrar okundu, atlaniyor.", uid.c_str());
      }
    }
  }

  // --- API POLL (unlock/lock bayragi) ---
  if (now - g_lastPollMs >= API_POLL_INTERVAL_MS) {
    g_lastPollMs = now;

    bool unlock = false, lock = false;
    String err;
    if (!apiSlotPoll(unlock, lock, err)) {
      if (now - g_lastPollErrMs > 30000) {
        logEventf("Poll", "HATA: %s", err.c_str());
        g_lastPollErrMs = now;
      }
      return;
    }

    if (!unlock && !lock) {
      if (now - g_lastHintMs > 60000) {
        logEvent("Poll", "Kuyruk bos (unlock=false, lock=false).");
        g_lastHintMs = now;
      }
      return;
    }

    if (!motorDebounceOk()) {
      logEvent("Poll", "Debounce — motor komutu atlandi.");
      return;
    }

    if (unlock) {
      logEvent("Poll", "unlock=true — kiralama basladi, kilit aciliyor.");
      performUnlockSequence();
      g_lastMotorMs = millis();
    } else if (lock) {
      logEvent("Poll", "lock=true — kilit kapatiliyor.");
      performLockSequence();
      g_lastMotorMs = millis();
    }
  }
}

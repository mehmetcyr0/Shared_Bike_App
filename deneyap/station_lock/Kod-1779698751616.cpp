/**
 * Binelim — istasyon kilidi
 * Deneyap Kart  |  28BYJ-48 + ULN2003  |  Pinler: D12 D13 D14 D15
 *
 * Kiralama başlangıcı : station_queue_unlock -> poll unlock:true  -> motor aç  (UNLOCK_DIRECTION)
 * İade / bitiş         : station_queue_lock  -> poll lock:true    -> motor kapat (LOCK_DIRECTION)
 *
 * Kütüphane: ArduinoJson  (Araçlar > Kütüphane Yöneticisi)
 *
 * Seri komutlar (115200 baud):
 *   SCAN      — çevredeki WiFi ağlarını listeler
 *   MOTORTEST — bobin / LED testi
 *   SPIN      — 1 tam tur (API gerektirmez)
 *   LOCK      — kilitle yönüne döndür
 */

// ─────────────────────────────────────────────
//  KÜTÜPHANELEar
// ─────────────────────────────────────────────
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <cstring>

#if defined(ARDUINO_ARCH_ESP32)
  #include <esp_wifi.h>
#endif

// ─────────────────────────────────────────────
//  GİZLİ BİLGİLER  ← kendi değerlerinizi yazın
// ─────────────────────────────────────────────
#define WIFI_SSID           "TurkTelekom_ZTB471_2.4GHz"
#define WIFI_PASSWORD       "Semihkalpsefa"


#define SUPABASE_URL        "https://uapcvukdrwwzrhpfwltv.supabase.co"
#define SUPABASE_ANON_KEY   "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVhcGN2dWtkcnd3enJocGZ3bHR2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI0ODQ3MDMsImV4cCI6MjA4ODA2MDcwM30.BRnisWulfNuLeuR52NZ4RE59a0kfGWXPIpZ9iWi356c"

/** Bu istasyonun UUID'si — Supabase stations.id */
#define STATION_ID          "11111111-1111-1111-1111-111111111102"

/** stations.iot_device_id ile birebir aynı */
#define STATION_DEVICE_SECRET "IOT-MUS-002"

// ─────────────────────────────────────────────
//  PIN TANIMI  (Deneyap Kart: D12 D13 D14 D15)
// ─────────────────────────────────────────────
#define PIN_IN1  D12
#define PIN_IN2  D13
#define PIN_IN3  D14
#define PIN_IN4  D15

// ─────────────────────────────────────────────
//  MOTOR AYARLARI
// ─────────────────────────────────────────────

// 1 = HALF STEP (28BYJ-48 için daha stabil)
#define MOTOR_USE_HALF_STEP   1

#define STEP_DELAY_FULL_MS   10
#define STEP_DELAY_HALF_MS    8

#define FULL_STEPS_PER_REV  2048
#define HALF_STEPS_PER_REV  2048

// Kilit açma/kapama miktarı: 1/2 = yarım tur
#define UNLOCK_REV_NUMERATOR    1
#define UNLOCK_REV_DENOMINATOR  2

#define STEPS_FOR_45_FULL  ((FULL_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)
#define STEPS_FOR_45_HALF  ((HALF_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)

#define SPIN_TEST_STEPS_FULL  FULL_STEPS_PER_REV
#define SPIN_TEST_STEPS_HALF  HALF_STEPS_PER_REV

#define UNLOCK_DIRECTION  ( 1)
#define LOCK_DIRECTION    (-1)

// ─────────────────────────────────────────────
//  SİSTEM AYARLARI
// ─────────────────────────────────────────────
#define API_POLL_INTERVAL_MS     1500
#define UNLOCK_DEBOUNCE_MS       4000
#define HTTP_TIMEOUT_MS         15000
#define WIFI_CONNECT_TIMEOUT_MS 45000
#define WIFI_DNS_TEST_HOST      "uapcvukdrwwzrhpfwltv.supabase.co"

// Açılışta bobin testi (0 = kapat)
#define MOTOR_BOOT_COIL_TEST   1
#define MOTOR_BOOT_TEST_HOLD_MS 200

// Demo mod: 0 = API modu, 1 = Seri "UNLOCK" komutu ile test
#define DEMO_MODE_UNLOCK       0

// Otomatik kilitleme: 0 = kapalı
#define AUTO_RELATCH_AFTER_MS  0

// ─────────────────────────────────────────────
//  STEP SEKANS TABLOLARI
// ─────────────────────────────────────────────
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
//  MOTOR YARDIMCI FONKSİYONLAR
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
  const uint8_t wave[4][4] = {
    {1,0,0,0},{0,1,0,0},{0,0,1,0},{0,0,0,1}
  };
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

// ─────────────────────────────────────────────
//  KİLİT SEKANS
// ─────────────────────────────────────────────
static void performUnlockSequence() {
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  const uint32_t nSteps  = STEPS_FOR_45_HALF;
  const uint32_t msPerStep = STEP_DELAY_HALF_MS;
#else
  const uint32_t nSteps  = STEPS_FOR_45_FULL;
  const uint32_t msPerStep = STEP_DELAY_FULL_MS;
#endif
  Serial.printf("[Kilit] Açılıyor — ~%lu ms, %lu adım\n",
                (unsigned long)(nSteps * msPerStep), (unsigned long)nSteps);
  rotateDegrees45(UNLOCK_DIRECTION);
  motorOff();

#if AUTO_RELATCH_AFTER_MS > 0
  Serial.printf("[Kilit] %lu ms sonra relatch\n", (unsigned long)AUTO_RELATCH_AFTER_MS);
  delay(AUTO_RELATCH_AFTER_MS);
  Serial.println(F("[Kilit] Relatch..."));
  rotateDegrees45(LOCK_DIRECTION);
  motorOff();
#endif
}

static void performLockSequence() {
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  const uint32_t nSteps  = STEPS_FOR_45_HALF;
  const uint32_t msPerStep = STEP_DELAY_HALF_MS;
#else
  const uint32_t nSteps  = STEPS_FOR_45_FULL;
  const uint32_t msPerStep = STEP_DELAY_FULL_MS;
#endif
  Serial.printf("[Kilit] Kapanıyor — ~%lu ms, %lu adım\n",
                (unsigned long)(nSteps * msPerStep), (unsigned long)nSteps);
  rotateDegrees45(LOCK_DIRECTION);
  motorOff();
}

// ─────────────────────────────────────────────
//  WiFi
// ─────────────────────────────────────────────
static const char* wifiStatusMessage(wl_status_t s) {
  switch (s) {
    case WL_IDLE_STATUS:    return "Beklemede";
    case WL_NO_SSID_AVAIL:  return "SSID bulunamadı (yanlış isim / sadece 5 GHz?)";
    case WL_SCAN_COMPLETED: return "Tarama bitti";
    case WL_CONNECTED:      return "Bağlı";
    case WL_CONNECT_FAILED: return "Bağlantı başarısız (şifre/router)";
    case WL_CONNECTION_LOST:return "Bağlantı koptu";
    case WL_DISCONNECTED:   return "Kopuk";
    default:                return "Bilinmeyen durum";
  }
}

#if defined(ARDUINO_ARCH_ESP32)
static void wifiApplyStationOptions() {
  WiFi.setHostname("binelim-station");
  WiFi.setAutoReconnect(true);
#if defined(WIFI_POWER_19_5dBm)
  WiFi.setTxPower(WIFI_POWER_19_5dBm);
#endif
  wifi_country_t co = {};
  co.cc[0] = 'T'; co.cc[1] = 'R'; co.cc[2] = 0;
  co.schan = 1; co.nchan = 13;
  co.policy = WIFI_COUNTRY_POLICY_AUTO;
  esp_err_t er = esp_wifi_set_country(&co);
  if (er != ESP_OK) Serial.printf("[WiFi] esp_wifi_set_country hata: %d\n", (int)er);
}
#else
static void wifiApplyStationOptions() {}
#endif

static void wifiPrintScanAndHint() {
  Serial.println(F("\n[WiFi] Taranıyor..."));
  WiFi.mode(WIFI_STA);
  int n = WiFi.scanNetworks(false, true);
  Serial.printf("[WiFi] Görünen ağ: %d\n", n);
  String want = String(WIFI_SSID);
  bool found = false;
  for (int i = 0; i < n; i++) {
    String ssid = WiFi.SSID(i);
    if (ssid == want) found = true;
    Serial.printf("  [%2d] %-32s  ch:%2d  RSSI:%4d\n",
                  i+1, ssid.c_str(), WiFi.channel(i), WiFi.RSSI(i));
  }
  if (n <= 0)
    Serial.println(F("[WiFi] Hiç ağ yok — anten, güç, mesafe."));
  else if (!found)
    Serial.printf("[WiFi] SSID listede YOK: \"%s\"\n", WIFI_SSID);
  else
    Serial.println(F("[WiFi] SSID var ama bağlanamıyor — şifre, WPA2/WPA3, MAC filtresi."));
  WiFi.scanDelete();
}

static void wifiPrintDnsTest() {
  IPAddress ip;
  if (WiFi.hostByName(WIFI_DNS_TEST_HOST, ip))
    Serial.printf("[Net] DNS OK: %s -> %s\n", WIFI_DNS_TEST_HOST, ip.toString().c_str());
  else
    Serial.println(F("[Net] DNS çözülemedi — internet/DNS engelli olabilir."));
}

static bool wifiConnectBlocking(uint32_t timeoutMs, bool printDots, bool scanOnFail) {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  wifiApplyStationOptions();
  WiFi.disconnect(true);
  delay(150);
  Serial.printf("[WiFi] SSID: \"%s\" (şifre uzunluğu: %u)\n",
                WIFI_SSID, (unsigned)strlen(WIFI_PASSWORD));
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  unsigned long t0 = millis();
  wl_status_t last = WL_IDLE_STATUS;
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < timeoutMs) {
    delay(400);
    if (printDots) Serial.print('.');
    wl_status_t st = WiFi.status();
    if (st != last) {
      last = st;
      Serial.printf("\n[WiFi] Durum: %s (%d)\n", wifiStatusMessage(st), (int)st);
    }
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("\n[WiFi] IP: %s  Gateway: %s  RSSI: %d dBm\n",
                  WiFi.localIP().toString().c_str(),
                  WiFi.gatewayIP().toString().c_str(), WiFi.RSSI());
    wifiPrintDnsTest();
    return true;
  }
  Serial.printf("\n[WiFi] Zaman aşımı: %s (%d)\n",
                wifiStatusMessage(WiFi.status()), (int)WiFi.status());
  if (scanOnFail) {
    wifiPrintScanAndHint();
    Serial.println(F("[WiFi] İpucu: Telefon kişisel erişim noktası (2.4 GHz) ile deneyin."));
  }
  return false;
}

static bool ensureWifi(String& errOut) {
  if (WiFi.status() == WL_CONNECTED) return true;
  if (wifiConnectBlocking(25000, false, false)) return true;
  errOut = String("WiFi: ") + wifiStatusMessage(WiFi.status());
  return false;
}

// ─────────────────────────────────────────────
//  API POLL
// ─────────────────────────────────────────────
static bool pollMotorActionsFromApi(bool& unlockOut, bool& lockOut, String& errOut) {
  unlockOut = false; lockOut = false;
  if (!ensureWifi(errOut)) return false;

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(SUPABASE_URL) + "/rest/v1/rpc/station_poll_unlock";
  if (!http.begin(client, url)) { errOut = "HTTP begin failed"; return false; }

  http.addHeader("Content-Type",  "application/json");
  http.addHeader("apikey",        SUPABASE_ANON_KEY);
  http.addHeader("Authorization", String("Bearer ") + SUPABASE_ANON_KEY);
  http.setTimeout(HTTP_TIMEOUT_MS);

  StaticJsonDocument<384> req;
  req["p_station_id"]     = STATION_ID;
  req["p_device_secret"]  = STATION_DEVICE_SECRET;
  String body;
  serializeJson(req, body);

  int code = http.POST(body);
  String payload = http.getString();
  http.end();

  if (code != 200) { errOut = "HTTP " + String(code) + " " + payload; return false; }

  StaticJsonDocument<160> res;
  DeserializationError e = deserializeJson(res, payload);
  if (e) { errOut = String("JSON: ") + e.c_str(); return false; }

  unlockOut = res["unlock"].as<bool>();
  lockOut   = res["lock"].as<bool>();
  return true;
}

// ─────────────────────────────────────────────
//  DEBOUNCE
// ─────────────────────────────────────────────
static unsigned long g_lastUnlockMs      = 0;
static unsigned long g_lastPollErrLogMs  = 0;

static bool debounceOk() {
  if (g_lastUnlockMs == 0) return true;
  return (millis() - g_lastUnlockMs >= UNLOCK_DEBOUNCE_MS);
}
static void markUnlockDone() { g_lastUnlockMs = millis(); }

// ─────────────────────────────────────────────
//  SETUP
// ─────────────────────────────────────────────
void setup() {
  Serial.begin(115200);
  delay(200);

  Serial.println(F("=== Binelim İstasyon Kilidi ==="));
  Serial.println(F("[Motor] ULN2003 VMOT/+5V pinine harici 5V DC bağlayın."));
  Serial.println(F("[Motor] Tüm GND'ler ortak olmalı."));
  Serial.printf("[Motor] GPIO IN1..IN4 = D12 D13 D14 D15\n");

#if MOTOR_USE_HALF_STEP
  Serial.printf("[Motor] Yarım adım: %u adım, delay=%d ms\n",
                (unsigned)STEPS_FOR_45_HALF, STEP_DELAY_HALF_MS);
#else
  Serial.printf("[Motor] Tam adım: %u adım, delay=%d ms\n",
                (unsigned)STEPS_FOR_45_FULL, STEP_DELAY_FULL_MS);
#endif

  for (uint8_t i = 0; i < 4; i++) pinMode(kPins[i], OUTPUT);
  motorOff();

#if MOTOR_BOOT_COIL_TEST
  motorCoilLedTest();
#endif

#if !DEMO_MODE_UNLOCK
  Serial.println(F("\n=== WiFi (yalnızca 2.4 GHz) ==="));
  if (!wifiConnectBlocking(WIFI_CONNECT_TIMEOUT_MS, true, true))
    Serial.println(F("[WiFi] Başlangıçta bağlanamadı; döngü içinde yeniden denenecek."));
  Serial.println(F("API poll: station_poll_unlock"));
  Serial.println(F("Seri: SCAN | MOTORTEST | SPIN | LOCK"));
  Serial.printf("[Config] STATION_ID: %s\n", STATION_ID);
#else
  Serial.println(F("DEMO_MODE_UNLOCK: Seri UNLOCK / LOCK ile test"));
#endif
}

// ─────────────────────────────────────────────
//  LOOP
// ─────────────────────────────────────────────
static unsigned long g_lastPollMs            = 0;
static unsigned long g_lastUnlockFalseHintMs = 0;

void loop() {
  // Seri komutlar
  while (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim(); cmd.replace("\r","");
    if (cmd.length() == 0) continue;
    cmd.toUpperCase();

    if (cmd == "SCAN")                        wifiPrintScanAndHint();
    if (cmd == "MOTORTEST" || cmd == "LEDTEST") motorCoilLedTest();
    if (cmd == "SPIN")                        motorSpinTest();
    if (cmd == "RELATCH" || cmd == "LOCK" || cmd == "KILIT") {
      Serial.println(F("[Test] LOCK (bırak yönü)"));
      rotateDegrees45(LOCK_DIRECTION);
      motorOff();
    }
#if DEMO_MODE_UNLOCK
    if (cmd == "UNLOCK") {
      Serial.println(F("[Test] UNLOCK (kirala yönü)"));
      performUnlockSequence();
    }
#endif
  }

#if DEMO_MODE_UNLOCK
  return;
#else
  unsigned long now = millis();
  if (now - g_lastPollMs < API_POLL_INTERVAL_MS) return;
  g_lastPollMs = now;

  bool unlock = false, lock = false;
  String err;
  if (!pollMotorActionsFromApi(unlock, lock, err)) {
    if (now - g_lastPollErrLogMs > 30000) {
      Serial.println(String("[Poll] ") + err);
      g_lastPollErrLogMs = now;
    }
    return;
  }

  if (!unlock && !lock) {
    if (now - g_lastUnlockFalseHintMs > 45000) {
      Serial.println(F("[Poll] unlock=false lock=false — Kuyruk boş veya STATION_ID/SECRET yanlış."));
      g_lastUnlockFalseHintMs = now;
    }
    return;
  }

  if (!debounceOk()) { Serial.println(F("[Poll] Debounce")); return; }

  if (unlock) {
    Serial.println(F("[API] Kilit açılıyor"));
    performUnlockSequence();
    markUnlockDone();
  } else if (lock) {
    Serial.println(F("[API] Kilit kapanıyor"));
    performLockSequence();
    markUnlockDone();
  }
#endif
}

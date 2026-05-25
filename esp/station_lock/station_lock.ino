/**
 * Binelim — istasyon kilidi (ESP32 / Deneyap Kart, step motor IN1–IN4)
 *
 * Deneyap IDE: repoda `deneyap/station_lock/README.md` — ayni sketch, kart olarak
 * "Deneyap Kart" secilir; WiFi/HTTPClient ESP32 API ile calisir.
 *
 * Kiralama baslangici: `station_queue_unlock` -> poll `unlock:true` -> motor ac (UNLOCK_DIRECTION).
 * Ayni istasyonda iade + kiralama bitisi: `station_queue_lock` -> poll `lock:true` -> motor kapat (LOCK_DIRECTION).
 *
 * Poll: POST station_poll_unlock(station_id, device_secret) -> JSON { "unlock": bool, "lock": bool }
 * secrets: STATION_DEVICE_SECRET = stations.iot_device_id
 *
 * Kütüphane: ArduinoJson
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <cstring>

#if defined(ARDUINO_ARCH_ESP32)
#include <esp_wifi.h>
#endif

#include "config.h"

#if __has_include("secrets.h")
#include "secrets.h"
#else
#include "secrets_example.h"
#endif

#ifndef STATION_DEVICE_SECRET
#error "secrets'te STATION_DEVICE_SECRET tanimlayin (stations.iot_device_id ile ayni)"
#endif

static const uint8_t kPins[4] = {PIN_IN1, PIN_IN2, PIN_IN3, PIN_IN4};

static const uint8_t HALF_STEP_SEQ[8][4] = {
    {1, 0, 0, 0}, {1, 1, 0, 0}, {0, 1, 0, 0}, {0, 1, 1, 0},
    {0, 0, 1, 0}, {0, 0, 1, 1}, {0, 0, 0, 1}, {1, 0, 0, 1},
};

/** Tam adim — iki faz (28BYJ-48 + ULN2003 icin sik kullanilan) */
static const uint8_t FULL_STEP_SEQ[4][4] = {
    {1, 1, 0, 0},
    {0, 1, 1, 0},
    {0, 0, 1, 1},
    {1, 0, 0, 1},
};

static int8_t g_halfPhase = 0;
static int8_t g_fullPhase = 0;

static void motorResetPhases() {
  g_halfPhase = 0;
  g_fullPhase = 0;
}

static void motorApplyPattern(const uint8_t pat[4]) {
  for (uint8_t i = 0; i < 4; i++) {
    digitalWrite(kPins[i], pat[i]);
  }
}

static void motorOff() {
  for (uint8_t i = 0; i < 4; i++) {
    digitalWrite(kPins[i], LOW);
  }
}

/** Tam adim (dalga): her bir IN sirasiyla HIGH — ULN karti LED'leri bu sirada yanar */
static void motorCoilLedTest() {
  Serial.println(F("[Motor] Bobin testi: IN1->IN2->IN3->IN4 (LED yalnizca bu anlarda yanar)"));
  const uint8_t wave[4][4] = {
      {1, 0, 0, 0},
      {0, 1, 0, 0},
      {0, 0, 1, 0},
      {0, 0, 0, 1},
  };
  for (int round = 0; round < 2; round++) {
    for (int i = 0; i < 4; i++) {
      motorApplyPattern(wave[i]);
      delay(MOTOR_BOOT_TEST_HOLD_MS);
    }
  }
  motorOff();
  Serial.println(F("[Motor] Test bitti; bosken LED kapali normaldir."));
}

static void stepMotorHalf(int8_t dir) {
  if (dir != 1 && dir != -1) {
    return;
  }
  g_halfPhase = (int8_t)(((g_halfPhase + dir) % 8 + 8) % 8);
  motorApplyPattern(HALF_STEP_SEQ[g_halfPhase]);
  delay(STEP_DELAY_HALF_MS);
}

static void stepMotorFull(int8_t dir) {
  if (dir != 1 && dir != -1) {
    return;
  }
  g_fullPhase = (int8_t)(((g_fullPhase + dir) % 4 + 4) % 4);
  motorApplyPattern(FULL_STEP_SEQ[g_fullPhase]);
  delay(STEP_DELAY_FULL_MS);
}

static void rotateDegrees45(int8_t dir) {
#if MOTOR_USE_HALF_STEP
  for (uint32_t i = 0; i < (uint32_t)STEPS_FOR_45_HALF; i++) {
    stepMotorHalf(dir);
    if ((i & 31u) == 0u) {
      yield();
    }
  }
#else
  for (uint32_t i = 0; i < (uint32_t)STEPS_FOR_45_FULL; i++) {
    stepMotorFull(dir);
    if ((i & 31u) == 0u) {
      yield();
    }
  }
#endif
}

/** API olmadan — SPIN = test kodundaki gibi 1 tam tur */
static void motorSpinTest() {
  Serial.println(F("[Motor] SPIN = 1 tam tur (test sketch ile ayni adim sayisi)..."));
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  for (uint32_t i = 0; i < (uint32_t)SPIN_TEST_STEPS_HALF; i++) {
    stepMotorHalf(1);
    if ((i & 31u) == 0u) {
      yield();
    }
  }
#else
  for (uint32_t i = 0; i < (uint32_t)SPIN_TEST_STEPS_FULL; i++) {
    stepMotorFull(1);
    if ((i & 31u) == 0u) {
      yield();
    }
  }
#endif
  motorOff();
  Serial.println(F("[Motor] SPIN bitti."));
}

static void performUnlockSequence() {
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  const uint32_t nSteps = STEPS_FOR_45_HALF;
  const uint32_t msPerStep = STEP_DELAY_HALF_MS;
#else
  const uint32_t nSteps = STEPS_FOR_45_FULL;
  const uint32_t msPerStep = STEP_DELAY_FULL_MS;
#endif
  uint32_t estMs = nSteps * msPerStep;
  Serial.printf("[Kilit] Basliyor — ~%lu ms, %lu adim (test koduyla ayni delay/ms)\n",
                (unsigned long)estMs, (unsigned long)nSteps);
  rotateDegrees45(UNLOCK_DIRECTION);
  motorOff();

#if AUTO_RELATCH_AFTER_MS > 0
  Serial.printf("[Kilit] %lu ms sonra relatch\n",
                (unsigned long)AUTO_RELATCH_AFTER_MS);
  delay(AUTO_RELATCH_AFTER_MS);
  Serial.println(F("[Kilit] Relatch..."));
  rotateDegrees45(LOCK_DIRECTION);
  motorOff();
#endif
}

static void performLockSequence() {
  motorResetPhases();
#if MOTOR_USE_HALF_STEP
  const uint32_t nSteps = STEPS_FOR_45_HALF;
  const uint32_t msPerStep = STEP_DELAY_HALF_MS;
#else
  const uint32_t nSteps = STEPS_FOR_45_FULL;
  const uint32_t msPerStep = STEP_DELAY_FULL_MS;
#endif
  uint32_t estMs = nSteps * msPerStep;
  Serial.printf("[Kilit] Kapaniyor — ~%lu ms, %lu adim (acma ile ayni adim sayisi, ters yon)\n",
                (unsigned long)estMs, (unsigned long)nSteps);
  rotateDegrees45(LOCK_DIRECTION);
  motorOff();
}

static const char *wifiStatusMessage(wl_status_t s) {
  switch (s) {
    case WL_IDLE_STATUS:
      return "Beklemede";
    case WL_NO_SSID_AVAIL:
      return "SSID bulunamadi (yanlis isim / sadece 5 GHz ag?)";
    case WL_SCAN_COMPLETED:
      return "Tarama bitti";
    case WL_CONNECTED:
      return "Bagli";
    case WL_CONNECT_FAILED:
      return "Baglanti basarisiz (sifre/router)";
    case WL_CONNECTION_LOST:
      return "Baglanti koptu";
    case WL_DISCONNECTED:
      return "Kopuk";
    default:
      return "Bilinmeyen durum";
  }
}

#if defined(ARDUINO_ARCH_ESP32)
static void wifiApplyStationOptions() {
  WiFi.setHostname("binelim-station");
  WiFi.setAutoReconnect(true);
#if defined(WIFI_POWER_19_5dBm)
  WiFi.setTxPower(WIFI_POWER_19_5dBm);
#endif

#if WIFI_USE_COUNTRY_CODE
  wifi_country_t co = {};
  co.cc[0] = WIFI_COUNTRY_CC[0];
  co.cc[1] = WIFI_COUNTRY_CC[1];
  co.cc[2] = 0;
  co.schan = 1;
  co.nchan = 13;
  co.policy = WIFI_COUNTRY_POLICY_AUTO;
  esp_err_t er = esp_wifi_set_country(&co);
  if (er != ESP_OK) {
    Serial.printf("[WiFi] esp_wifi_set_country hata: %d\n", (int)er);
  }
#endif
}
#else
static void wifiApplyStationOptions() {}
#endif

/** Basarisiz baglantida veya SCAN komutunda — SSID listede mi? */
static void wifiPrintScanAndHint() {
  Serial.println(F("\n[WiFi] Kablosuz tarama..."));
  WiFi.mode(WIFI_STA);
  int n = WiFi.scanNetworks(false, true);
  Serial.printf("[WiFi] Gorunen ag sayisi: %d\n", n);

  String want = String(WIFI_SSID);
  bool found = false;
  for (int i = 0; i < n; i++) {
    String ssid = WiFi.SSID(i);
    if (ssid == want) {
      found = true;
    }
    Serial.printf("  [%2d] %-32s  ch:%2d  RSSI:%4d\n", i + 1, ssid.c_str(),
                  WiFi.channel(i), WiFi.RSSI(i));
  }

  if (n <= 0) {
    Serial.println(F("[WiFi] Hic ag yok — anten, guc, mesafe; telefon hotspot ile deneyin."));
  } else if (!found) {
    Serial.printf(
        "[WiFi] Aranan SSID listede YOK: \"%s\"\n"
        "       -> Isim ayni mi (buyuk/kucuk)? Sadece 5 GHz SSID'i mi kullaniyorsunuz?\n",
        WIFI_SSID);
  } else {
    Serial.printf(
        "[WiFi] SSID listede VAR ama baglanamiyor -> sifre, WPA2/WPA3 uyumu, MAC filtresi.\n");
  }
  WiFi.scanDelete();
}

static void wifiPrintDnsTest() {
  IPAddress ip;
  if (WiFi.hostByName(WIFI_DNS_TEST_HOST, ip)) {
    Serial.printf("[Net] DNS OK: %s -> %s\n", WIFI_DNS_TEST_HOST, ip.toString().c_str());
  } else {
    Serial.println(
        F("[Net] DNS cozulemedi — WiFi bagli gorunse bile internet/DNS engelli olabilir."));
  }
}

/**
 * WiFi STA baglantisi.
 * scanOnFail: basarisizsa etraftaki SSID listesini basar (telefon hotspot testi onerilir).
 */
static bool wifiConnectBlocking(uint32_t timeoutMs, bool printDots, bool scanOnFail) {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  wifiApplyStationOptions();

  WiFi.disconnect(true);
  delay(150);

  Serial.printf("[WiFi] SSID: \"%s\" (sifre uzunlugu: %u)\n", WIFI_SSID,
                (unsigned)strlen(WIFI_PASSWORD));

#if WIFI_FIXED_CHANNEL > 0
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD, WIFI_FIXED_CHANNEL);
  Serial.printf("[WiFi] Sabit kanal: %d\n", WIFI_FIXED_CHANNEL);
#else
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
#endif

  unsigned long t0 = millis();
  wl_status_t last = WL_IDLE_STATUS;
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < timeoutMs) {
    delay(400);
    if (printDots) {
      Serial.print('.');
    }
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

  Serial.printf("\n[WiFi] Zaman asimi: %s (%d)\n", wifiStatusMessage(WiFi.status()),
                (int)WiFi.status());
  if (scanOnFail) {
    wifiPrintScanAndHint();
    Serial.println(F("[WiFi] Ipucu: Telefon kisisel erisim noktasi (2.4 GHz) ile deneyin."));
  }
  return false;
}

static bool ensureWifi(String& errOut) {
  if (WiFi.status() == WL_CONNECTED) {
    return true;
  }
  if (wifiConnectBlocking(25000, false, false)) {
    return true;
  }
  errOut = String("WiFi: ") + wifiStatusMessage(WiFi.status());
  return false;
}

/**
 * Sunucuda bekleyen ac veya kapat talebi var mi? RPC tek seferlik ilgili bayragi siler.
 */
static bool pollMotorActionsFromApi(bool& unlockOut, bool& lockOut, String& errOut) {
  unlockOut = false;
  lockOut = false;

  if (!ensureWifi(errOut)) {
    return false;
  }

  WiFiClientSecure client;
  client.setInsecure();

  HTTPClient http;
  String url = String(SUPABASE_URL) + "/rest/v1/rpc/station_poll_unlock";
  if (!http.begin(client, url)) {
    errOut = "HTTP begin failed";
    return false;
  }

  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_ANON_KEY);
  http.addHeader("Authorization", String("Bearer ") + SUPABASE_ANON_KEY);
  http.setTimeout(HTTP_TIMEOUT_MS);

  StaticJsonDocument<384> req;
  req["p_station_id"] = STATION_ID;
  req["p_device_secret"] = STATION_DEVICE_SECRET;
  String body;
  serializeJson(req, body);

  int code = http.POST(body);
  String payload = http.getString();
  http.end();

  if (code != 200) {
    errOut = "HTTP " + String(code) + " " + payload;
    return false;
  }

  StaticJsonDocument<160> res;
  DeserializationError e = deserializeJson(res, payload);
  if (e) {
    errOut = String("JSON: ") + e.c_str();
    return false;
  }

  unlockOut = res["unlock"].as<bool>();
  lockOut = res["lock"].as<bool>();
  return true;
}

static unsigned long g_lastUnlockMs = 0;
static unsigned long g_lastPollErrLogMs = 0;

static bool debounceOk() {
  unsigned long now = millis();
  /* Ilk acilista g_lastUnlockMs==0 iken "now-0 < 4000" hep true oluyordu -> debounce
   * ilk 4 saniye motoru engelliyordu; RPC bir kerelik unlock:true donup kuyrugu siliyordu. */
  if (g_lastUnlockMs == 0) {
    return true;
  }
  return (now - g_lastUnlockMs >= UNLOCK_DEBOUNCE_MS);
}

static void markUnlockDone() {
  g_lastUnlockMs = millis();
}

void setup() {
  Serial.begin(115200);
  delay(200);

  Serial.println(F("[Motor] LED sirasi OK ise ESP->ULN mantik dogru."));
  Serial.println(F("[Motor] Govde donmuyorsa sorun bobin beslemesi veya motor baglantisidir:"));
  Serial.println(F("  -> ULN kartinda VMOT / +5V / motor beslemesi pinlerine HARICI 5 V DC baglayin."));
  Serial.println(F("  -> Bu beslemenin GND ile ESP GND ve ULN GND ortak olmali."));
  Serial.println(F("  -> 28BYJ-48'in 5 kablosu karttaki 5 pinli sokete tam oturmus olmali."));
  Serial.println(F("  -> USB sarj aleti cogunlukla yeterli akim vermez; en az ~1 A capable 5 V adapter deneyin."));
  Serial.printf("[Motor] GPIO IN1..IN4 = %d %d %d %d\n", PIN_IN1, PIN_IN2, PIN_IN3, PIN_IN4);
#if MOTOR_USE_HALF_STEP
  Serial.printf("[Motor] Yarim adim: kilit ac/kapa %u adim (2048=tam tur, payda=%d), delay=%d ms\n",
                (unsigned int)STEPS_FOR_45_HALF, UNLOCK_REV_DENOMINATOR, STEP_DELAY_HALF_MS);
#else
  Serial.printf("[Motor] Tam adim: kilidi acma %u adim, delay=%d ms, payda=%d\n",
                (unsigned int)STEPS_FOR_45_FULL, STEP_DELAY_FULL_MS, UNLOCK_REV_DENOMINATOR);
#endif

  for (uint8_t i = 0; i < 4; i++) {
    pinMode(kPins[i], OUTPUT);
  }
  motorOff();

#if MOTOR_BOOT_COIL_TEST
  motorCoilLedTest();
#endif

#if !DEMO_MODE_UNLOCK
  Serial.println(F("\n=== WiFi (ESP32 yalnizca 2.4 GHz — baska frekansa baglanamaz) ==="));
  if (!wifiConnectBlocking(WIFI_CONNECT_TIMEOUT_MS, true, true)) {
    Serial.println(
        F("[WiFi] Baslangicta baglanamadi; dongu icinde yeniden denenecek.\n"
          "       Kontrol: SSID tamamin dogru mu, sifre, router 2.4 GHz SSID mi\n"));
  }
  Serial.println(F("API poll: station_poll_unlock"));
  Serial.println(F("Seri komut: SCAN — WiFi aglarini listeler"));
  Serial.println(F("Seri komut: MOTORTEST — LED/bobin"));
  Serial.println(F("Seri komut: SPIN — tam donme testi (API gerekmez)"));
  Serial.printf("[Config] STATION_ID bu ESP icin: %s\n", STATION_ID);
  Serial.println(F("[Config] Telefon kirala dedigi istasyonun stations.id ile AYNI olmali."));
#else
  Serial.println(F("DEMO_MODE_UNLOCK: Seri UNLOCK / RELATCH ile test"));
#endif
}

static unsigned long g_lastPollMs = 0;
static unsigned long g_lastUnlockFalseHintMs = 0;

void loop() {
  while (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim();
    cmd.replace("\r", "");
    if (cmd.length() == 0) {
      continue;
    }
    cmd.toUpperCase();
    if (cmd == "SCAN") {
      wifiPrintScanAndHint();
    }
    if (cmd == "MOTORTEST" || cmd == "LEDTEST") {
      motorCoilLedTest();
    }
    if (cmd == "SPIN") {
      motorSpinTest();
    }
#if DEMO_MODE_UNLOCK
    if (cmd == "UNLOCK") {
      Serial.println(F("[Test] UNLOCK (kirala yonu)"));
      performUnlockSequence();
    }
#endif
    if (cmd == "RELATCH" || cmd == "LOCK" || cmd == "KILIT") {
      Serial.println(F("[Test] LOCK (birak yonu)"));
      rotateDegrees45(LOCK_DIRECTION);
      motorOff();
    }
  }

#if DEMO_MODE_UNLOCK
  return;
#else
  unsigned long now = millis();
  if (now - g_lastPollMs < API_POLL_INTERVAL_MS) {
    return;
  }
  g_lastPollMs = now;

  bool unlock = false;
  bool lock = false;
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
      Serial.println(
          F("[Poll] unlock=false, lock=false — Kuyruk bos (station_queue_* SQL/app?) veya "
            "STATION_ID veya STATION_DEVICE_SECRET yanlis."));
      g_lastUnlockFalseHintMs = now;
    }
    return;
  }

  if (!debounceOk()) {
    Serial.println(F("[Poll] Debounce"));
    return;
  }

  if (unlock) {
    Serial.println(F("[API] Kilidi aciliyor"));
    performUnlockSequence();
    markUnlockDone();
  } else if (lock) {
    Serial.println(F("[API] Kilidi kapatiliyor"));
    performLockSequence();
    markUnlockDone();
  }
#endif
}

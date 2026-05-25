#ifndef STATION_LOCK_CONFIG_H
#define STATION_LOCK_CONFIG_H

#include <Arduino.h>

/*
  ESP32 veya Deneyap Kart (ESP32) + ULN2003 + 28BYJ-48
  Stabil step motor test ayarlari

  Deneyap Kart GPIO karsiliklari (referans):
    18->D6, 19->D5, 21->D4, 22->D1
  Baska pin kullanacaksaniz kart pin semasindan GPIO numarasini yazin.
*/

/* =========================
   PINLER
========================= */

#define PIN_IN1 18
#define PIN_IN2 19
#define PIN_IN3 21
#define PIN_IN4 22

/*
  Motor ters / titriyorsa bunu deneyin:

  #define PIN_IN1 18
  #define PIN_IN2 21
  #define PIN_IN3 19
  #define PIN_IN4 22
*/

/* =========================
   STEP MODU
========================= */

/*
  0 = FULL STEP
  1 = HALF STEP

  28BYJ-48 icin HALF STEP daha stabil.
*/
#define MOTOR_USE_HALF_STEP 1

/* =========================
   HIZ AYARLARI
========================= */

/*
  Deger dusukse motor hizlanir.
  Yuksekse yavaslar ama daha stabil olur.
*/

#define STEP_DELAY_FULL_MS 10
#define STEP_DELAY_HALF_MS 8

/* =========================
   STEP SAYILARI
========================= */

/*
  28BYJ-48 + ULN2003

  Tam adim (4 faz): cogu ornekte ~2048 adim = 1 mekanik tur.
  Yarim adim (8 faz): calisan test sketch ile ayni — 2048 adim = 1 tur
  (delay(8) ile for i<2048, i%8). 4096 kullanmak 2 tur eder; ESP'de "farkli" hissedilir.
*/

#define FULL_STEPS_PER_REV 2048
#define HALF_STEPS_PER_REV 2048

/* =========================
   KILIT ACMA MIKTARI
========================= */

/*
  1/1 = tam tur, 1/2 = yarim tur (kirala + iade kilidi; SPIN testi ayri tam tur).
*/

#define UNLOCK_REV_NUMERATOR 1
#define UNLOCK_REV_DENOMINATOR 2

#define STEPS_FOR_45_FULL \
  ((FULL_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)

#define STEPS_FOR_45_HALF \
  ((HALF_STEPS_PER_REV * UNLOCK_REV_NUMERATOR) / UNLOCK_REV_DENOMINATOR)

/* =========================
   TEST DONUS SAYISI
========================= */

#define SPIN_TEST_STEPS_FULL FULL_STEPS_PER_REV
#define SPIN_TEST_STEPS_HALF HALF_STEPS_PER_REV

/* =========================
   YONLER
========================= */

#define UNLOCK_DIRECTION (1)
#define LOCK_DIRECTION (-1)

/* =========================
   SISTEM AYARLARI
========================= */

#define API_POLL_INTERVAL_MS 1500
#define UNLOCK_DEBOUNCE_MS 4000

#define HTTP_TIMEOUT_MS 15000
#define WIFI_CONNECT_TIMEOUT_MS 45000

#define WIFI_USE_COUNTRY_CODE 1
#define WIFI_COUNTRY_CC "TR"

#define WIFI_FIXED_CHANNEL 0

#define WIFI_DNS_TEST_HOST "uapcvukdrwwzrhpfwltv.supabase.co"

/* =========================
   OTOMATIK KILITLEME
========================= */

/*
  0 = kapali
*/

#define AUTO_RELATCH_AFTER_MS 0

/* =========================
   DEMO MOD
========================= */

#define DEMO_MODE_UNLOCK 0

/* =========================
   BOOT TESTI
========================= */

/*
  Acilista motoru test eder
*/

#define MOTOR_BOOT_COIL_TEST 1
#define MOTOR_BOOT_TEST_HOLD_MS 200

#endif
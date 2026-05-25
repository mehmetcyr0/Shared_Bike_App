#ifndef STATION_LOCK_SECRETS_H
#define STATION_LOCK_SECRETS_H

// Bu dosyayı `secrets.h` olarak kopyalayın ve kendi değerlerinizi yazın.
// Arduino IDE: Bu klasörde secrets.h oluşturun (örnek içeriği buradan alın).

#define WIFI_SSID "-"
#define WIFI_PASSWORD "deneme01!"

/** Binelim Flutter: lib/config/supabase_config.dart ile aynı proje */
#define SUPABASE_URL "https://uapcvukdrwwzrhpfwltv.supabase.co"

#define SUPABASE_ANON_KEY "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVhcGN2dWtkcnd3enJocGZ3bHR2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI0ODQ3MDMsImV4cCI6MjA4ODA2MDcwM30.BRnisWulfNuLeuR52NZ4RE59a0kfGWXPIpZ9iWi356c"

/** Bu istasyonun UUID'si — Supabase stations.id (ornek: "Ali Hocanın Odası") */
#define STATION_ID "11111111-1111-1111-1111-111111111102"

/** stations.iot_device_id ile birebir aynı (tire/alt cizgi dahil, baska istasyonla karistirma) */
#define STATION_DEVICE_SECRET "IOT-MUS-002"

#endif

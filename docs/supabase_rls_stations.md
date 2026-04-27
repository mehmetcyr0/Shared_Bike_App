# Supabase: `stations` tablosu ve RLS

Uygulama istasyon listesini `get_stations_with_bikes` RPC ile alır. İstasyon detayında tek kayıt için önce `stations` tablosuna doğrudan `SELECT` denenir; **Row Level Security (RLS)** bu role `SELECT` vermiyorsa PostgreSQL şu hatayı döner:

- `42501` — `permission denied for table stations`

## Uygulama tarafı (zaten yapıldı)

`StationService.getStation` doğrudan sorgu başarısız olursa `get_stations_with_bikes` (RPC) üzerinden aynı istasyonu bulur; ekran da gelen hata ile tüm sayfayı kilitlemez.

## İsteğe bağlı: Supabase’de tablo okumasına izin vermek

Dashboard → **Authentication** → Policies veya **SQL Editor** ile, örneğin anon + authenticated için okuma politikası ekleyebilirsiniz (proje ihtiyacına göre daraltın):

```sql
-- Örnek: authenticated kullanıcılar stations okuyabilsin
create policy "stations_select_authenticated"
  on public.stations
  for select
  to authenticated
  using (true);
```

Anonim anahtarla da liste açılacaksa `to anon` veya `to public` ile ayrı politika tanımlanmalıdır.

**Not:** Güvenlik için `using` ifadesini mümkün olduğunca kısıtlayın (ör. sadece yayınlanan istasyonlar).

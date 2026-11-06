import { getServiceRoleClient } from "@/lib/supabase/admin";
import { SettingsForm, type AppSettings } from "@/components/SettingsForm";
import { PageHeader } from "@/components/ui/PageHeader";
import { ErrorCard } from "@/components/ui/DataTable";

export default async function SettingsPage() {
  const admin = getServiceRoleClient();
  const { data, error } = await admin
    .from("app_settings")
    .select("*")
    .order("updated_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) return <ErrorCard message={error.message} />;

  return (
    <div className="mx-auto max-w-6xl space-y-6">
      <PageHeader
        label="Yapılandırma"
        title="Uygulama Ayarları"
        description="Fiyatlandırma, bakiye limitleri ve ödeme bilgilerini buradan güncelleyin"
      />

      {/* Bilgi kartı */}
      <div className="flex items-start gap-3 rounded-2xl border border-blue-200 bg-blue-50 px-5 py-4 text-sm text-blue-700">
        <svg
          className="mt-0.5 h-5 w-5 shrink-0 text-blue-500"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          aria-hidden
        >
          <circle cx="12" cy="12" r="10" />
          <path strokeLinecap="round" d="M12 16v-4M12 8h.01" />
        </svg>
        <div>
          <strong className="font-semibold">Otomatik senkronizasyon:</strong> Ayarları kaydettikten sonra
          mobil uygulama bir sonraki &quot;Bakiye Yükle&quot; açılışında güncel değerleri çeker. Değişiklikler{" "}
          <span className="font-mono text-xs bg-blue-100 px-1 rounded">get_app_settings</span> RPC üzerinden
          iletilir.
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        {/* Form */}
        <div className="lg:col-span-2">
          <SettingsForm settings={data as AppSettings | null} />
        </div>

        {/* Yan bilgi paneli */}
        <div className="space-y-4">
          <div className="rounded-2xl border border-[var(--border)] bg-[var(--card)] p-5 shadow-sm">
            <p className="text-xs font-semibold uppercase tracking-wide text-[var(--primary)]">Hızlı rehber</p>
            <ul className="mt-3 space-y-3 text-sm text-[var(--text-secondary)]">
              {[
                {
                  icon: "💰",
                  title: "Dakika başı ücret",
                  desc: "Mobil uygulamada kiralama başlatılınca bu fiyat uygulanır.",
                },
                {
                  icon: "💳",
                  title: "Yükleme limitleri",
                  desc: "Min/maks, mobil Bakiye Yükle ekranındaki hızlı tutar butonlarını belirler.",
                },
                {
                  icon: "🔑",
                  title: "Kiralama bakiyesi",
                  desc: "Kullanıcının kiralamaya başlayabilmesi için gereken minimum bakiye.",
                },
                {
                  icon: "🏦",
                  title: "IBAN bilgileri",
                  desc: "Mobil uygulamada IBAN ile Ödeme bölümünde görüntülenir.",
                },
              ].map((item) => (
                <li key={item.title} className="flex gap-2.5">
                  <span className="text-base leading-5">{item.icon}</span>
                  <div>
                    <p className="font-semibold text-[var(--foreground)]">{item.title}</p>
                    <p className="text-xs leading-relaxed">{item.desc}</p>
                  </div>
                </li>
              ))}
            </ul>
          </div>

          <div className="rounded-2xl border border-[var(--border)] bg-[var(--background)] px-5 py-4 text-xs text-[var(--text-hint)]">
            <p className="font-semibold text-[var(--text-secondary)] mb-1">Veritabanı tablosu</p>
            <code className="font-mono">public.app_settings</code>
            <p className="mt-2">
              Birden fazla satır varsa en son güncellenen (<code>updated_at DESC</code>) kullanılır.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}

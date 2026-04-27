import { getServiceRoleClient } from "@/lib/supabase/admin";
import { SettingsForm, type AppSettings } from "@/components/SettingsForm";

export default async function SettingsPage() {
  const admin = getServiceRoleClient();
  const { data, error } = await admin.from("app_settings").select("*").limit(1).maybeSingle();

  if (error) return <p className="text-red-600 bg-red-50 p-4 rounded-xl">{error.message}</p>;

  return (
    <div>
      <div className="mb-5">
        <h1 className="text-2xl font-bold text-[var(--foreground)]">Uygulama Ayarları</h1>
        <p className="text-sm text-[var(--text-secondary)]">Fiyat ve bakiye limitleri</p>
      </div>
      <SettingsForm settings={data as AppSettings | null} />
    </div>
  );
}

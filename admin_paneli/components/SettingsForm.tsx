"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export type AppSettings = {
  id: string;
  price_per_minute: number;
  min_topup: number;
  max_topup: number;
  min_rental_balance: number;
  topup_recipient_name: string | null;
  topup_bank_name: string | null;
  topup_iban: string | null;
};

export function SettingsForm({ settings }: { settings: AppSettings | null }) {
  if (!settings) {
    return (
      <p className="rounded-xl bg-amber-50 border border-amber-200 px-4 py-3 text-sm text-amber-700">
        <code className="font-mono">app_settings</code> tablosunda kayıt yok. Seed SQL ile bir satır ekleyin.
      </p>
    );
  }
  return <SettingsFormLoaded settings={settings} />;
}

function SettingsFormLoaded({ settings }: { settings: AppSettings }) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [msg, setMsg] = useState({ text: "", ok: true });

  async function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setMsg({ text: "", ok: true });
    setLoading(true);
    const fd = new FormData(e.currentTarget);
    const res = await fetch("/api/admin/settings", {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        id: settings.id,
        price_per_minute: Number(fd.get("price_per_minute")),
        min_topup: Number(fd.get("min_topup")),
        max_topup: Number(fd.get("max_topup")),
        min_rental_balance: Number(fd.get("min_rental_balance")),
        topup_recipient_name: String(fd.get("topup_recipient_name") ?? "").trim() || null,
        topup_bank_name: String(fd.get("topup_bank_name") ?? "").trim() || null,
        topup_iban: String(fd.get("topup_iban") ?? "").trim() || null,
      }),
    });
    const j = await res.json().catch(() => ({}));
    setLoading(false);
    if (!res.ok) {
      setMsg({ text: j.error ?? "Kaydedilemedi", ok: false });
      return;
    }
    setMsg({ text: "Ayarlar kaydedildi ✓", ok: true });
    router.refresh();
  }

  const fields = [
    { name: "price_per_minute",  label: "Dakika başı ücret",       unit: "TL/dk", value: settings.price_per_minute },
    { name: "min_topup",         label: "Minimum yükleme",          unit: "TL",    value: settings.min_topup },
    { name: "max_topup",         label: "Maksimum yükleme",         unit: "TL",    value: settings.max_topup },
    { name: "min_rental_balance",label: "Minimum kiralama bakiyesi",unit: "TL",    value: settings.min_rental_balance },
  ];

  return (
    <form
      onSubmit={(e) => void onSubmit(e)}
      className="max-w-lg rounded-2xl border border-[var(--border)] bg-white shadow-sm p-6 space-y-4"
    >
      {msg.text && (
        <div
          className={`rounded-xl px-4 py-2.5 text-sm font-medium ${
            msg.ok ? "bg-green-50 text-green-700" : "bg-red-50 text-red-600"
          }`}
        >
          {msg.text}
        </div>
      )}
      {fields.map((f) => (
        <label key={f.name} className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
          {f.label}
          <div className="flex items-center gap-2">
            <input
              name={f.name}
              type="number"
              step="0.01"
              required
              defaultValue={f.value}
              className="flex-1 rounded-xl border border-[var(--border)] bg-[var(--background)] px-4 py-2.5 text-sm tabular-nums focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
            />
            <span className="text-sm text-[var(--text-hint)] w-12">{f.unit}</span>
          </div>
        </label>
      ))}

      <div className="pt-2 border-t border-[var(--border)]" />
      <div className="text-sm font-semibold text-[var(--foreground)]">IBAN ile Yükleme</div>

      <label className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
        Alıcı Adı
        <input
          name="topup_recipient_name"
          type="text"
          defaultValue={settings.topup_recipient_name ?? ""}
          className="rounded-xl border border-[var(--border)] bg-[var(--background)] px-4 py-2.5 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
          placeholder="Örn. BINELIM YAZILIM LTD"
        />
      </label>

      <label className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
        Banka Adı
        <input
          name="topup_bank_name"
          type="text"
          defaultValue={settings.topup_bank_name ?? ""}
          className="rounded-xl border border-[var(--border)] bg-[var(--background)] px-4 py-2.5 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
          placeholder="Örn. Ziraat Bankası"
        />
      </label>

      <label className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
        IBAN
        <input
          name="topup_iban"
          type="text"
          defaultValue={settings.topup_iban ?? ""}
          className="rounded-xl border border-[var(--border)] bg-[var(--background)] px-4 py-2.5 text-sm font-mono focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
          placeholder="TR00 0000 0000 0000 0000 0000 00"
        />
      </label>
      <button
        type="submit"
        disabled={loading}
        className="w-full rounded-xl py-3 text-sm font-semibold text-white transition disabled:opacity-50"
        style={{ background: "var(--primary)" }}
      >
        {loading ? "Kaydediliyor…" : "Ayarları Kaydet"}
      </button>
    </form>
  );
}

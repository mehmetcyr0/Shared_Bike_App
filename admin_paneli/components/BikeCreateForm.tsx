"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

type StationOpt = { id: string; name: string };

export function BikeCreateForm({ stations }: { stations: StationOpt[] }) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [err, setErr] = useState("");
  const [atStation, setAtStation] = useState(true);
  const [open, setOpen] = useState(false);

  async function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setErr("");
    setLoading(true);
    const form = e.currentTarget;
    const fd = new FormData(form);
    const stationId = atStation ? String(fd.get("station_id") ?? "") : "";
    const slot = atStation ? String(fd.get("slot_number") ?? "") : "";
    const nfcRaw = String(fd.get("nfc_uid") ?? "").trim();
    const body = {
      qr_code: fd.get("qr_code"),
      nfc_uid: nfcRaw || null,
      station_id: stationId || null,
      slot_number: slot ? parseInt(slot, 10) : null,
      is_active: fd.get("is_active") === "on",
    };
    const res = await fetch("/api/admin/bikes", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });
    const j = await res.json().catch(() => ({}));
    if (!res.ok) {
      setErr(j.error ?? "Kayıt başarısız");
      setLoading(false);
      return;
    }
    form.reset();
    setLoading(false);
    setOpen(false);
    router.refresh();
  }

  if (!open) {
    return (
      <button
        onClick={() => setOpen(true)}
        className="mb-4 rounded-xl px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition active:scale-95"
        style={{ background: "var(--primary)" }}
      >
        + Yeni Bisiklet Ekle
      </button>
    );
  }

  return (
    <form
      onSubmit={(e) => void onSubmit(e)}
      className="mb-6 rounded-2xl border border-[var(--border)] bg-white shadow-sm p-5"
    >
      <div className="flex items-center justify-between mb-4">
        <span className="text-sm font-semibold text-[var(--foreground)]">Yeni Bisiklet</span>
        <button type="button" onClick={() => setOpen(false)} className="text-xs text-[var(--text-secondary)] hover:text-[var(--foreground)]">İptal</button>
      </div>
      {err && <div className="mb-3 text-sm text-red-600 bg-red-50 rounded-lg px-3 py-2">{err}</div>}
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
        <label className="flex flex-col gap-1 text-xs font-medium text-[var(--foreground)]">
          QR Kod
          <input
            name="qr_code"
            required
            className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
          />
        </label>
        <label className="flex flex-col gap-1 text-xs font-medium text-[var(--foreground)]">
          NFC UID
          <input
            name="nfc_uid"
            placeholder="3A:D8:0B:16"
            className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20 font-mono"
          />
        </label>
        <label className="flex items-center gap-2 text-xs font-medium text-[var(--foreground)] sm:col-span-2">
          <input
            type="checkbox"
            checked={atStation}
            onChange={(e) => setAtStation(e.target.checked)}
            className="h-4 w-4 rounded border-[var(--border)] accent-[var(--primary)]"
          />
          İstasyona yerleştir
        </label>
        {atStation && (
          <>
            <label className="flex flex-col gap-1 text-xs font-medium text-[var(--foreground)]">
              İstasyon
              <select
                name="station_id"
                required={atStation}
                className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none"
              >
                <option value="">— Seçin —</option>
                {stations.map((s) => (
                  <option key={s.id} value={s.id}>{s.name}</option>
                ))}
              </select>
            </label>
            <label className="flex flex-col gap-1 text-xs font-medium text-[var(--foreground)]">
              Slot no
              <input
                name="slot_number"
                type="number"
                min={1}
                required={atStation}
                className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
              />
            </label>
          </>
        )}
        <label className="flex items-center gap-2 text-xs font-medium text-[var(--foreground)]">
          <input
            name="is_active"
            type="checkbox"
            defaultChecked
            className="h-4 w-4 rounded border-[var(--border)] accent-[var(--primary)]"
          />
          Aktif
        </label>
      </div>
      <div className="mt-4">
        <button
          type="submit"
          disabled={loading}
          className="rounded-xl px-5 py-2.5 text-sm font-semibold text-white transition disabled:opacity-50"
          style={{ background: "var(--primary)" }}
        >
          {loading ? "Kaydediliyor…" : "Ekle"}
        </button>
      </div>
    </form>
  );
}

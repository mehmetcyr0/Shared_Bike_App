"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export function StationCreateForm() {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [err, setErr] = useState("");
  const [open, setOpen] = useState(false);

  async function onSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setErr("");
    setLoading(true);
    const form = e.currentTarget;
    const fd = new FormData(form);
    const body = {
      name: fd.get("name"),
      address: fd.get("address") || null,
      latitude: fd.get("latitude"),
      longitude: fd.get("longitude"),
      total_slots: fd.get("total_slots"),
      iot_device_id: fd.get("iot_device_id"),
      iot_status: fd.get("iot_status") || "offline",
    };
    const res = await fetch("/api/admin/stations", {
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
        + Yeni İstasyon Ekle
      </button>
    );
  }

  return (
    <form
      onSubmit={(e) => void onSubmit(e)}
      className="mb-6 rounded-2xl border border-[var(--border)] bg-white shadow-sm p-5"
    >
      <div className="flex items-center justify-between mb-4">
        <span className="text-sm font-semibold text-[var(--foreground)]">Yeni İstasyon</span>
        <button type="button" onClick={() => setOpen(false)} className="text-xs text-[var(--text-secondary)] hover:text-[var(--foreground)]">İptal</button>
      </div>
      {err && <div className="mb-3 text-sm text-red-600 bg-red-50 rounded-lg px-3 py-2">{err}</div>}
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
        {[
          { name: "name",         label: "Ad",          type: "text",   required: true,  span: 1 },
          { name: "address",      label: "Adres",       type: "text",   required: false, span: 2 },
          { name: "latitude",     label: "Enlem",       type: "number", required: true,  span: 1 },
          { name: "longitude",    label: "Boylam",      type: "number", required: true,  span: 1 },
          { name: "total_slots",  label: "Slot sayısı", type: "number", required: true,  span: 1 },
          { name: "iot_device_id",label: "IoT cihaz ID",type: "text",   required: true,  span: 2 },
        ].map((f) => (
          <label
            key={f.name}
            className={`flex flex-col gap-1 text-xs font-medium text-[var(--foreground)] ${f.span === 2 ? "sm:col-span-2" : ""}`}
          >
            {f.label}
            <input
              name={f.name}
              type={f.type}
              step={f.type === "number" ? "any" : undefined}
              required={f.required}
              className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20"
            />
          </label>
        ))}
        <label className="flex flex-col gap-1 text-xs font-medium text-[var(--foreground)]">
          IoT durum
          <select
            name="iot_status"
            className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-3 py-2 text-sm focus:border-[var(--primary)] focus:outline-none"
          >
            <option value="offline">offline</option>
            <option value="online">online</option>
          </select>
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

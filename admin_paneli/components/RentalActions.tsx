"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

type StationOption = { id: string; name: string };

export function RentalActions({
  rentalId,
  status,
  stationStartId,
  stations,
}: {
  rentalId: string;
  status: string;
  stationStartId: string;
  stations: StationOption[];
}) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [open, setOpen] = useState(false);
  const [stationEndId, setStationEndId] = useState(stationStartId);
  const [slotNumber, setSlotNumber] = useState("1");
  const [chargeBalance, setChargeBalance] = useState(true);

  if (status !== "active") {
    return <span className="text-xs text-[var(--text-hint)]">—</span>;
  }

  async function act(action: "complete" | "cancel") {
    if (loading) return;

    if (action === "cancel") {
      const ok = confirm(
        "Kiralamayı iptal etmek istiyor musunuz? Ücret alınmaz, bisiklet serbest bırakılır."
      );
      if (!ok) return;

      setLoading(true);
      const res = await fetch("/api/admin/rentals", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id: rentalId, action: "cancel" }),
      });
      const j = await res.json().catch(() => ({}));
      setLoading(false);

      if (!res.ok) {
        alert(j.error ?? "İptal başarısız");
        return;
      }
      router.refresh();
      return;
    }

    setStationEndId(stationStartId);
    setSlotNumber("1");
    setChargeBalance(true);
    setOpen(true);
  }

  async function confirmComplete() {
    if (!stationEndId) {
      alert("Bitiş istasyonu seçin");
      return;
    }

    const slot = parseInt(slotNumber, 10);
    if (!Number.isFinite(slot) || slot < 1) {
      alert("Geçerli bir slot numarası girin");
      return;
    }

    setLoading(true);
    const res = await fetch("/api/admin/rentals", {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        id: rentalId,
        action: "complete",
        station_end_id: stationEndId,
        slot_number: slot,
        charge_balance: chargeBalance,
      }),
    });
    const j = await res.json().catch(() => ({}));
    setLoading(false);

    if (!res.ok) {
      alert(j.error ?? "Kiralama bitirilemedi");
      return;
    }

    setOpen(false);
    const price = j.data?.total_price;
    const mins = j.data?.minutes;
    if (price != null) {
      alert(`Kiralama tamamlandı. ${mins ?? "?"} dk — ${price} TL`);
    }
    router.refresh();
  }

  return (
    <>
      <div className="flex items-center justify-end gap-2">
        <button
          type="button"
          disabled={loading}
          onClick={() => void act("cancel")}
          className="rounded-lg border border-red-200 px-3 py-1 text-xs font-medium text-red-600 hover:bg-red-50 transition disabled:opacity-50"
        >
          İptal
        </button>
        <button
          type="button"
          disabled={loading}
          onClick={() => void act("complete")}
          className="rounded-lg border border-[var(--border)] bg-[var(--primary)] px-3 py-1 text-xs font-semibold text-white hover:brightness-95 transition disabled:opacity-50"
        >
          Bitir
        </button>
      </div>

      {open && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4">
          <div className="w-full max-w-md rounded-2xl border border-[var(--border)] bg-white p-5 shadow-xl">
            <h2 className="text-lg font-bold text-[var(--foreground)]">Kiralamayı bitir</h2>
            <p className="mt-1 text-sm text-[var(--text-secondary)]">
              Bisiklet seçilen istasyona park edilir ve ücret hesaplanır.
            </p>

            <label className="mt-4 block text-xs font-semibold text-[var(--text-secondary)]">
              Bitiş istasyonu
            </label>
            <select
              value={stationEndId}
              onChange={(e) => setStationEndId(e.target.value)}
              className="mt-1 w-full rounded-xl border border-[var(--border)] px-3 py-2 text-sm"
            >
              {stations.map((s) => (
                <option key={s.id} value={s.id}>
                  {s.name}
                </option>
              ))}
            </select>

            <label className="mt-3 block text-xs font-semibold text-[var(--text-secondary)]">
              Slot numarası
            </label>
            <input
              type="number"
              min={1}
              value={slotNumber}
              onChange={(e) => setSlotNumber(e.target.value)}
              className="mt-1 w-full rounded-xl border border-[var(--border)] px-3 py-2 text-sm"
            />

            <label className="mt-3 flex items-center gap-2 text-sm text-[var(--foreground)]">
              <input
                type="checkbox"
                checked={chargeBalance}
                onChange={(e) => setChargeBalance(e.target.checked)}
              />
              Bakiyeden ücret düş
            </label>

            <div className="mt-5 flex justify-end gap-2">
              <button
                type="button"
                disabled={loading}
                onClick={() => setOpen(false)}
                className="rounded-xl border border-[var(--border)] px-4 py-2 text-sm font-medium hover:bg-[var(--background)] disabled:opacity-50"
              >
                Vazgeç
              </button>
              <button
                type="button"
                disabled={loading}
                onClick={() => void confirmComplete()}
                className="rounded-xl bg-[var(--primary)] px-4 py-2 text-sm font-semibold text-white hover:brightness-95 disabled:opacity-50"
              >
                {loading ? "Kaydediliyor…" : "Kiralamayı bitir"}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}

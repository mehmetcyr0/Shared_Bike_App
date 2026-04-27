"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export function SyncStationsButton() {
  const router = useRouter();
  const [loading, setLoading] = useState(false);

  async function sync() {
    setLoading(true);
    await fetch("/api/admin/sync-stations", { method: "POST" });
    setLoading(false);
    router.refresh();
  }

  return (
    <button
      type="button"
      disabled={loading}
      onClick={() => void sync()}
      className="rounded-xl border border-[var(--border)] bg-white px-4 py-2 text-sm font-medium text-[var(--text-secondary)] hover:bg-[var(--background)] hover:text-[var(--foreground)] shadow-sm transition disabled:opacity-50"
    >
      {loading ? "Senkronize ediliyor…" : "↻ Bisiklet sayısını senkronize et"}
    </button>
  );
}

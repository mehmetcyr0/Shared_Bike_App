"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export function TopupRequestActions({
  id,
  disabled,
}: {
  id: string;
  disabled?: boolean;
}) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);

  async function act(action: "approve" | "reject") {
    if (loading) return;

    let reason: string | undefined;
    if (action === "reject") {
      const r = prompt("Reddetme nedeni (opsiyonel):");
      if (r === null) return;
      reason = r;
    } else {
      const ok = confirm("Talebi onaylamak istiyor musunuz? Bakiye yüklenecek.");
      if (!ok) return;
    }

    setLoading(true);
    const res = await fetch("/api/admin/topups", {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ id, action, reason }),
    });
    const j = await res.json().catch(() => ({}));
    setLoading(false);

    if (!res.ok) {
      alert(j.error ?? "İşlem başarısız");
      return;
    }
    router.refresh();
  }

  return (
    <div className="flex items-center justify-end gap-2">
      <button
        type="button"
        disabled={disabled || loading}
        onClick={() => void act("reject")}
        className="rounded-lg border border-red-200 px-3 py-1 text-xs font-medium text-red-600 hover:bg-red-50 transition disabled:opacity-50"
      >
        Reddet
      </button>
      <button
        type="button"
        disabled={disabled || loading}
        onClick={() => void act("approve")}
        className="rounded-lg border border-[var(--border)] bg-[var(--primary)] px-3 py-1 text-xs font-semibold text-white hover:brightness-95 transition disabled:opacity-50"
      >
        Onayla
      </button>
    </div>
  );
}


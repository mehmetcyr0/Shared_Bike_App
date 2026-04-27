"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export function DeleteStationButton({ id, name }: { id: string; name: string }) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);

  async function del() {
    if (!confirm(`"${name}" istasyonunu silmek istediğinize emin misiniz?`)) return;
    setLoading(true);
    const res = await fetch(`/api/admin/stations/${id}`, { method: "DELETE" });
    setLoading(false);
    if (!res.ok) {
      const j = await res.json().catch(() => ({}));
      alert(j.error ?? "Silinemedi");
      return;
    }
    router.refresh();
  }

  return (
    <button
      type="button"
      disabled={loading}
      onClick={() => void del()}
      className="rounded-lg border border-red-200 px-3 py-1 text-xs font-medium text-red-600 hover:bg-red-50 transition disabled:opacity-50"
    >
      Sil
    </button>
  );
}

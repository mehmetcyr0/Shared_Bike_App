"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";

export type UserRow = {
  id: string;
  email: string;
  full_name: string | null;
  phone: string | null;
  is_admin: boolean;
  balance: number;
};

export function UserEditForm({ user, currentUserId }: { user: UserRow; currentUserId: string }) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  const [msg, setMsg] = useState({ text: "", ok: true });

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setMsg({ text: "", ok: true });
    setLoading(true);
    const fd = new FormData(e.currentTarget);
    const isAdmin =
      user.id === currentUserId && user.is_admin ? true : fd.get("is_admin") === "on";
    const balance = fd.get("balance");
    const res = await fetch("/api/admin/users", {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        id: user.id,
        is_admin: isAdmin,
        balance: balance != null && balance !== "" ? Number(balance) : undefined,
        full_name: fd.get("full_name") || null,
        phone: fd.get("phone") || null,
      }),
    });
    const j = await res.json().catch(() => ({}));
    setLoading(false);
    if (!res.ok) {
      setMsg({ text: j.error ?? "Güncellenemedi", ok: false });
      return;
    }
    setMsg({ text: "Kaydedildi ✓", ok: true });
    router.refresh();
  }

  const disableAdminOff = user.id === currentUserId;

  return (
    <form
      onSubmit={(e) => void save(e)}
      className="grid items-end gap-2 border-b border-[var(--border)] px-4 py-3 last:border-0 sm:grid-cols-12"
    >
      <div className="sm:col-span-3">
        <div className="text-xs font-semibold text-[var(--foreground)]">{user.email}</div>
        <div className="text-[10px] text-[var(--text-hint)] mt-0.5">{user.id.slice(0, 12)}…</div>
      </div>
      <label className="sm:col-span-2 flex flex-col gap-1 text-xs font-medium text-[var(--text-secondary)]">
        Ad
        <input
          name="full_name"
          defaultValue={user.full_name ?? ""}
          className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-2 py-1.5 text-sm text-[var(--foreground)] focus:border-[var(--primary)] focus:outline-none"
        />
      </label>
      <label className="sm:col-span-2 flex flex-col gap-1 text-xs font-medium text-[var(--text-secondary)]">
        Telefon
        <input
          name="phone"
          defaultValue={user.phone ?? ""}
          className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-2 py-1.5 text-sm text-[var(--foreground)] focus:border-[var(--primary)] focus:outline-none"
        />
      </label>
      <label className="sm:col-span-2 flex flex-col gap-1 text-xs font-medium text-[var(--text-secondary)]">
        Bakiye (TL)
        <input
          name="balance"
          type="number"
          step="0.01"
          defaultValue={user.balance}
          className="rounded-lg border border-[var(--border)] bg-[var(--background)] px-2 py-1.5 text-sm text-[var(--foreground)] tabular-nums focus:border-[var(--primary)] focus:outline-none"
        />
      </label>
      <label className="sm:col-span-1 flex items-center gap-1.5 text-xs font-medium text-[var(--text-secondary)]">
        <input
          name="is_admin"
          type="checkbox"
          defaultChecked={user.is_admin}
          disabled={disableAdminOff && user.is_admin}
          className="h-4 w-4 rounded accent-[var(--primary)]"
        />
        Admin
      </label>
      <div className="sm:col-span-2 flex flex-col gap-1 items-start">
        <button
          type="submit"
          disabled={loading}
          className="rounded-xl px-3 py-1.5 text-xs font-semibold text-white transition disabled:opacity-50"
          style={{ background: "var(--primary)" }}
        >
          {loading ? "…" : "Kaydet"}
        </button>
        {msg.text && (
          <span className={`text-[10px] font-medium ${msg.ok ? "text-green-600" : "text-red-500"}`}>
            {msg.text}
          </span>
        )}
      </div>
    </form>
  );
}

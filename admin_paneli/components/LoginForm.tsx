"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import Image from "next/image";
import { createClient } from "@/lib/supabase/client";
import { LottieAnimation } from "@/components/LottieAnimation";

export function LoginForm({ error: initialError }: { error?: string }) {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  async function onSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError("");
    setLoading(true);
    try {
      const supabase = createClient();
      const { error: signErr } = await supabase.auth.signInWithPassword({
        email,
        password,
      });
      if (signErr) {
        setError(signErr.message);
        setLoading(false);
        return;
      }
      router.push("/dashboard");
      router.refresh();
    } catch {
      setError("Giriş başarısız");
      setLoading(false);
    }
  }

  const queryError = initialError ? messageForQuery(initialError) : "";

  return (
    <div className="flex min-h-screen">
      {/* Sol panel — animasyon */}
      <div
        className="hidden lg:flex lg:w-1/2 flex-col items-center justify-center"
        style={{ background: "linear-gradient(160deg, #1B5E20 0%, #2E7D32 55%, #388E3C 100%)" }}
      >
        {/* Animasyon — doğal oranı 1242:184, panelin tam genişliğine yayılıyor */}
        <div className="w-full px-4" style={{ aspectRatio: "1242/184" }}>
          <LottieAnimation src="/splashbike.json" className="w-full h-full" />
        </div>
        <div className="text-center text-white px-8 mt-6">
          <h2 className="text-4xl font-extrabold tracking-wide drop-shadow">Binelim</h2>
          <p className="mt-1.5 text-green-200 text-base">Daha yeşil bir dünya için!</p>
        </div>
      </div>

      {/* Sağ panel — form */}
      <div className="flex flex-1 flex-col items-center justify-center px-6 bg-[var(--background)]">
        <div className="w-full max-w-sm">
          <div className="mb-6 text-center">
            <Link
              href="/"
              className="inline-flex items-center gap-1.5 text-sm font-medium text-[var(--text-secondary)] transition hover:text-[var(--primary)]"
            >
              <span aria-hidden>←</span> Tanıtım sayfasına dön
            </Link>
          </div>
          {/* Logo */}
          <div className="flex flex-col items-center mb-8">
            <div className="bg-white rounded-2xl p-3 shadow-sm border border-[var(--border)]">
              <Image src="/logo.png" alt="Binelim" width={100} height={100} className="object-contain" />
            </div>
            <h1 className="mt-4 text-2xl font-bold text-[var(--foreground)]">Yönetim Paneli</h1>
            <p className="mt-1 text-sm text-[var(--text-secondary)]">Admin hesabınızla giriş yapın</p>
          </div>

          {/* Hata */}
          {(error || queryError) && (
            <div className="mb-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
              {error || queryError}
            </div>
          )}

          <form onSubmit={(e) => void onSubmit(e)} className="flex flex-col gap-4">
            <label className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
              E-posta
              <input
                type="email"
                autoComplete="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="admin@binelim.com"
                className="rounded-xl border border-[var(--border)] bg-white px-4 py-3 text-[var(--foreground)] placeholder:text-[var(--text-hint)] focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20 transition"
              />
            </label>
            <label className="flex flex-col gap-1.5 text-sm font-medium text-[var(--foreground)]">
              Şifre
              <input
                type="password"
                autoComplete="current-password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                className="rounded-xl border border-[var(--border)] bg-white px-4 py-3 text-[var(--foreground)] placeholder:text-[var(--text-hint)] focus:border-[var(--primary)] focus:outline-none focus:ring-2 focus:ring-[var(--primary)]/20 transition"
              />
            </label>
            <button
              type="submit"
              disabled={loading}
              className="mt-1 rounded-xl py-3 px-4 font-semibold text-white transition disabled:opacity-60 active:scale-[0.98]"
              style={{ background: loading ? "#6B7280" : "var(--primary)" }}
            >
              {loading ? "Giriş yapılıyor…" : "Giriş yap"}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}

function messageForQuery(code?: string) {
  if (code === "unauthorized") return "Bu hesap yönetici değil.";
  if (code === "config") return "Sunucu yapılandırması eksik (SUPABASE_SERVICE_ROLE_KEY).";
  return "";
}

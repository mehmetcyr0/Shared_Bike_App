import Link from "next/link";
import Image from "next/image";
import { assertAdminSession } from "@/lib/admin-session";
import { LogoutButton } from "@/components/LogoutButton";

const nav = [
  { href: "/dashboard", label: "Özet",         icon: "📊" },
  { href: "/stations",  label: "İstasyonlar",  icon: "📍" },
  { href: "/bikes",     label: "Bisikletler",  icon: "🚲" },
  { href: "/users",     label: "Kullanıcılar", icon: "👥" },
  { href: "/rentals",   label: "Kiralamalar",  icon: "🔑" },
  { href: "/topups",    label: "Ödeme Talepleri", icon: "🧾" },
  { href: "/settings",  label: "Ayarlar",      icon: "⚙️" },
];

export default async function AdminLayout({ children }: { children: React.ReactNode }) {
  await assertAdminSession();

  return (
    <div className="flex min-h-screen bg-[var(--background)]">
      {/* Sidebar */}
      <aside className="flex w-64 shrink-0 flex-col border-r border-[var(--sidebar-border)] bg-[var(--sidebar-bg)] shadow-sm">

        {/* Logo — tam yeşil arka plan */}
        <div
          className="flex flex-col items-center justify-center gap-3 px-4 py-7"
          style={{ background: "linear-gradient(160deg, #1B5E20 0%, #2E7D32 60%, #388E3C 100%)" }}
        >
          <div className="rounded-2xl bg-white/15 p-2 ring-2 ring-white/30 shadow-lg">
            <Image src="/logo.png" alt="Binelim" width={64} height={64} className="object-contain" />
          </div>
          <div className="text-center">
            <div className="text-2xl font-extrabold tracking-wide text-white drop-shadow">Binelim</div>
            <div className="text-[11px] font-semibold uppercase tracking-[0.2em] text-green-200 mt-0.5">
              Admin
            </div>
          </div>
        </div>

        {/* Nav */}
        <nav className="flex flex-1 flex-col gap-1 p-3 text-sm">
          {nav.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              className="flex items-center gap-3 rounded-xl px-3 py-2.5 font-medium text-[var(--text-secondary)] hover:bg-[var(--sidebar-hover)] hover:text-[var(--foreground)] transition-colors"
            >
              <span className="text-base leading-none w-5 text-center">{item.icon}</span>
              {item.label}
            </Link>
          ))}
        </nav>

        {/* Footer */}
        <div className="border-t border-[var(--sidebar-border)] p-3">
          <LogoutButton />
        </div>
      </aside>

      {/* İçerik */}
      <main className="min-w-0 flex-1 p-6 overflow-auto">{children}</main>
    </div>
  );
}

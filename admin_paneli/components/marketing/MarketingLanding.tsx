"use client";

import Image from "next/image";
import Link from "next/link";
import { Plus_Jakarta_Sans } from "next/font/google";
import { useEffect, useState } from "react";
import {
  AnimatePresence,
  motion,
  useMotionTemplate,
  useMotionValue,
  useMotionValueEvent,
  useReducedMotion,
  useScroll,
  useSpring,
  useTransform,
} from "framer-motion";
import { BikeIllustration } from "@/components/marketing/BikeIllustration";
import { BentoFeatureWall } from "@/components/marketing/BentoFeatureWall";
import { HeroDeviceMap } from "@/components/marketing/HeroDeviceMap";
import { NatureMotionBackdrop } from "@/components/marketing/NatureMotionBackdrop";
import { RentalPipelineSection } from "@/components/marketing/RentalPipelineSection";

const display = Plus_Jakarta_Sans({ subsets: ["latin"], display: "swap" });

const nav = [
  { href: "#ozellikler", label: "Özellikler" },
  { href: "#akis", label: "Uygulama" },
  { href: "#nasil", label: "Nasıl çalışır?" },
  { href: "#sure", label: "Sürdürülebilirlik" },
  { href: "#sss", label: "SSS" },
  { href: "#indir", label: "İndir" },
];

const trustPills = ["Canlı harita & liste", "QR ile doğrulama", "Dijital cüzdan", "Tek hesap"];

const stats = [
  { value: "12+", label: "İstasyon" },
  { value: "50+", label: "Bisiklet" },
  { value: "0₂", label: "CO₂ salımı" },
  { value: "7/24", label: "Erişilebilir" },
];

const highlightCards = [
  {
    icon: (
      <svg className="h-5 w-5 text-emerald-400" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden>
        <path strokeLinecap="round" d="M12 21s7-4.5 7-11a7 7 0 1 0-14 0c0 6.5 7 11 7 11z" />
        <circle cx="12" cy="10" r="2.2" />
      </svg>
    ),
    title: "Gerçek zamanlı",
    body: "İstasyonlar harita ve liste üzerinden senkron; yakınlığa göre sıralama.",
  },
  {
    icon: (
      <svg className="h-5 w-5 text-teal-400" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden>
        <path strokeLinecap="round" d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h2M18 14h2M14 18h6v2h-6z" />
      </svg>
    ),
    title: "Tek dokunuşla başlat",
    body: "QR okutarak kiralama akışı; aktif sürüş ve süre uygulamada görünür.",
  },
  {
    icon: (
      <svg className="h-5 w-5 text-lime-400" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden>
        <rect x="3" y="6" width="18" height="12" rx="2" />
        <path strokeLinecap="round" d="M7 10h5M12 14h2" />
      </svg>
    ),
    title: "Şeffaf kullanım",
    body: "Bakiye ve işlemler cüzdanda; son kilometre için pratik alternatif.",
  },
];

const steps = [
  { n: "1", title: "Uygulamayı açın", text: "Konumunuzu paylaşın, yakınınızdaki istasyonları listeleyin veya haritadan seçin." },
  { n: "2", title: "Bisikleti seçin", text: "Müsait aracı QR ile doğrulayın ve kiralamayı başlatın." },
  { n: "3", title: "Sürdür, bırak", text: "Yolculuğu bitirdiğinizde uygun istasyonda iade edin." },
];

const sustainMetrics = [
  { value: "~2.4 kg", label: "CO₂ / km tasarruf", desc: "Arabaya kıyasla ortalama salım farkı" },
  { value: "%100", label: "Elektriksiz", desc: "Sıfır yakıt, sıfır egzoz" },
  { value: "Son km", label: "Çözüm", desc: "Toplu taşıma bağlantısını destekler" },
  { value: "Aktif", label: "Ulaşım", desc: "Sağlıklı ve ekolojik günlük rutin" },
];

const faqs = [
  {
    q: "Uygulamayı nereden indirebilirim?",
    a: "Mobil uygulama yakında App Store ve Google Play'de yayınlanacaktır. Bu sayfayı yer imlerine ekleyerek haber alabilirsiniz.",
  },
  {
    q: "Bakiye nasıl yüklenir?",
    a: "Uygulamadaki cüzdan bölümünden IBAN ile yükleme talebi oluşturabilirsiniz. Ödeme yapıldıktan sonra admin onayıyla bakiyenize yansır.",
  },
  {
    q: "Bisiklet ne kadar süre kiralanabilir?",
    a: "Ücretlendirme dakika başı hesaplanır. Bakiyeniz bitene kadar kiralamaya devam edebilirsiniz; minimum bakiye koşulu sağlandığı sürece kiralama açık kalır.",
  },
  {
    q: "İstasyonu bulamazsam ne yapmalıyım?",
    a: "Uygulama içindeki harita ve liste görünümü gerçek zamanlı güncellenir. En yakın müsait istasyonu görüntüleyebilir ve yürüyüş yönlendirmesi alabilirsiniz.",
  },
  {
    q: "Bisikleti kaybedersem veya hasar verirse ne olur?",
    a: "Kiralama süresince bisiklet sizin sorumluluğunuzdadır. Herhangi bir sorun yaşandığında uygulama içindeki destek kanalı aracılığıyla bildirmeniz yeterlidir.",
  },
];

const techBadges = [
  { label: "Flutter", color: "from-sky-500/20 to-blue-600/10", border: "border-sky-500/25", text: "text-sky-300" },
  { label: "Next.js", color: "from-white/10 to-white/5",        border: "border-white/15",  text: "text-white/70" },
  { label: "Supabase", color: "from-emerald-500/20 to-teal-600/10", border: "border-emerald-500/25", text: "text-emerald-300" },
  { label: "ESP32 / NFC", color: "from-amber-500/20 to-orange-600/10", border: "border-amber-400/25", text: "text-amber-300" },
  { label: "OpenStreetMap", color: "from-lime-500/15 to-green-600/5", border: "border-lime-400/20", text: "text-lime-300" },
];

// ── Motion variants ──────────────────────────────────────────────
const heroContainer = {
  hidden: { opacity: 0 },
  show: { opacity: 1, transition: { staggerChildren: 0.08, delayChildren: 0.05 } },
};
const heroItem = {
  hidden: { opacity: 0, y: 24, filter: "blur(6px)" },
  show: { opacity: 1, y: 0, filter: "blur(0px)", transition: { type: "spring" as const, stiffness: 380, damping: 28 } },
};
const fadeUp = {
  hidden: { opacity: 0, y: 32 },
  show: { opacity: 1, y: 0, transition: { type: "spring" as const, stiffness: 260, damping: 32 } },
};
const staggerCards = {
  hidden: {},
  show: { transition: { staggerChildren: 0.09, delayChildren: 0.04 } },
};
const cardItem = {
  hidden: { opacity: 0, y: 18, scale: 0.97 },
  show: { opacity: 1, y: 0, scale: 1, transition: { type: "spring" as const, stiffness: 320, damping: 26 } },
};

// ── Sub-components ────────────────────────────────────────────────
function CursorGlow({ disabled }: { disabled: boolean }) {
  const mx = useMotionValue(0);
  const my = useMotionValue(0);
  const sx = useSpring(mx, { stiffness: 55, damping: 22, mass: 0.4 });
  const sy = useSpring(my, { stiffness: 55, damping: 22, mass: 0.4 });
  const background = useMotionTemplate`radial-gradient(520px circle at ${sx}px ${sy}px, rgba(52,211,153,0.16), transparent 55%)`;
  useEffect(() => {
    if (disabled) return;
    const h = (e: MouseEvent) => { mx.set(e.clientX); my.set(e.clientY); };
    window.addEventListener("mousemove", h, { passive: true });
    return () => window.removeEventListener("mousemove", h);
  }, [disabled, mx, my]);
  if (disabled) return null;
  return <motion.div aria-hidden className="pointer-events-none fixed inset-0 z-[1] mix-blend-soft-light" style={{ background }} />;
}

function StatPill({ value, label, reduce }: { value: string; label: string; reduce: boolean }) {
  return (
    <motion.div
      className="flex flex-col items-center gap-0.5 px-5 py-2"
      initial={reduce ? false : { opacity: 0, scale: 0.9 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ type: "spring", stiffness: 300, damping: 24 }}
    >
      <span className="text-xl font-extrabold tracking-tight text-white sm:text-2xl">{value}</span>
      <span className="text-[10px] font-semibold uppercase tracking-widest text-white/45 sm:text-[11px]">{label}</span>
    </motion.div>
  );
}

function FaqItem({ q, a, reduce }: { q: string; a: string; reduce: boolean }) {
  const [open, setOpen] = useState(false);
  return (
    <div className="overflow-hidden rounded-2xl border border-white/[0.08] bg-white/[0.03]">
      <button
        type="button"
        className="flex w-full items-center justify-between gap-4 px-5 py-4 text-left text-sm font-semibold text-white/90 transition hover:bg-white/[0.03] sm:px-6 sm:py-5 sm:text-base"
        onClick={() => setOpen((v) => !v)}
        aria-expanded={open}
      >
        <span>{q}</span>
        <motion.span
          animate={{ rotate: open ? 45 : 0 }}
          transition={reduce ? {} : { type: "spring", stiffness: 300, damping: 22 }}
          className="shrink-0 text-emerald-400"
        >
          <svg className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
            <path strokeLinecap="round" d="M12 5v14M5 12h14" />
          </svg>
        </motion.span>
      </button>
      <AnimatePresence initial={false}>
        {open && (
          <motion.div
            key="answer"
            initial={{ height: 0, opacity: 0 }}
            animate={{ height: "auto", opacity: 1 }}
            exit={{ height: 0, opacity: 0 }}
            transition={reduce ? {} : { duration: 0.26, ease: [0.22, 1, 0.36, 1] }}
            className="overflow-hidden"
          >
            <p className="border-t border-white/[0.06] px-5 pb-5 pt-3.5 text-sm leading-relaxed text-white/55 sm:px-6 sm:pb-6 sm:pt-4 sm:text-base">
              {a}
            </p>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

// ── Main ──────────────────────────────────────────────────────────
export function MarketingLanding() {
  const [open, setOpen] = useState(false);
  const reduce = useReducedMotion();
  const { scrollY } = useScroll();
  const [scrolled, setScrolled] = useState(false);
  useMotionValueEvent(scrollY, "change", (y) => setScrolled(y > 10));
  const lineWidth = useTransform(scrollY, [0, 560], ["0%", "100%"]);

  return (
    <div className={`${display.className} relative min-h-[100dvh] overflow-x-hidden bg-[#030806] text-white antialiased selection:bg-emerald-500/35`}>
      {/* Skip link */}
      <a href="#hero" className="fixed left-4 top-0 z-[100] -translate-y-full rounded-b-xl bg-emerald-600 px-4 py-2.5 text-sm font-semibold text-white shadow-lg transition-transform focus:translate-y-0 focus:outline-none focus:ring-2 focus:ring-emerald-300">
        İçeriğe geç
      </a>

      <NatureMotionBackdrop reduce={!!reduce} />
      <CursorGlow disabled={!!reduce} />

      {/* Scroll progress */}
      <motion.div
        aria-hidden
        className="fixed left-0 top-0 z-[60] h-[2px] origin-left bg-gradient-to-r from-emerald-400 via-teal-400 to-lime-300"
        style={{ width: lineWidth }}
      />

      {/* ── NAV ── */}
      <motion.header
        layout
        className={`sticky top-0 z-50 border-b backdrop-blur-xl transition-colors duration-300 ${scrolled ? "border-emerald-500/15 bg-[#041510]/90 shadow-[0_12px_40px_-12px_rgba(6,78,59,0.45)]" : "border-emerald-500/10 bg-[#041510]/75"}`}
        style={{ paddingTop: "max(0px, env(safe-area-inset-top))" }}
      >
        <div className="mx-auto flex max-w-6xl items-center justify-between gap-3 px-3 py-2.5 sm:gap-4 sm:px-6 sm:py-3">
          <motion.div whileHover={reduce ? {} : { scale: 1.03 }} whileTap={reduce ? {} : { scale: 0.98 }}>
            <Link href="/" className="flex min-h-[44px] items-center gap-2.5 sm:gap-3">
              <motion.span
                layout
                className="relative flex h-10 w-10 items-center justify-center rounded-xl bg-white/10 ring-1 ring-white/15 sm:h-11 sm:w-11 sm:rounded-2xl"
                whileHover={reduce ? {} : { rotate: [-1, 1, -1, 0], transition: { duration: 0.45 } }}
              >
                <Image src="/logo.png" alt="" width={36} height={36} className="object-contain sm:h-10 sm:w-10" priority />
              </motion.span>
              <span className="text-base font-bold tracking-tight sm:text-lg">Binelim</span>
            </Link>
          </motion.div>

          <nav className="hidden items-center gap-0.5 rounded-full border border-white/[0.08] bg-white/[0.04] px-1 py-1 backdrop-blur-md lg:flex">
            {nav.map((item) => (
              <a key={item.href} href={item.href} className="group relative min-h-[40px] rounded-full px-3 py-2 text-[13px] font-medium text-white/70 transition-colors hover:bg-white/[0.06] hover:text-white">
                {item.label}
                <span className="pointer-events-none absolute bottom-1 left-3 right-3 h-[2px] origin-left scale-x-0 rounded-full bg-emerald-400/90 transition-transform duration-300 ease-out group-hover:scale-x-100" />
              </a>
            ))}
          </nav>

          <div className="flex items-center gap-2">
            <motion.div whileHover={reduce ? {} : { scale: 1.04 }} whileTap={reduce ? {} : { scale: 0.97 }}>
              <Link href="/login" className="hidden min-h-[44px] items-center rounded-full border border-emerald-400/25 bg-gradient-to-b from-emerald-500/20 to-emerald-900/30 px-4 py-2.5 text-sm font-semibold text-white shadow-inner shadow-emerald-900/40 sm:inline-flex">
                Yönetici girişi
              </Link>
            </motion.div>
            <motion.button
              type="button"
              className="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-white/10 bg-white/5 lg:hidden"
              aria-label={open ? "Menüyü kapat" : "Menüyü aç"}
              aria-expanded={open}
              onClick={() => setOpen((v) => !v)}
              whileTap={reduce ? {} : { scale: 0.92 }}
            >
              <motion.span className="block" animate={{ rotate: open ? 90 : 0 }} transition={{ type: "spring", stiffness: 260, damping: 22 }}>
                <svg className="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                  {open ? (
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
                  ) : (
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 6h16M4 12h16M4 18h16" />
                  )}
                </svg>
              </motion.span>
            </motion.button>
          </div>
        </div>

        <AnimatePresence initial={false}>
          {open && (
            <motion.div
              key="mobile-nav"
              initial={{ opacity: 0, height: 0 }}
              animate={{ opacity: 1, height: "auto" }}
              exit={{ opacity: 0, height: 0 }}
              transition={{ duration: 0.28, ease: [0.22, 1, 0.36, 1] }}
              className="overflow-hidden border-t border-emerald-500/15 bg-[#041510]/98 lg:hidden"
            >
              <motion.div
                initial="hidden"
                animate="show"
                exit="hidden"
                variants={{ hidden: { transition: { staggerChildren: 0.03, staggerDirection: -1 } }, show: { transition: { staggerChildren: 0.06, delayChildren: 0.03 } } }}
                className="flex flex-col gap-0.5 px-3 py-3 sm:px-4"
              >
                {nav.map((item, i) => (
                  <motion.a
                    key={item.href}
                    href={item.href}
                    variants={{ hidden: { opacity: 0, x: -12 }, show: { opacity: 1, x: 0 } }}
                    custom={i}
                    className="min-h-[48px] rounded-xl px-3 py-3 text-base font-medium text-white/90 hover:bg-white/5 active:bg-white/10"
                    onClick={() => setOpen(false)}
                    whileTap={reduce ? {} : { scale: 0.99 }}
                  >
                    {item.label}
                  </motion.a>
                ))}
                <motion.div variants={{ hidden: { opacity: 0, y: 8 }, show: { opacity: 1, y: 0 } }}>
                  <Link href="/login" className="mt-1 block min-h-[48px] rounded-xl bg-gradient-to-r from-emerald-500 to-teal-600 px-3 py-3 text-center text-base font-semibold text-white shadow-lg shadow-emerald-950/40" onClick={() => setOpen(false)}>
                    Yönetici girişi
                  </Link>
                </motion.div>
              </motion.div>
            </motion.div>
          )}
        </AnimatePresence>
      </motion.header>

      <main className="relative z-10">
        {/* ── HERO ── */}
        <section id="hero" className="relative mx-auto max-w-6xl px-3 pb-14 pt-8 sm:px-6 sm:pb-20 sm:pt-12 lg:pb-28 lg:pt-16">
          <div className="pointer-events-none absolute left-1/2 top-0 h-[min(70vh,520px)] w-[min(100%,900px)] -translate-x-1/2 bg-[radial-gradient(ellipse_80%_60%_at_50%_-10%,rgba(16,185,129,0.18),transparent_55%)]" aria-hidden />
          <div className="grid items-center gap-10 sm:gap-12 lg:grid-cols-[minmax(0,1fr)_minmax(280px,1fr)] lg:gap-12 xl:grid-cols-[minmax(0,1fr)_minmax(320px,460px)] xl:gap-16">
            <motion.div
              className="relative mx-auto max-w-2xl text-center lg:mx-0 lg:max-w-none lg:text-left"
              variants={reduce ? { hidden: {}, show: {} } : heroContainer}
              initial="hidden"
              animate="show"
            >
              <motion.p
                variants={reduce ? {} : heroItem}
                className="inline-flex items-center gap-2 rounded-full border border-emerald-400/25 bg-emerald-500/[0.08] px-3 py-1.5 text-[10px] font-semibold uppercase tracking-[0.18em] text-emerald-100/90 sm:px-4 sm:text-xs"
              >
                <span className="inline-block h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-400" />
                Doğa dostu mobilite
              </motion.p>

              <motion.h1
                variants={reduce ? {} : heroItem}
                className="mt-5 text-balance text-[clamp(2rem,5.5vw+0.5rem,3.75rem)] font-extrabold leading-[1.05] tracking-tight text-white"
              >
                Şehri bisikletle keşfedin.
                <motion.span
                  className="mt-2 block bg-clip-text text-transparent sm:mt-3"
                  style={{ backgroundImage: "linear-gradient(90deg, #6ee7b7, #34d399, #2dd4bf, #a3e635, #6ee7b7)", backgroundSize: "220% auto" }}
                  animate={reduce ? {} : { backgroundPosition: ["0% center", "100% center", "0% center"] }}
                  transition={{ duration: 12, repeat: Infinity, ease: "linear" }}
                >
                  Paylaşım, özgürlük, verimli ulaşım.
                </motion.span>
              </motion.h1>

              <motion.div variants={reduce ? {} : heroItem} className="mt-6 flex justify-center lg:hidden">
                <BikeIllustration size="lg" className="opacity-95" animate={!reduce} />
              </motion.div>

              <motion.p
                variants={reduce ? {} : heroItem}
                className="mx-auto mt-5 max-w-xl text-pretty text-base leading-relaxed text-white/65 sm:mt-6 sm:text-lg lg:mx-0 lg:text-xl lg:leading-[1.55]"
              >
                Yakınınızdaki istasyonları görün, QR ile kilidi açın, sürenizi takip edin — harita, doğrulama ve cüzdan tek uygulamada bir araya gelir.
              </motion.p>

              <motion.div
                variants={reduce ? {} : heroItem}
                className="mx-auto mt-5 flex max-w-xl flex-wrap justify-center gap-2 lg:mx-0 lg:justify-start"
              >
                {trustPills.map((label) => (
                  <span key={label} className="rounded-full border border-white/10 bg-white/[0.04] px-3 py-1.5 text-[11px] font-medium text-white/70 backdrop-blur-sm sm:text-xs">
                    {label}
                  </span>
                ))}
              </motion.div>

              <motion.div
                variants={reduce ? {} : heroItem}
                className="mt-8 flex w-full flex-col items-stretch gap-3 sm:mt-10 sm:flex-row sm:flex-wrap sm:justify-center sm:gap-3 lg:justify-start"
              >
                <motion.a
                  href="#akis"
                  className="inline-flex min-h-[48px] w-full items-center justify-center rounded-full bg-gradient-to-r from-emerald-500 to-teal-600 px-6 py-3.5 text-sm font-bold text-white shadow-lg shadow-emerald-950/45 sm:w-auto sm:min-w-[180px] sm:px-8"
                  whileHover={reduce ? {} : { scale: 1.03, boxShadow: "0 22px 48px -12px rgba(16,185,129,0.5)" }}
                  whileTap={reduce ? {} : { scale: 0.97 }}
                >
                  Nasıl çalışır?
                </motion.a>
                <motion.a
                  href="#ozellikler"
                  className="inline-flex min-h-[48px] w-full items-center justify-center rounded-full border border-emerald-400/35 bg-emerald-500/10 px-6 py-3.5 text-sm font-semibold text-emerald-50/95 backdrop-blur sm:w-auto sm:min-w-[160px] sm:px-8"
                  whileHover={reduce ? {} : { scale: 1.02, backgroundColor: "rgba(16,185,129,0.18)", borderColor: "rgba(52,211,153,0.45)" }}
                  whileTap={reduce ? {} : { scale: 0.98 }}
                >
                  Özellikleri gör
                </motion.a>
                <motion.a
                  href="#indir"
                  className="inline-flex min-h-[48px] w-full items-center justify-center rounded-full border border-white/15 bg-white/[0.06] px-6 py-3.5 text-sm font-semibold text-white/90 sm:w-auto sm:min-w-[140px] sm:px-7"
                  whileHover={reduce ? {} : { scale: 1.02, backgroundColor: "rgba(255,255,255,0.1)" }}
                  whileTap={reduce ? {} : { scale: 0.98 }}
                >
                  Uygulamayı indir
                </motion.a>
              </motion.div>

              {/* Stats strip */}
              <motion.div
                variants={reduce ? {} : heroItem}
                className="mx-auto mt-8 flex max-w-xl divide-x divide-white/[0.08] overflow-hidden rounded-2xl border border-white/[0.07] bg-white/[0.03] backdrop-blur-md lg:mx-0"
              >
                {stats.map((s) => (
                  <StatPill key={s.label} value={s.value} label={s.label} reduce={!!reduce} />
                ))}
              </motion.div>
            </motion.div>

            <div className="relative min-w-0 lg:max-w-none">
              <div className="pointer-events-none absolute -left-1 top-1/2 z-0 hidden -translate-y-1/2 opacity-90 lg:block xl:-left-4 2xl:-left-6">
                <BikeIllustration size="lg" className="opacity-40" />
              </div>
              <HeroDeviceMap reduce={!!reduce} />
            </div>
          </div>

          {/* Highlight cards */}
          <motion.div
            className="mx-auto mt-12 grid max-w-5xl gap-4 sm:mt-16 sm:grid-cols-3 sm:gap-5 lg:mt-24"
            variants={reduce ? { hidden: {}, show: {} } : staggerCards}
            initial="hidden"
            whileInView="show"
            viewport={{ once: true, margin: "-48px" }}
          >
            {highlightCards.map((card) => (
              <motion.div
                key={card.title}
                variants={reduce ? {} : cardItem}
                whileHover={reduce ? {} : { y: -6, borderColor: "rgba(52,211,153,0.38)", transition: { type: "spring", stiffness: 400, damping: 22 } }}
                className="group flex min-h-[128px] flex-col rounded-2xl border border-white/[0.08] bg-gradient-to-b from-white/[0.06] to-white/[0.02] p-5 shadow-xl backdrop-blur-md sm:p-6"
              >
                <div className="flex items-start gap-3">
                  <div className="mt-0.5 shrink-0 rounded-xl border border-white/10 bg-white/[0.06] p-2">
                    {card.icon}
                  </div>
                  <div>
                    <h3 className="text-sm font-bold text-emerald-100 sm:text-base">{card.title}</h3>
                    <p className="mt-2 text-xs leading-relaxed text-white/55 sm:text-sm">{card.body}</p>
                  </div>
                </div>
              </motion.div>
            ))}
          </motion.div>
        </section>

        {/* ── TECH BADGES ── */}
        <section className="border-y border-white/[0.06] bg-white/[0.015] py-6">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <div className="flex flex-wrap items-center justify-center gap-2 sm:gap-3">
              <span className="mr-2 text-[10px] font-semibold uppercase tracking-widest text-white/30 sm:text-xs">
                Teknoloji
              </span>
              {techBadges.map((b) => (
                <span
                  key={b.label}
                  className={`rounded-full border ${b.border} bg-gradient-to-r ${b.color} px-3 py-1.5 text-[11px] font-semibold ${b.text} backdrop-blur-sm sm:text-xs`}
                >
                  {b.label}
                </span>
              ))}
            </div>
          </div>
        </section>

        <RentalPipelineSection reduce={!!reduce} />

        {/* ── FEATURES (BENTO) ── */}
        <section id="ozellikler" className="scroll-mt-20 border-t border-emerald-500/10 bg-gradient-to-b from-emerald-950/25 via-[#041510]/40 to-transparent py-16 sm:scroll-mt-24 sm:py-24">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <motion.div
              className="mx-auto max-w-3xl text-center md:max-w-none md:text-left"
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-72px" }}
              variants={reduce ? { hidden: {}, show: {} } : fadeUp}
            >
              <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/85 sm:text-xs">Deneyim</p>
              <h2 className="mt-3 max-w-3xl text-balance text-[clamp(1.5rem,3.5vw+0.5rem,2.75rem)] font-extrabold tracking-tight">
                Keşiften ödemeye: tek ekranda tam kontrol
              </h2>
              <p className="mt-4 max-w-2xl text-base leading-relaxed text-white/55 sm:text-lg">
                Harita üzerinde istasyonlar, QR ile kiralama, cüzdan ve aktif sürüş — bileşenler birbirine bağlı, sade bir düzen içinde.
              </p>
            </motion.div>
            <BentoFeatureWall reduce={!!reduce} />
          </div>
        </section>

        {/* ── HOW IT WORKS ── */}
        <section id="nasil" className="scroll-mt-20 py-16 sm:scroll-mt-24 sm:py-24">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <motion.div initial="hidden" whileInView="show" viewport={{ once: true, margin: "-72px" }} variants={reduce ? { hidden: {}, show: {} } : fadeUp}>
              <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/85 sm:text-xs">Süreç</p>
              <h2 className="mt-3 max-w-3xl text-balance text-[clamp(1.5rem,3.5vw+0.5rem,2.5rem)] font-extrabold tracking-tight">
                Üç adımda yolculuk
              </h2>
              <p className="mt-4 max-w-2xl text-base leading-relaxed text-white/55 sm:text-lg">
                Keşfet → QR ile doğrula → iade et.{" "}
                <a href="#akis" className="font-medium text-emerald-300/95 underline decoration-emerald-500/40 underline-offset-4 hover:text-emerald-200">
                  Dört aşamalı akış
                </a>{" "}
                için Uygulama bölümüne gidin.
              </p>
            </motion.div>
            <motion.ol
              className="mt-10 grid gap-4 sm:mt-12 sm:grid-cols-2 sm:gap-5 lg:grid-cols-3"
              variants={reduce ? { hidden: {}, show: {} } : staggerCards}
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-32px" }}
            >
              {steps.map((s, idx) => (
                <motion.li
                  key={s.n}
                  variants={reduce ? {} : cardItem}
                  className="relative flex min-h-[140px] flex-col overflow-hidden rounded-2xl border border-white/[0.08] bg-white/[0.04] p-5"
                  whileHover={reduce ? {} : { borderColor: "rgba(255,255,255,0.16)" }}
                >
                  <div className="flex items-start justify-between gap-2">
                    <motion.span
                      className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-emerald-500/25 text-sm font-black text-emerald-100"
                      animate={reduce ? {} : { scale: [1, 1.05, 1] }}
                      transition={{ duration: 2.4, repeat: Infinity, delay: idx * 0.3, ease: "easeInOut" }}
                    >
                      {s.n}
                    </motion.span>
                    <BikeIllustration size="sm" className="shrink-0 text-emerald-400/35" />
                  </div>
                  <h3 className="mt-4 text-base font-bold">{s.title}</h3>
                  <p className="mt-2 text-sm leading-relaxed text-white/50">{s.text}</p>
                  <motion.div
                    aria-hidden
                    className="pointer-events-none absolute -right-6 -top-6 h-24 w-24 rounded-full bg-emerald-500/14 blur-2xl"
                    animate={reduce ? {} : { opacity: [0.35, 0.65, 0.35], scale: [1, 1.06, 1] }}
                    transition={{ duration: 4, repeat: Infinity, delay: idx * 0.18 }}
                  />
                </motion.li>
              ))}
            </motion.ol>
          </div>
        </section>

        {/* ── SUSTAINABILITY ── */}
        <section id="sure" className="scroll-mt-20 border-y border-emerald-500/10 bg-gradient-to-b from-emerald-950/40 via-[#041510]/55 to-[#030806] py-16 sm:scroll-mt-24 sm:py-24">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <motion.div
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-72px" }}
              variants={reduce ? { hidden: {}, show: {} } : fadeUp}
              className="max-w-3xl"
            >
              <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/85 sm:text-xs">Çevre</p>
              <h2 className="mt-3 text-balance text-[clamp(1.5rem,3.5vw+0.5rem,2.5rem)] font-extrabold tracking-tight">
                Sürdürülebilir şehirler için
              </h2>
              <p className="mt-4 max-w-2xl text-base leading-relaxed text-white/60 sm:text-lg">
                Paylaşımlı bisiklet, son kilometrede trafiği hafifletir ve karbonu düşürür. Binelim bu deneyimi sade bir arayüz ve tutarlı akışlarla sunar.
              </p>
            </motion.div>

            {/* Metrics grid */}
            <motion.div
              className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-4"
              variants={reduce ? { hidden: {}, show: {} } : staggerCards}
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-32px" }}
            >
              {sustainMetrics.map((m) => (
                <motion.div
                  key={m.label}
                  variants={reduce ? {} : cardItem}
                  whileHover={reduce ? {} : { y: -4, borderColor: "rgba(52,211,153,0.28)" }}
                  className="rounded-2xl border border-emerald-500/15 bg-gradient-to-br from-emerald-950/50 to-zinc-950 p-5"
                >
                  <p className="text-2xl font-extrabold tracking-tight text-emerald-300">{m.value}</p>
                  <p className="mt-1 text-sm font-bold text-white/90">{m.label}</p>
                  <p className="mt-2 text-xs leading-relaxed text-white/45">{m.desc}</p>
                </motion.div>
              ))}
            </motion.div>

            {/* Benefit list */}
            <motion.div
              className="mt-8 rounded-2xl border border-emerald-500/20 bg-gradient-to-br from-zinc-900/80 to-zinc-950/90 p-6 sm:rounded-3xl sm:p-8"
              initial={reduce ? false : { opacity: 0, y: 14 }}
              whileInView={reduce ? {} : { opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ type: "spring", stiffness: 200, damping: 24 }}
            >
              <ul className="grid gap-3 sm:grid-cols-3 sm:gap-4">
                {[
                  { icon: "🌿", text: "Daha az emisyon, daha aktif yaşam tarzı." },
                  { icon: "🚦", text: "Şehir içi kısa geziler için pratik alternatif." },
                  { icon: "💳", text: "Dijital cüzdan ve şeffaf kullanıcı akışları." },
                ].map((item) => (
                  <li key={item.text} className="flex gap-3">
                    <span className="text-xl">{item.icon}</span>
                    <span className="text-sm leading-relaxed text-white/65">{item.text}</span>
                  </li>
                ))}
              </ul>
            </motion.div>
          </div>
        </section>

        {/* ── FAQ ── */}
        <section id="sss" className="scroll-mt-20 py-16 sm:scroll-mt-24 sm:py-24">
          <div className="mx-auto max-w-3xl px-3 sm:px-6">
            <motion.div
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-72px" }}
              variants={reduce ? { hidden: {}, show: {} } : fadeUp}
              className="mb-10 text-center"
            >
              <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/85 sm:text-xs">
                Sıkça sorulan sorular
              </p>
              <h2 className="mt-3 text-balance text-[clamp(1.5rem,3.5vw+0.5rem,2.5rem)] font-extrabold tracking-tight">
                Aklınızdaki sorular
              </h2>
            </motion.div>
            <motion.div
              className="space-y-2"
              variants={reduce ? { hidden: {}, show: {} } : staggerCards}
              initial="hidden" whileInView="show" viewport={{ once: true, margin: "-32px" }}
            >
              {faqs.map((f) => (
                <motion.div key={f.q} variants={reduce ? {} : cardItem}>
                  <FaqItem q={f.q} a={f.a} reduce={!!reduce} />
                </motion.div>
              ))}
            </motion.div>
          </div>
        </section>

        {/* ── DOWNLOAD CTA ── */}
        <section id="indir" className="scroll-mt-20 py-16 sm:scroll-mt-24 sm:py-28">
          <motion.div
            className="mx-auto max-w-5xl px-3 sm:px-6"
            initial="hidden" whileInView="show" viewport={{ once: true, margin: "-72px" }}
            variants={reduce ? { hidden: {}, show: {} } : fadeUp}
          >
            <div className="relative overflow-hidden rounded-[1.75rem] border border-emerald-400/25 bg-gradient-to-br from-emerald-950/80 via-[#062c1f]/90 to-zinc-950 p-8 shadow-[0_32px_80px_-28px_rgba(16,185,129,0.35)] sm:rounded-[2rem] sm:p-12 lg:p-14">
              <div className="pointer-events-none absolute -right-20 -top-20 h-64 w-64 rounded-full bg-emerald-500/20 blur-3xl" aria-hidden />
              <div className="pointer-events-none absolute -bottom-16 -left-12 h-48 w-48 rounded-full bg-teal-600/15 blur-3xl" aria-hidden />

              <div className="relative lg:grid lg:grid-cols-2 lg:items-center lg:gap-12">
                <div className="text-center lg:text-left">
                  <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/90 sm:text-xs">Mobil uygulama</p>
                  <h2 className="mt-3 text-balance text-[clamp(1.65rem,4vw+0.5rem,2.75rem)] font-extrabold tracking-tight">
                    Yakında App Store ve Google Play&apos;de
                  </h2>
                  <p className="mx-auto mt-4 max-w-xl text-base leading-relaxed text-white/60 sm:text-lg lg:mx-0">
                    Uygulama yayınlandığında mağaza bağlantıları burada yer alacak. Şimdiden yer imlerine ekleyerek haberdar olun.
                  </p>
                  <div className="mt-8 flex flex-col items-center gap-3 sm:flex-row sm:justify-center lg:justify-start">
                    <motion.div whileHover={reduce ? {} : { x: 3 }}>
                      <Link href="/login" className="inline-flex min-h-[48px] items-center gap-2 rounded-full border border-emerald-400/35 bg-emerald-500/15 px-6 py-3 text-sm font-semibold text-emerald-100 transition hover:bg-emerald-500/25">
                        Yönetici paneli <span aria-hidden>→</span>
                      </Link>
                    </motion.div>
                    <a href="#hero" className="text-sm font-medium text-white/45 underline decoration-white/20 underline-offset-4 transition hover:text-white/75">
                      Başa dön
                    </a>
                  </div>
                </div>

                <div className="mt-10 lg:mt-0">
                  <div className="flex flex-col gap-3 sm:flex-row sm:justify-center lg:flex-col">
                    {["App Store", "Google Play"].map((label) => (
                      <motion.span
                        key={label}
                        whileHover={reduce ? {} : { y: -4, borderColor: "rgba(52,211,153,0.45)" }}
                        className="inline-flex min-h-[60px] cursor-default items-center justify-between rounded-2xl border border-white/15 bg-white/[0.07] px-6 py-4 text-sm font-semibold text-white/55 backdrop-blur-sm"
                      >
                        <div className="flex items-center gap-3">
                          {label === "App Store" ? (
                            <svg className="h-7 w-7 text-white/50" viewBox="0 0 24 24" fill="currentColor" aria-hidden>
                              <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.8-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z" />
                            </svg>
                          ) : (
                            <svg className="h-7 w-7 text-white/50" viewBox="0 0 24 24" fill="currentColor" aria-hidden>
                              <path d="M3.18 23.76c.28.15.59.19.9.12l12.44-7.19-2.59-2.59-10.75 9.66zm-.84-20.09c-.2.27-.34.62-.34 1.05v18.56c0 .43.14.78.34 1.05l.06.06 10.4-10.4v-.24L2.4 3.61l-.06.06zM20.35 10.4l-2.95-1.7-2.88 2.88 2.88 2.88 2.95-1.7c.84-.49.84-1.28 0-1.76l-.01.4zM4.02.24C4.33.17 4.64.21 4.92.36l12.44 7.19-2.59 2.59L4.02.24z" />
                            </svg>
                          )}
                          <span className="font-bold text-white/70">{label}</span>
                        </div>
                        <span className="rounded-full bg-white/10 px-2 py-0.5 text-[9px] font-bold uppercase tracking-wider text-white/35">
                          Yakında
                        </span>
                      </motion.span>
                    ))}
                  </div>
                </div>
              </div>
            </div>
          </motion.div>
        </section>
      </main>

      {/* ── FOOTER ── */}
      <motion.footer
        className="relative z-10 border-t border-emerald-500/15 bg-[#020806]/90"
        style={{ paddingBottom: "max(1.5rem, env(safe-area-inset-bottom))" }}
        initial={{ opacity: 0 }}
        whileInView={{ opacity: 1 }}
        viewport={{ once: true }}
        transition={{ duration: 0.45 }}
      >
        <div className="mx-auto max-w-6xl px-3 pt-12 pb-8 sm:px-6">
          <div className="grid gap-10 sm:grid-cols-2 lg:grid-cols-4 lg:gap-8">
            {/* Brand */}
            <div className="lg:col-span-1">
              <Link href="/" className="flex items-center gap-3">
                <Image src="/logo.png" alt="" width={36} height={36} className="opacity-90" />
                <span className="text-base font-bold text-white/90">Binelim</span>
              </Link>
              <p className="mt-3 text-sm leading-relaxed text-white/40">
                Paylaşımlı bisiklet platformu. Şehirde yeşil ve özgür mobilite.
              </p>
              <p className="mt-4 text-xs text-white/30">© {new Date().getFullYear()} — Bitirme projesi</p>
            </div>

            {/* Ürün */}
            <div>
              <p className="text-xs font-bold uppercase tracking-widest text-white/40">Ürün</p>
              <ul className="mt-4 space-y-2.5">
                {[
                  { href: "#ozellikler", label: "Özellikler" },
                  { href: "#akis", label: "Uygulama akışı" },
                  { href: "#nasil", label: "Nasıl çalışır?" },
                  { href: "#indir", label: "İndir" },
                ].map((l) => (
                  <li key={l.href}>
                    <a href={l.href} className="text-sm text-white/50 transition hover:text-emerald-300">
                      {l.label}
                    </a>
                  </li>
                ))}
              </ul>
            </div>

            {/* Platform */}
            <div>
              <p className="text-xs font-bold uppercase tracking-widest text-white/40">Platform</p>
              <ul className="mt-4 space-y-2.5">
                {[
                  { href: "#sure", label: "Sürdürülebilirlik" },
                  { href: "#sss", label: "SSS" },
                  { href: "/login", label: "Yönetici paneli" },
                ].map((l) => (
                  <li key={l.href}>
                    <a href={l.href} className="text-sm text-white/50 transition hover:text-emerald-300">
                      {l.label}
                    </a>
                  </li>
                ))}
              </ul>
            </div>

            {/* Teknoloji */}
            <div>
              <p className="text-xs font-bold uppercase tracking-widest text-white/40">Teknoloji</p>
              <ul className="mt-4 space-y-2.5">
                {["Flutter", "Next.js 15", "Supabase", "ESP32 & NFC", "OpenStreetMap"].map((t) => (
                  <li key={t} className="text-sm text-white/40">
                    {t}
                  </li>
                ))}
              </ul>
            </div>
          </div>

          {/* Bottom bar */}
          <div className="mt-10 flex flex-col items-center justify-between gap-4 border-t border-white/[0.06] pt-6 sm:flex-row">
            <p className="text-xs text-white/30">
              Flutter · Next.js · Supabase · ESP32 ile inşa edildi
            </p>
            <div className="flex items-center gap-1 rounded-full border border-emerald-500/20 bg-emerald-950/30 px-3 py-1.5">
              <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-400" />
              <span className="text-[11px] font-medium text-emerald-300/90">Aktif geliştirme</span>
            </div>
          </div>
        </div>
      </motion.footer>
    </div>
  );
}

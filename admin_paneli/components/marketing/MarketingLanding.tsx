"use client";

import Image from "next/image";
import Link from "next/link";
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

const nav = [
  { href: "#ozellikler", label: "Özellikler" },
  { href: "#akis", label: "Uygulama" },
  { href: "#nasil", label: "Nasıl çalışır?" },
  { href: "#sure", label: "Sürdürülebilirlik" },
];

const steps = [
  { n: "1", title: "Uygulamayı açın", text: "Konumunuzu paylaşın, yakınınızdaki istasyonları listeleyin veya haritadan seçin." },
  { n: "2", title: "Bisikleti seçin", text: "Müsait aracı QR ile doğrulayın ve kiralamayı başlatın." },
  { n: "3", title: "Sürdür, bırak", text: "Yolculuğu bitirdiğinizde uygun istasyonda iade edin." },
];

const heroContainer = {
  hidden: { opacity: 0 },
  show: { opacity: 1, transition: { staggerChildren: 0.08, delayChildren: 0.05 } },
};

const heroItem = {
  hidden: { opacity: 0, y: 24, filter: "blur(6px)" },
  show: {
    opacity: 1,
    y: 0,
    filter: "blur(0px)",
    transition: { type: "spring" as const, stiffness: 380, damping: 28 },
  },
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

function CursorGlow({ disabled }: { disabled: boolean }) {
  const mx = useMotionValue(0);
  const my = useMotionValue(0);
  const sx = useSpring(mx, { stiffness: 55, damping: 22, mass: 0.4 });
  const sy = useSpring(my, { stiffness: 55, damping: 22, mass: 0.4 });
  const background = useMotionTemplate`radial-gradient(520px circle at ${sx}px ${sy}px, rgba(52,211,153,0.16), transparent 55%)`;

  useEffect(() => {
    if (disabled) return;
    const onMove = (e: MouseEvent) => {
      mx.set(e.clientX);
      my.set(e.clientY);
    };
    window.addEventListener("mousemove", onMove, { passive: true });
    return () => window.removeEventListener("mousemove", onMove);
  }, [disabled, mx, my]);

  if (disabled) return null;

  return (
    <motion.div aria-hidden className="pointer-events-none fixed inset-0 z-[1] mix-blend-soft-light" style={{ background }} />
  );
}

export function MarketingLanding() {
  const [open, setOpen] = useState(false);
  const reduce = useReducedMotion();
  const { scrollY } = useScroll();
  const [scrolled, setScrolled] = useState(false);

  useMotionValueEvent(scrollY, "change", (y) => {
    setScrolled(y > 10);
  });

  const lineWidth = useTransform(scrollY, [0, 560], ["0%", "100%"]);

  return (
    <div className="relative min-h-[100dvh] overflow-x-hidden bg-[#030806] text-white antialiased selection:bg-emerald-500/35">
      <NatureMotionBackdrop reduce={!!reduce} />
      <CursorGlow disabled={!!reduce} />


      <motion.div
        aria-hidden
        className="fixed left-0 top-0 z-[60] h-[2px] origin-left bg-gradient-to-r from-emerald-400 via-teal-400 to-lime-300"
        style={{ width: lineWidth }}
      />

      <motion.header
        layout
        className={`sticky top-0 z-50 border-b backdrop-blur-xl transition-colors duration-300 ${
          scrolled ? "border-emerald-500/15 bg-[#041510]/90 shadow-[0_12px_40px_-12px_rgba(6,78,59,0.45)]" : "border-emerald-500/10 bg-[#041510]/75"
        }`}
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

          <nav className="hidden items-center gap-0.5 md:flex">
            {nav.map((item) => (
              <a
                key={item.href}
                href={item.href}
                className="group relative min-h-[44px] px-3 py-2.5 text-sm font-medium text-white/75 transition-colors hover:text-white"
              >
                {item.label}
                <span className="pointer-events-none absolute bottom-1.5 left-3 right-3 h-[2px] origin-left scale-x-0 rounded-full bg-emerald-400/90 transition-transform duration-300 ease-out group-hover:scale-x-100" />
              </a>
            ))}
          </nav>

          <div className="flex items-center gap-2">
            <motion.div whileHover={reduce ? {} : { scale: 1.04 }} whileTap={reduce ? {} : { scale: 0.97 }}>
              <Link
                href="/login"
                className="hidden min-h-[44px] items-center rounded-full border border-emerald-400/25 bg-gradient-to-b from-emerald-500/20 to-emerald-900/30 px-4 py-2.5 text-sm font-semibold text-white shadow-inner shadow-emerald-900/40 sm:inline-flex"
              >
                Yönetici girişi
              </Link>
            </motion.div>
            <motion.button
              type="button"
              className="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-white/10 bg-white/5 md:hidden"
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
              className="overflow-hidden border-t border-emerald-500/15 bg-[#041510]/98 md:hidden"
            >
              <motion.div
                initial="hidden"
                animate="show"
                exit="hidden"
                variants={{
                  hidden: { transition: { staggerChildren: 0.03, staggerDirection: -1 } },
                  show: { transition: { staggerChildren: 0.06, delayChildren: 0.03 } },
                }}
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
                  <Link
                    href="/login"
                    className="mt-1 block min-h-[48px] rounded-xl bg-gradient-to-r from-emerald-500 to-teal-600 px-3 py-3 text-center text-base font-semibold text-white shadow-lg shadow-emerald-950/40"
                    onClick={() => setOpen(false)}
                  >
                    Yönetici girişi
                  </Link>
                </motion.div>
              </motion.div>
            </motion.div>
          )}
        </AnimatePresence>
      </motion.header>

      <main className="relative z-10">
        <section className="relative mx-auto max-w-6xl px-3 pb-12 pt-10 sm:px-6 sm:pb-16 sm:pt-16 lg:pb-24 lg:pt-24">
          <div className="grid items-center gap-8 sm:gap-10 lg:grid-cols-[minmax(0,1fr)_minmax(280px,1fr)] lg:gap-10 xl:grid-cols-[minmax(0,1fr)_minmax(320px,460px)] xl:gap-14">
            <motion.div
              className="mx-auto max-w-2xl text-center lg:mx-0 lg:max-w-none lg:text-left"
              variants={reduce ? { hidden: {}, show: {} } : heroContainer}
              initial="hidden"
              animate="show"
            >
              <motion.p
                variants={reduce ? {} : heroItem}
                className="inline-flex items-center gap-2 rounded-full border border-white/10 bg-white/[0.06] px-3 py-1.5 text-[10px] font-semibold uppercase tracking-[0.18em] text-white/65 sm:px-4 sm:text-xs"
              >
                Doğa dostu mobilite
              </motion.p>
              <motion.h1
                variants={reduce ? {} : heroItem}
                className="mt-4 text-[clamp(1.85rem,5.5vw+0.4rem,3.65rem)] font-extrabold leading-[1.06] tracking-tight text-white"
              >
                Şehri bisikletle keşfedin.
                <motion.span
                  className="mt-2 block bg-clip-text text-transparent sm:mt-3"
                  style={{
                    backgroundImage: "linear-gradient(90deg, #6ee7b7, #34d399, #2dd4bf, #a3e635, #6ee7b7)",
                    backgroundSize: "220% auto",
                  }}
                  animate={reduce ? {} : { backgroundPosition: ["0% center", "100% center", "0% center"] }}
                  transition={{ duration: 12, repeat: Infinity, ease: "linear" }}
                >
                  Paylaşım, özgürlük, verimli ulaşım.
                </motion.span>
              </motion.h1>
              <motion.div variants={reduce ? {} : heroItem} className="mt-5 flex justify-center lg:hidden">
                <BikeIllustration size="lg" className="text-emerald-300/95 opacity-95" animate={!reduce} />
              </motion.div>
              <motion.p
                variants={reduce ? {} : heroItem}
                className="mx-auto mt-4 max-w-xl text-pretty text-sm leading-relaxed text-white/60 sm:mt-5 sm:text-base lg:mx-0 lg:text-lg"
              >
                Binelim ile istasyonlardan bisiklet kiralayın; harita ve liste senkron, QR ile doğrulama ve cüzdan tek akışta.
              </motion.p>
              <motion.div
                variants={reduce ? {} : heroItem}
                className="mt-8 flex w-full flex-col items-stretch gap-3 sm:mt-10 sm:flex-row sm:justify-center sm:gap-4 lg:justify-start"
              >
                <motion.a
                  href="#akis"
                  className="inline-flex min-h-[48px] w-full items-center justify-center rounded-full bg-gradient-to-r from-emerald-500 to-teal-600 px-6 py-3.5 text-sm font-bold text-white shadow-lg shadow-emerald-950/45 sm:w-auto sm:px-8"
                  whileHover={reduce ? {} : { scale: 1.04, boxShadow: "0 22px 48px -12px rgba(16,185,129,0.5)" }}
                  whileTap={reduce ? {} : { scale: 0.97 }}
                >
                  Uygulama akışı
                </motion.a>
                <motion.a
                  href="#ozellikler"
                  className="inline-flex min-h-[48px] w-full items-center justify-center rounded-full border border-emerald-400/30 bg-emerald-500/10 px-6 py-3.5 text-sm font-semibold text-emerald-50/95 backdrop-blur sm:w-auto sm:px-8"
                  whileHover={reduce ? {} : { scale: 1.02, backgroundColor: "rgba(16,185,129,0.18)", borderColor: "rgba(52,211,153,0.45)" }}
                  whileTap={reduce ? {} : { scale: 0.98 }}
                >
                  Özellik duvarı
                </motion.a>
              </motion.div>
            </motion.div>

            <div className="relative min-w-0 lg:max-w-none">
              <div className="pointer-events-none absolute -left-1 top-1/2 z-0 hidden -translate-y-1/2 opacity-90 lg:block xl:-left-4 2xl:-left-6">
                <BikeIllustration size="lg" className="text-emerald-400/25" />
              </div>
              <HeroDeviceMap reduce={!!reduce} />
            </div>
          </div>

          <motion.div
            className="mx-auto mt-10 grid max-w-5xl gap-3 sm:mt-14 sm:grid-cols-3 sm:gap-4 lg:mt-20"
            variants={reduce ? { hidden: {}, show: {} } : staggerCards}
            initial="hidden"
            whileInView="show"
            viewport={{ once: true, margin: "-48px" }}
          >
            {[
              { k: "Anında erişim", v: "Harita ve liste ile istasyonlar elinizin altında." },
              { k: "Güvenli kullanım", v: "Hesap ve cüzdan yönetimi tek uygulamada." },
              { k: "Şehir dostu", v: "Kısa mesafelerde pratik alternatif." },
            ].map((card) => (
              <motion.div
                key={card.k}
                variants={reduce ? {} : cardItem}
                whileHover={reduce ? {} : { y: -6, borderColor: "rgba(52,211,153,0.38)", transition: { type: "spring", stiffness: 400, damping: 22 } }}
                className="group flex min-h-[120px] flex-col rounded-2xl border border-white/[0.08] bg-white/[0.04] p-4 shadow-xl backdrop-blur-md transition-shadow duration-500 sm:p-5 hover:border-emerald-500/25 hover:shadow-[0_0_36px_-10px_rgba(16,185,129,0.22)]"
              >
                <div className="flex items-center gap-2">
                  <BikeIllustration size="xs" className="shrink-0 text-emerald-400/85" />
                  <motion.div className="text-sm font-bold text-emerald-300/95" whileHover={reduce ? {} : { x: 3 }}>
                    {card.k}
                  </motion.div>
                </div>
                <p className="mt-2 text-xs leading-relaxed text-white/55 sm:text-sm">{card.v}</p>
              </motion.div>
            ))}
          </motion.div>
        </section>

        <RentalPipelineSection reduce={!!reduce} />

        <section id="ozellikler" className="scroll-mt-20 border-t border-emerald-500/10 bg-emerald-950/15 py-14 sm:scroll-mt-24 sm:py-20">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <motion.div
              className="mx-auto max-w-3xl text-center md:max-w-none md:text-left"
              initial="hidden"
              whileInView="show"
              viewport={{ once: true, margin: "-72px" }}
              variants={reduce ? { hidden: {}, show: {} } : fadeUp}
            >
              <p className="text-[10px] font-bold uppercase tracking-[0.2em] text-emerald-300/80 sm:text-xs">Arayüz ve veri</p>
              <h2 className="mt-2 text-[clamp(1.35rem,3vw+0.5rem,2.25rem)] font-extrabold tracking-tight">
                Harita, bisiklet, ödeme — tek akışta
              </h2>
              <p className="mt-3 text-sm text-white/55 sm:mt-4 sm:text-base">
                Bento ızgarası: keşif haritası, QR, cüzdan ve aktif kiralama kartı.
              </p>
            </motion.div>
            <BentoFeatureWall reduce={!!reduce} />
          </div>
        </section>

        <section id="nasil" className="scroll-mt-20 py-14 sm:scroll-mt-24 sm:py-20">
          <div className="mx-auto max-w-6xl px-3 sm:px-6">
            <motion.div
              initial="hidden"
              whileInView="show"
              viewport={{ once: true, margin: "-72px" }}
              variants={reduce ? { hidden: {}, show: {} } : fadeUp}
            >
              <h2 className="text-[clamp(1.35rem,3vw+0.5rem,2.25rem)] font-extrabold tracking-tight">Hızlı özet</h2>
              <p className="mt-3 max-w-2xl text-sm text-white/55 sm:text-base">
                Üç adım: keşfet, QR ile doğrula, iade et. &quot;Uygulama&quot; bölümünde dört aşama anlatıldı.
              </p>
            </motion.div>
            <motion.ol
              className="mt-10 grid gap-4 sm:mt-12 sm:grid-cols-2 sm:gap-5 lg:grid-cols-3"
              variants={reduce ? { hidden: {}, show: {} } : staggerCards}
              initial="hidden"
              whileInView="show"
              viewport={{ once: true, margin: "-32px" }}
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

        <section id="sure" className="scroll-mt-20 border-y border-emerald-500/10 bg-gradient-to-b from-emerald-950/35 via-[#041510]/50 to-transparent py-14 sm:scroll-mt-24 sm:py-20">
          <motion.div
            className="mx-auto grid max-w-6xl gap-8 px-3 sm:gap-12 sm:px-6 lg:grid-cols-2 lg:items-center"
            initial="hidden"
            whileInView="show"
            viewport={{ once: true, margin: "-48px" }}
            variants={reduce ? { hidden: {}, show: {} } : staggerCards}
          >
            <motion.div variants={reduce ? {} : fadeUp}>
              <h2 className="text-[clamp(1.35rem,3vw+0.5rem,2.25rem)] font-extrabold tracking-tight">Sürdürülebilir şehirler</h2>
              <p className="mt-3 text-sm leading-relaxed text-white/60 sm:text-base">
                Paylaşımlı bisiklet son kilometrede trafiği hafifletmeye yardımcı olur. Binelim bunu sade arayüz ve güvenilir akışlarla sunar.
              </p>
            </motion.div>
            <motion.div
              variants={reduce ? {} : cardItem}
              whileHover={reduce ? {} : { scale: 1.01 }}
              className="rounded-2xl border border-white/[0.08] bg-zinc-900/45 p-6 ring-1 ring-inset ring-white/[0.04] sm:rounded-3xl sm:p-8"
            >
              <ul className="space-y-3 text-sm text-white/65 sm:space-y-4">
                {[
                  "Daha az emisyon, daha aktif yaşam tarzı.",
                  "Şehir içi kısa geziler için pratik alternatif.",
                  "Dijital cüzdan ve şeffaf kullanıcı akışları.",
                ].map((line, i) => (
                  <motion.li
                    key={line}
                    className="flex gap-3"
                    initial={reduce ? false : { opacity: 0, x: -8 }}
                    whileInView={reduce ? {} : { opacity: 1, x: 0 }}
                    viewport={{ once: true }}
                    transition={{ delay: 0.06 * i, type: "spring", stiffness: 300, damping: 24 }}
                  >
                    <motion.span className="mt-0.5 inline-block text-emerald-400" whileHover={reduce ? {} : { scale: 1.15 }}>
                      ✓
                    </motion.span>
                    {line}
                  </motion.li>
                ))}
              </ul>
            </motion.div>
          </motion.div>
        </section>

        <section className="py-14 sm:py-24">
          <motion.div
            className="mx-auto max-w-4xl px-3 text-center sm:px-6"
            initial="hidden"
            whileInView="show"
            viewport={{ once: true, margin: "-72px" }}
            variants={reduce ? { hidden: {}, show: {} } : fadeUp}
          >
            <h2 className="text-[clamp(1.35rem,3vw+0.5rem,2.25rem)] font-extrabold tracking-tight">Yakında mağazalarda</h2>
            <p className="mx-auto mt-3 max-w-lg text-sm text-white/55 sm:text-base">
              Yayınlandığında mağaza bağlantıları burada olacak. Şimdilik tanıtım ve yönetim bu sayfada.
            </p>
            <motion.div
              className="mt-6 flex flex-wrap items-center justify-center gap-2 sm:mt-8 sm:gap-3"
              variants={reduce ? { hidden: {}, show: {} } : staggerCards}
              initial="hidden"
              whileInView="show"
              viewport={{ once: true, margin: "-16px" }}
            >
              {["App Store — yakında", "Google Play — yakında"].map((label) => (
                <motion.span
                  key={label}
                  variants={reduce ? {} : cardItem}
                  whileHover={reduce ? {} : { y: -3, borderColor: "rgba(52,211,153,0.4)", backgroundColor: "rgba(16,185,129,0.08)" }}
                  className="cursor-default rounded-full border border-white/15 bg-white/[0.05] px-4 py-2.5 text-[10px] font-semibold uppercase tracking-wider text-white/50 sm:px-5 sm:text-xs"
                >
                  {label}
                </motion.span>
              ))}
            </motion.div>
            <motion.div className="mt-8 sm:mt-10" whileHover={reduce ? {} : { x: 2 }}>
              <Link
                href="/login"
                className="inline-block min-h-[44px] text-sm font-medium text-emerald-300/95 underline decoration-emerald-500/45 underline-offset-4 transition hover:text-emerald-200"
              >
                Yönetici paneline git →
              </Link>
            </motion.div>
          </motion.div>
        </section>
      </main>

      <motion.footer
        className="relative z-10 border-t border-emerald-500/12 bg-[#030d08]/75 py-8 sm:py-10"
        style={{ paddingBottom: "max(1.5rem, env(safe-area-inset-bottom))" }}
        initial={{ opacity: 0 }}
        whileInView={{ opacity: 1 }}
        viewport={{ once: true }}
        transition={{ duration: 0.45 }}
      >
        <div className="mx-auto flex max-w-6xl flex-col items-center justify-between gap-6 px-3 sm:flex-row sm:px-6">
          <div className="flex flex-wrap items-center justify-center gap-2 text-center text-xs text-white/50 sm:justify-start sm:text-left sm:text-sm">
            <Image src="/logo.png" alt="" width={28} height={28} className="opacity-80 sm:h-8 sm:w-8" />
            <span>© {new Date().getFullYear()} Binelim — Bitirme projesi</span>
          </div>
          <div className="flex flex-wrap justify-center gap-4 text-xs text-zinc-500 sm:gap-6 sm:text-sm">
            <motion.a href="#akis" className="min-h-[44px] px-1 py-2 hover:text-zinc-200 sm:min-h-0" whileHover={reduce ? {} : { y: -1 }}>
              Uygulama
            </motion.a>
            <motion.a href="#ozellikler" className="min-h-[44px] px-1 py-2 hover:text-zinc-200 sm:min-h-0" whileHover={reduce ? {} : { y: -1 }}>
              Özellikler
            </motion.a>
            <motion.span whileHover={reduce ? {} : { y: -1 }} className="inline-flex min-h-[44px] items-center sm:min-h-0">
              <Link href="/login" className="px-1 py-2 hover:text-zinc-200">
                Yönetici
              </Link>
            </motion.span>
          </div>
        </div>
      </motion.footer>
    </div>
  );
}

"use client";

import { motion } from "framer-motion";
import { LottieAnimation } from "@/components/LottieAnimation";
import { BikeIllustration } from "@/components/marketing/BikeIllustration";

const stages = [
  {
    step: "01",
    title: "Harita ve liste",
    body: "OpenStreetMap üzerinde istasyonları görün; yakınlık, müsait bisiklet ve istasyon durumunu tek bakışta karşılaştırın.",
    accent: "from-emerald-500/40 to-teal-700/20",
    icon: (
      <svg className="h-6 w-6 text-emerald-100 sm:h-7 sm:w-7" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden>
        <path strokeWidth="1.6" strokeLinecap="round" d="M12 21s7-4.5 7-11a7 7 0 10-14 0c0 6.5 7 11 7 11z" />
        <circle cx="12" cy="10" r="2.2" strokeWidth="1.6" />
      </svg>
    ),
  },
  {
    step: "02",
    title: "İstasyon detayı",
    body: "İstasyona dokunun: adres, kapasite ve o anki müsait araç sayısı. Listeden veya haritadan aynı bilgiye ulaşırsınız.",
    accent: "from-teal-500/38 to-emerald-800/18",
    icon: (
      <svg className="h-6 w-6 text-teal-100 sm:h-7 sm:w-7" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden>
        <rect x="4" y="5" width="16" height="14" rx="2" strokeWidth="1.6" />
        <path strokeWidth="1.6" strokeLinecap="round" d="M8 9h8M8 12h5" />
      </svg>
    ),
  },
  {
    step: "03",
    title: "QR ile kiralama",
    body: "Seçtiğiniz bisikletin QR kodunu tarayın; kiralama başlar, aktif süreniz uygulamada görünür.",
    accent: "from-lime-500/35 to-emerald-700/15",
    icon: (
      <svg className="h-6 w-6 text-lime-100 sm:h-7 sm:w-7" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden>
        <path strokeWidth="1.6" d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4z" />
        <path strokeWidth="1.6" strokeLinecap="round" d="M14 14h2M18 14h2M14 18h6v2h-6z" />
      </svg>
    ),
  },
  {
    step: "04",
    title: "Cüzdan ve iade",
    body: "Bakiyenizden ücret düşer; talep ve onay süreçleri cüzdanda izlenir. Bitişte uygun istasyonda iade.",
    accent: "from-amber-500/32 to-emerald-900/20",
    icon: (
      <svg className="h-6 w-6 text-amber-100 sm:h-7 sm:w-7" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden>
        <rect x="3" y="6" width="18" height="12" rx="2" strokeWidth="1.6" />
        <path strokeWidth="1.6" strokeLinecap="round" d="M7 10h5" />
      </svg>
    ),
  },
];

const chartBars = [
  { label: "Tarama", px: 48, c: "from-emerald-400 to-teal-500" },
  { label: "Kiralama", px: 112, c: "from-teal-400 to-emerald-600" },
  { label: "Sürüş", px: 88, c: "from-lime-400 to-emerald-500" },
  { label: "İade", px: 68, c: "from-amber-400 to-emerald-700" },
];

function PipelineMiniChart({ reduce }: { reduce: boolean }) {
  return (
    <motion.div
      className="mt-10 rounded-2xl border border-white/[0.08] bg-gradient-to-br from-zinc-900/80 to-zinc-950 p-4 sm:mt-14 sm:rounded-3xl sm:p-8"
      initial={reduce ? false : { opacity: 0, y: 14 }}
      whileInView={reduce ? {} : { opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-32px" }}
      transition={{ type: "spring", stiffness: 180, damping: 24 }}
    >
      <div className="flex flex-col gap-5 lg:flex-row lg:items-end lg:justify-between">
        <div className="min-w-0 max-w-md">
          <p className="text-[10px] font-bold uppercase tracking-[0.2em] text-white/40">Görsel özet</p>
          <h3 className="mt-1 text-base font-bold text-white sm:text-lg">Aşama bazlı etkileşim</h3>
          <p className="mt-2 text-xs text-white/45 sm:text-sm">Dekoratif çubuklar; gerçek analitik bağlantısı yoktur.</p>
        </div>
        <div className="-mx-1 flex snap-x snap-mandatory gap-2 overflow-x-auto pb-1 sm:mx-0 sm:h-40 sm:max-w-none sm:flex-1 sm:justify-center sm:gap-3 sm:overflow-visible sm:pb-0 lg:max-w-lg">
          {chartBars.map((b, i) => (
            <div key={b.label} className="flex min-w-[4.5rem] flex-1 snap-center flex-col items-center gap-2 sm:min-w-0 sm:flex-none">
              <motion.div
                className={`relative w-full max-w-[2.75rem] rounded-t-md bg-gradient-to-t ${b.c} shadow-[0_12px_32px_-10px_rgba(16,185,129,0.38)] sm:max-w-[3rem] sm:rounded-t-lg`}
                initial={{ height: 8 }}
                whileInView={{ height: b.px }}
                viewport={{ once: true }}
                transition={{ delay: 0.06 * i, duration: 0.85, ease: [0.22, 1, 0.36, 1] }}
                style={{ maxHeight: "7rem" }}
              />
              <span className="text-[9px] font-semibold uppercase tracking-wide text-white/40 sm:text-[10px]">{b.label}</span>
            </div>
          ))}
        </div>
      </div>
    </motion.div>
  );
}

function StageCard({
  s,
  i,
  reduce,
  compact,
}: {
  s: (typeof stages)[0];
  i: number;
  reduce: boolean;
  compact?: boolean;
}) {
  return (
    <motion.article
      className={`relative rounded-2xl border border-white/[0.08] bg-zinc-900/45 shadow-xl backdrop-blur-md ${
        compact ? "p-4 pt-10" : "p-4 pt-10 sm:p-5 sm:pt-12"
      }`}
      initial={reduce ? false : { opacity: 0, y: 20 }}
      whileInView={reduce ? {} : { opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-8%" }}
      transition={{ delay: 0.06 * i, type: "spring", stiffness: 220, damping: 24 }}
      whileHover={reduce ? {} : { y: -5, borderColor: "rgba(52,211,153,0.32)", boxShadow: "0 20px 40px -24px rgba(16,185,129,0.2)" }}
    >
      <div
        className={`absolute left-1/2 top-0 flex h-10 w-10 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-xl border border-white/10 bg-gradient-to-br shadow-lg sm:h-11 sm:w-11 sm:rounded-2xl ${s.accent}`}
      >
        {s.icon}
      </div>
      <span className="text-[9px] font-black uppercase tracking-widest text-emerald-300/75 sm:text-[10px]">{s.step}</span>
      <h3 className="mt-1.5 text-sm font-bold text-white sm:mt-2 sm:text-base">{s.title}</h3>
      <p className="mt-1.5 text-[11px] leading-relaxed text-white/45 sm:mt-2 sm:text-xs">{s.body}</p>
    </motion.article>
  );
}

export function RentalPipelineSection({ reduce }: { reduce: boolean }) {
  return (
    <section id="akis" className="scroll-mt-20 border-y border-emerald-500/10 bg-gradient-to-b from-[#041510]/92 via-[#030806] to-transparent py-14 sm:scroll-mt-24 sm:py-20 lg:py-28">
      <div className="mx-auto max-w-6xl px-3 sm:px-6">
        <motion.div
          className="mx-auto max-w-3xl px-1 text-center sm:px-0"
          initial="hidden"
          whileInView="show"
          viewport={{ once: true, margin: "-64px" }}
          variants={{
            hidden: { opacity: 0, y: 24 },
            show: { opacity: 1, y: 0, transition: { type: "spring", stiffness: 200, damping: 26 } },
          }}
        >
          <p className="text-[10px] font-bold uppercase tracking-[0.22em] text-emerald-300/80 sm:text-xs">Uygulama mantığı</p>
          <h2 className="mt-2 text-[clamp(1.35rem,4vw+0.6rem,2.5rem)] font-extrabold leading-tight tracking-tight text-white">
            Haritadan bisiklete, bisikletten güvenli iadeye
          </h2>
          <p className="mt-3 text-sm leading-relaxed text-white/50 sm:mt-4 sm:text-base">
            Keşfet → seç → doğrula → sür → öde ve kapat. Aşağıdaki hat uygulamadaki karşılığı özetler.
          </p>
        </motion.div>

        <motion.div
          className="relative mx-auto mt-10 max-w-3xl overflow-hidden rounded-2xl border border-white/10 bg-gradient-to-r from-zinc-900/90 via-zinc-900 to-zinc-950 px-3 py-5 sm:mt-14 sm:rounded-3xl sm:px-8 sm:py-6"
          initial={reduce ? false : { opacity: 0, scale: 0.98 }}
          whileInView={reduce ? {} : { opacity: 1, scale: 1 }}
          viewport={{ once: true, margin: "-32px" }}
          transition={{ type: "spring", stiffness: 180, damping: 22 }}
        >
          <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_25%_0%,rgba(16,185,129,0.14),transparent_55%),radial-gradient(ellipse_at_90%_100%,rgba(45,212,191,0.1),transparent_45%)]" />
          <div className="relative flex flex-col items-center gap-4 text-center sm:flex-row sm:justify-between sm:text-left">
            <div className="max-w-md px-1">
              <h3 className="text-base font-semibold text-zinc-100 sm:text-lg">Hareket hissi</h3>
              <p className="mt-1 text-xs text-zinc-500 sm:text-sm">Lottie animasyonu giriş ekranıyla uyumludur.</p>
            </div>
            <div className="w-full max-w-[240px] sm:max-w-[300px] lg:max-w-[320px]" style={{ aspectRatio: "1242/184" }}>
              <LottieAnimation src="/splashbike.json" className="h-full w-full" speed={0.55} loopDelay={400} />
            </div>
          </div>
        </motion.div>

        <div className="relative mt-12 hidden lg:block">
          <div className="absolute left-[6%] right-[6%] top-[2.25rem] h-0.5 overflow-hidden rounded-full bg-white/[0.06]">
            <motion.div
              className="h-full w-full origin-left bg-gradient-to-r from-emerald-400 via-teal-400 to-lime-300"
              initial={{ scaleX: 0 }}
              whileInView={{ scaleX: 1 }}
              viewport={{ once: true, margin: "-18%" }}
              transition={{ duration: 1.25, ease: [0.22, 1, 0.36, 1] }}
            />
          </div>
          <div className="grid grid-cols-4 gap-3 xl:gap-4">
            {stages.map((s, i) => (
              <StageCard key={s.step} s={s} i={i} reduce={reduce} />
            ))}
          </div>
        </div>

        <div className="mt-10 hidden grid-cols-2 gap-3 sm:gap-4 md:grid lg:hidden">
          {stages.map((s, i) => (
            <StageCard key={s.step} s={s} i={i} reduce={reduce} compact />
          ))}
        </div>

        <ol className="mt-10 space-y-3 md:hidden">
          {stages.map((s, i) => (
            <motion.li
              key={s.step}
              className="flex min-h-[52px] gap-3 rounded-2xl border border-white/[0.08] bg-zinc-900/45 p-3.5"
              initial={reduce ? false : { opacity: 0, x: -10 }}
              whileInView={reduce ? {} : { opacity: 1, x: 0 }}
              viewport={{ once: true, margin: "-4%" }}
              transition={{ delay: 0.05 * i }}
            >
              <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl border border-white/10 bg-gradient-to-br ${s.accent}`}>
                {s.icon}
              </div>
              <div className="min-w-0">
                <span className="text-[9px] font-black uppercase tracking-widest text-emerald-300/75">{s.step}</span>
                <h3 className="text-sm font-bold text-white">{s.title}</h3>
                <p className="mt-1 text-[11px] leading-relaxed text-white/45">{s.body}</p>
              </div>
            </motion.li>
          ))}
        </ol>

        <PipelineMiniChart reduce={reduce} />

        <motion.div
          className="mt-10 overflow-hidden rounded-2xl border border-white/[0.07] bg-gradient-to-r from-white/[0.04] via-transparent to-white/[0.03] px-3 py-4 sm:mt-12 sm:rounded-2xl sm:px-6 sm:py-5"
          initial={reduce ? false : { opacity: 0 }}
          whileInView={reduce ? {} : { opacity: 1 }}
          viewport={{ once: true }}
        >
          <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-start gap-3 sm:items-center">
              <BikeIllustration size="md" className="shrink-0 text-emerald-300/95" animate={!reduce} />
              <div>
                <h3 className="text-sm font-bold text-white">Filo görünümü</h3>
                <p className="text-xs text-white/40">Durum ve kod uygulamada listelenir.</p>
              </div>
            </div>
            <div className="flex flex-wrap gap-2">
              {[
                { id: "B-204", st: "Müsait", ok: true },
                { id: "B-118", st: "Kiralık", ok: false },
                { id: "B-092", st: "Müsait", ok: true },
                { id: "B-077", st: "Servis", ok: false },
              ].map((b, j) => (
                <motion.div
                  key={b.id}
                  className="flex min-h-[44px] min-w-0 flex-1 basis-[calc(50%-0.25rem)] items-center gap-2 rounded-xl border border-white/10 bg-zinc-950/50 px-2.5 py-2 sm:flex-none sm:basis-auto sm:px-3"
                  whileHover={reduce ? {} : { scale: 1.04, borderColor: "rgba(52,211,153,0.38)" }}
                  initial={reduce ? false : { opacity: 0, y: 6 }}
                  whileInView={reduce ? {} : { opacity: 1, y: 0 }}
                  viewport={{ once: true }}
                  transition={{ delay: 0.04 * j }}
                >
                  <BikeIllustration size="xs" className="shrink-0 text-emerald-300/85" />
                  <div className="min-w-0 text-[10px] leading-tight sm:text-[11px]">
                    <div className="truncate font-bold text-white/90">{b.id}</div>
                    <div className={b.ok ? "text-emerald-300/90" : "text-amber-200/85"}>{b.st}</div>
                  </div>
                </motion.div>
              ))}
            </div>
          </div>
        </motion.div>
      </div>
    </section>
  );
}

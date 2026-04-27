"use client";

import { motion } from "framer-motion";
import { GoogleStyleMapCanvas } from "@/components/marketing/GoogleStyleMapCanvas";
import { BikeIllustration } from "@/components/marketing/BikeIllustration";

export function BentoFeatureWall({ reduce }: { reduce: boolean }) {
  return (
    <div className="mt-10 grid grid-cols-1 gap-3 sm:mt-14 sm:gap-4 lg:grid-cols-12 lg:grid-rows-[auto_auto_auto]">
      <motion.div
        className="relative min-h-[260px] overflow-hidden rounded-2xl border border-zinc-800/90 bg-gradient-to-br from-zinc-900 to-zinc-950 p-4 sm:min-h-[300px] sm:rounded-3xl sm:p-6 lg:col-span-8 lg:row-span-2 lg:row-start-1"
        initial={reduce ? false : { opacity: 0, y: 20 }}
        whileInView={reduce ? {} : { opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-48px" }}
        transition={{ type: "spring", stiffness: 200, damping: 24 }}
        whileHover={reduce ? {} : { borderColor: "rgba(63, 63, 70, 0.95)" }}
      >
        <div className="pointer-events-none absolute -right-10 -top-10 h-40 w-40 rounded-full bg-emerald-600/10 blur-3xl" />
        <div className="pointer-events-none absolute bottom-0 left-0 h-32 w-48 rounded-full bg-zinc-800/30 blur-3xl" />
        <div className="relative z-[1] flex min-h-[220px] flex-col sm:min-h-[240px]">
          <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between sm:gap-4">
            <div className="min-w-0">
              <h3 className="text-lg font-bold text-white sm:text-xl">Keşif modu</h3>
              <p className="mt-1 max-w-prose text-xs leading-relaxed text-white/50 sm:text-sm">
                Google Haritalar tarzı özet görünüm: su, yollar ve işaretler. Veri OSM; görünüm tanıtım amaçlıdır.
              </p>
            </div>
            <span className="w-fit shrink-0 rounded-full border border-white/10 bg-white/[0.06] px-2.5 py-1 text-[9px] font-bold uppercase tracking-wider text-white/65 sm:px-3 sm:text-[10px]">
              OSM
            </span>
          </div>

          <div className="relative mt-4 min-h-[180px] flex-1 sm:mt-5 sm:min-h-[200px] lg:min-h-0">
            <GoogleStyleMapCanvas reduce={reduce} className="h-full min-h-[180px] w-full rounded-xl sm:min-h-[200px] sm:rounded-2xl">
              {[
                { x: 30, y: 44, label: "A", bikes: 4 },
                { x: 54, y: 58, label: "B", bikes: 1 },
                { x: 76, y: 36, label: "C", bikes: 7 },
              ].map((m, i) => (
                <motion.div
                  key={m.label}
                  className="absolute flex -translate-x-1/2 -translate-y-1/2 flex-col items-center"
                  style={{ left: `${m.x}%`, top: `${m.y}%` }}
                  animate={reduce ? {} : { y: [0, -2, 0] }}
                  transition={{ duration: 2.6, repeat: Infinity, delay: i * 0.3, ease: "easeInOut" }}
                >
                  <div className="flex h-8 w-8 items-center justify-center rounded-full border-2 border-white bg-emerald-600 text-[10px] font-black text-white shadow-lg ring-2 ring-black/10 sm:h-9 sm:w-9 sm:text-xs">
                    {m.label}
                  </div>
                  <span className="mt-0.5 rounded border border-black/10 bg-white/95 px-1 py-0.5 text-[8px] font-semibold text-zinc-700 shadow sm:text-[9px]">
                    {m.bikes} bisiklet
                  </span>
                </motion.div>
              ))}
            </GoogleStyleMapCanvas>
            <div className="pointer-events-none absolute bottom-2 left-2 right-2 flex items-center justify-between rounded-lg border border-black/10 bg-white/90 px-2 py-1.5 text-[9px] font-semibold text-zinc-700 shadow-md sm:bottom-3 sm:left-3 sm:right-3 sm:rounded-xl sm:px-3 sm:py-2 sm:text-[10px]">
              <span className="truncate">Liste ↔ Harita</span>
              <span className="shrink-0 text-emerald-700">Senkron</span>
            </div>
          </div>
        </div>
      </motion.div>

      <motion.div
        className="rounded-2xl border border-white/[0.08] bg-gradient-to-br from-emerald-950/40 to-zinc-950 p-4 sm:rounded-3xl sm:p-6 lg:col-span-4 lg:col-start-9 lg:row-start-1"
        initial={reduce ? false : { opacity: 0, y: 20 }}
        whileInView={reduce ? {} : { opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-32px" }}
        transition={{ delay: 0.05, type: "spring", stiffness: 200, damping: 24 }}
        whileHover={reduce ? {} : { y: -3 }}
      >
        <h3 className="text-base font-bold text-white sm:text-lg">QR doğrulama</h3>
        <p className="mt-1 text-xs text-white/45 sm:text-sm">Kamera ile tarama; eşleşme anında.</p>
        <div className="relative mx-auto mt-4 aspect-square w-full max-w-[120px] sm:mt-5 sm:max-w-[140px]">
          <motion.div
            className="absolute inset-0 rounded-xl border-2 border-dashed border-emerald-400/50 sm:rounded-2xl"
            animate={reduce ? {} : { opacity: [0.45, 1, 0.45], scale: [0.98, 1, 0.98] }}
            transition={{ duration: 2.2, repeat: Infinity }}
          />
          <div className="absolute inset-2.5 rounded-lg bg-white p-1.5 shadow-inner sm:inset-3 sm:rounded-xl sm:p-2">
            <div className="grid h-full w-full grid-cols-5 grid-rows-5 gap-0.5">
              {Array.from({ length: 25 }).map((_, i) => (
                <div
                  key={i}
                  className={`rounded-sm ${[0, 4, 6, 8, 12, 16, 18, 20, 24].includes(i) ? "bg-[#0f172a]" : i % 3 === 0 ? "bg-[#0f172a]" : "bg-white"}`}
                />
              ))}
            </div>
          </div>
          <div className="absolute -bottom-0.5 left-1/2 -translate-x-1/2 rounded-full bg-emerald-600 px-2 py-0.5 text-[8px] font-bold text-white shadow sm:text-[9px]">
            Tara
          </div>
        </div>
      </motion.div>

      <motion.div
        className="rounded-2xl border border-white/[0.08] bg-gradient-to-br from-zinc-800/50 to-zinc-950 p-4 sm:rounded-3xl sm:p-6 lg:col-span-2 lg:col-start-9 lg:row-start-2"
        initial={reduce ? false : { opacity: 0, y: 16 }}
        whileInView={reduce ? {} : { opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-32px" }}
        transition={{ delay: 0.1, type: "spring", stiffness: 200, damping: 24 }}
        whileHover={reduce ? {} : { y: -3 }}
      >
        <h3 className="text-sm font-bold text-white sm:text-base">Cüzdan</h3>
        <p className="mt-1 text-[11px] text-white/40 sm:text-xs">Bakiye ve talepler.</p>
        <div className="mt-3 space-y-2 rounded-xl border border-white/10 bg-zinc-950/60 p-2.5 sm:mt-4 sm:rounded-2xl sm:p-3">
          <div className="flex items-center justify-between text-[10px] text-white/40 sm:text-[11px]">
            <span>Bakiye</span>
            <span className="rounded-full bg-emerald-500/25 px-1.5 py-0.5 text-[8px] font-bold text-emerald-100 sm:px-2 sm:text-[9px]">Aktif</span>
          </div>
          <div className="text-xl font-black tracking-tight text-white sm:text-2xl">
            124,50 <span className="text-sm font-bold text-white/35">₺</span>
          </div>
          <div className="h-1.5 overflow-hidden rounded-full bg-white/10">
            <motion.div
              className="h-full rounded-full bg-gradient-to-r from-emerald-400 via-teal-400 to-lime-400"
              initial={{ width: "0%" }}
              whileInView={{ width: "72%" }}
              viewport={{ once: true }}
              transition={{ duration: 1.1, ease: [0.22, 1, 0.36, 1] }}
            />
          </div>
          <p className="text-[9px] text-white/35 sm:text-[10px]">Örnek arayüz.</p>
        </div>
      </motion.div>

      <motion.div
        className="rounded-2xl border border-white/[0.08] bg-gradient-to-br from-white/[0.06] to-transparent p-4 sm:rounded-3xl sm:p-6 lg:col-span-2 lg:col-start-11 lg:row-start-2"
        initial={reduce ? false : { opacity: 0, y: 16 }}
        whileInView={reduce ? {} : { opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-32px" }}
        transition={{ delay: 0.12, type: "spring", stiffness: 200, damping: 24 }}
        whileHover={reduce ? {} : { y: -3 }}
      >
        <h3 className="text-sm font-bold text-white sm:text-base">Aktif kiralama</h3>
        <p className="mt-1 text-[11px] text-white/40 sm:text-xs">Süre ve durum.</p>
        <div className="mt-3 flex min-h-[52px] items-center gap-2.5 rounded-xl border border-emerald-500/35 bg-emerald-950/30 p-2.5 sm:mt-4 sm:gap-3 sm:rounded-2xl sm:p-3">
          <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-lg bg-emerald-500/25 ring-1 ring-white/10 sm:h-12 sm:w-12 sm:rounded-xl">
            <BikeIllustration size="sm" className="text-emerald-100" />
          </div>
          <div className="min-w-0 flex-1">
            <div className="text-[10px] font-bold text-emerald-100/95 sm:text-[11px]">B-204 · Kiralık</div>
            <div className="mt-0.5 flex items-baseline gap-1 font-mono text-base font-black text-white sm:text-lg">
              <motion.span animate={reduce ? {} : { opacity: [1, 0.55, 1] }} transition={{ duration: 1.8, repeat: Infinity }}>
                18:42
              </motion.span>
              <span className="text-[10px] font-semibold text-white/30 sm:text-xs">süre</span>
            </div>
          </div>
        </div>
      </motion.div>

      <motion.div
        className="flex flex-col justify-center rounded-2xl border border-white/[0.08] bg-gradient-to-br from-emerald-950/35 to-zinc-950 p-4 sm:rounded-3xl sm:p-6 lg:col-span-4 lg:col-start-9 lg:row-start-3"
        initial={reduce ? false : { opacity: 0, y: 16 }}
        whileInView={reduce ? {} : { opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-32px" }}
        transition={{ delay: 0.16, type: "spring", stiffness: 200, damping: 24 }}
      >
        <h3 className="text-base font-bold text-white sm:text-lg">Profil ve güvenlik</h3>
        <p className="mt-2 text-xs leading-relaxed text-white/45 sm:text-sm">
          Oturum ve şifre sıfırlama mobil uygulamada; admin paneli operasyon içindir.
        </p>
        <ul className="mt-3 flex flex-wrap gap-1.5 sm:mt-4 sm:gap-2">
          {["Supabase Auth", "RLS", "Deep link"].map((tag) => (
            <li
              key={tag}
              className="rounded-full border border-white/10 bg-white/[0.04] px-2 py-0.5 text-[9px] font-semibold uppercase tracking-wide text-white/50 sm:px-3 sm:py-1 sm:text-[10px]"
            >
              {tag}
            </li>
          ))}
        </ul>
      </motion.div>
    </div>
  );
}

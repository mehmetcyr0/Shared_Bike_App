"use client";

import { motion } from "framer-motion";
import { GoogleMapPin, GoogleStyleMapCanvas } from "@/components/marketing/GoogleStyleMapCanvas";

const stations = [
  { x: 24, y: 56, label: "Kampüs", bikes: 5 },
  { x: 50, y: 34, label: "Merkez", bikes: 2 },
  { x: 74, y: 60, label: "Sahil", bikes: 8 },
];

export function HeroDeviceMap({ reduce }: { reduce: boolean }) {
  return (
    <motion.div
      className="relative mx-auto w-full max-w-[min(100%,420px)] lg:mx-0 lg:max-w-none"
      initial={reduce ? false : { opacity: 0, y: 32, rotateX: 6 }}
      whileInView={reduce ? {} : { opacity: 1, y: 0, rotateX: 0 }}
      viewport={{ once: true, margin: "-24px" }}
      transition={{ type: "spring", stiffness: 120, damping: 22, delay: 0.08 }}
      style={{ perspective: 1000 }}
    >
      <div className="relative rounded-[1.75rem] border border-white/[0.1] bg-gradient-to-b from-zinc-800/90 to-zinc-950/95 p-1.5 shadow-[0_28px_80px_-28px_rgba(0,0,0,0.65)] ring-1 ring-white/[0.05] sm:rounded-[2.5rem] sm:p-2">
        <div className="absolute left-1/2 top-1.5 z-20 h-4 w-20 -translate-x-1/2 rounded-full bg-black/55 backdrop-blur sm:top-2 sm:h-5 sm:w-24" aria-hidden />
        <div className="relative overflow-hidden rounded-[1.35rem] bg-zinc-950 shadow-inner shadow-black/50 sm:rounded-[2rem]">
          <div className="relative z-10 flex items-center justify-between px-3 pb-0.5 pt-2.5 text-[9px] font-semibold uppercase tracking-wider text-white/40 sm:px-5 sm:pb-1 sm:pt-3 sm:text-[10px]">
            <span>9:41</span>
            <span className="rounded-full bg-emerald-600/25 px-1.5 py-0.5 text-[8px] font-bold text-emerald-100 sm:px-2 sm:text-[9px]">Canlı</span>
            <span>5G</span>
          </div>

          <div className="relative mx-1.5 mb-2 mt-0.5 aspect-[10/11] sm:mx-2 sm:mb-3 sm:mt-1">
            <GoogleStyleMapCanvas reduce={reduce} className="h-full w-full rounded-xl sm:rounded-2xl">
              <motion.div
                className="absolute left-[46%] top-[50%] z-20 flex -translate-x-1/2 -translate-y-1/2 flex-col items-center"
                animate={reduce ? {} : { y: [0, -2, 0] }}
                transition={{ duration: 3, repeat: Infinity, ease: "easeInOut" }}
              >
                <div className="relative flex h-3.5 w-3.5 items-center justify-center sm:h-4 sm:w-4">
                  <span className="absolute inline-flex h-full w-full rounded-full bg-[#4285F4] opacity-35 blur-[5px]" />
                  <span className="absolute h-6 w-6 rounded-full border-2 border-white bg-[#4285F4]/20 sm:h-7 sm:w-7" />
                  <span className="relative h-2.5 w-2.5 rounded-full border-[2px] border-white bg-[#4285F4] shadow sm:h-3 sm:w-3" />
                </div>
                <span className="mt-1 rounded-md bg-zinc-900/90 px-1.5 py-0.5 text-[8px] font-semibold text-white shadow ring-1 ring-white/10 sm:mt-1.5 sm:px-2 sm:text-[9px]">
                  Konumunuz
                </span>
              </motion.div>

              {stations.map((p, i) => (
                <motion.div
                  key={p.label}
                  className="absolute z-[8] flex -translate-x-1/2 -translate-y-full flex-col items-center"
                  style={{ left: `${p.x}%`, top: `${p.y}%` }}
                  initial={reduce ? false : { opacity: 0, scale: 0.75 }}
                  whileInView={reduce ? {} : { opacity: 1, scale: 1 }}
                  viewport={{ once: true }}
                  transition={{ delay: 0.1 + i * 0.07, type: "spring", stiffness: 280, damping: 22 }}
                >
                  <div className="mb-0.5 max-w-[5.5rem] rounded-md border border-black/10 bg-white px-1 py-0.5 text-center text-[8px] font-bold leading-tight text-zinc-800 shadow-md ring-1 ring-black/5 sm:max-w-none sm:rounded-lg sm:px-2 sm:py-1 sm:text-[9px]">
                    {p.label}
                    <span className="block font-semibold text-zinc-500 sm:inline sm:ml-1">{p.bikes} bisiklet</span>
                  </div>
                  <GoogleMapPin className="h-7 w-auto drop-shadow-md sm:h-9" />
                </motion.div>
              ))}
            </GoogleStyleMapCanvas>
            <div className="pointer-events-none absolute inset-x-0 bottom-0 h-[26%] bg-gradient-to-t from-zinc-950 via-zinc-950/50 to-transparent sm:h-[28%]" />
          </div>

          <div className="relative z-10 -mt-1 space-y-1.5 px-2 pb-3 sm:-mt-2 sm:space-y-2 sm:px-3 sm:pb-4">
            <div className="flex items-center justify-between text-[10px] font-bold text-white/50 sm:text-[11px]">
              <span>Yakın istasyonlar</span>
              <span className="text-blue-300/90">Harita</span>
            </div>
            {[
              { name: "Merkez İstasyon", dist: "240 m", bikes: 2, hot: true },
              { name: "Kampüs Kapısı", dist: "480 m", bikes: 5, hot: false },
            ].map((row, idx) => (
              <motion.div
                key={row.name}
                className="flex min-h-[44px] items-center gap-2 rounded-lg border border-white/[0.08] bg-zinc-900/80 px-2 py-2 ring-1 ring-white/[0.03] sm:gap-3 sm:rounded-xl sm:px-3 sm:py-2.5"
                whileHover={reduce ? {} : { borderColor: "rgba(96,165,250,0.35)" }}
                initial={reduce ? false : { opacity: 0, x: 12 }}
                whileInView={reduce ? {} : { opacity: 1, x: 0 }}
                viewport={{ once: true }}
                transition={{ delay: 0.28 + idx * 0.06 }}
              >
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-gradient-to-br from-blue-500/25 to-indigo-600/20 text-sm ring-1 ring-white/10 sm:h-10 sm:w-10 sm:rounded-xl sm:text-lg">
                  📍
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-1 sm:gap-2">
                    <span className="truncate text-[11px] font-bold text-white sm:text-xs">{row.name}</span>
                    {row.hot && (
                      <span className="shrink-0 rounded-full bg-amber-500/20 px-1 py-0.5 text-[7px] font-bold uppercase tracking-wide text-amber-200 sm:px-1.5 sm:text-[8px]">
                        Yoğun
                      </span>
                    )}
                  </div>
                  <div className="mt-0.5 flex flex-wrap items-center gap-1.5 text-[9px] text-white/45 sm:text-[10px]">
                    <span>{row.dist}</span>
                    <span className="text-sky-300/90">{row.bikes} müsait</span>
                  </div>
                </div>
                <motion.span
                  className="shrink-0 rounded-md bg-blue-500/25 px-1.5 py-1 text-[9px] font-bold text-blue-100 ring-1 ring-emerald-400/30 sm:rounded-lg sm:px-2 sm:text-[10px]"
                  animate={reduce ? {} : { opacity: [0.75, 1, 0.75] }}
                  transition={{ duration: 2, repeat: Infinity, delay: idx * 0.2 }}
                >
                  Git
                </motion.span>
              </motion.div>
            ))}
          </div>
        </div>
      </div>

      <motion.div
        className="pointer-events-none absolute -right-0.5 top-[16%] z-30 hidden rounded-xl border border-white/10 bg-zinc-950/90 px-2.5 py-1.5 text-[9px] font-semibold text-white shadow-xl backdrop-blur sm:block sm:rounded-2xl sm:px-3 sm:py-2 sm:text-[10px] lg:-right-3"
        animate={reduce ? {} : { y: [0, -4, 0] }}
        transition={{ duration: 4, repeat: Infinity, ease: "easeInOut" }}
      >
        <div className="text-[8px] uppercase tracking-wider text-white/40 sm:text-[9px]">Açık istasyon</div>
        <div className="text-xs font-black text-sky-300 sm:text-sm">12</div>
      </motion.div>
      <motion.div
        className="pointer-events-none absolute -left-1 bottom-[22%] z-30 hidden max-w-[9.5rem] rounded-xl border border-blue-500/25 bg-zinc-950/92 px-2.5 py-1.5 text-[9px] text-white/85 shadow-xl backdrop-blur sm:block sm:max-w-[10rem] sm:rounded-2xl sm:px-3 sm:py-2 sm:text-[10px] lg:-left-5"
        initial={reduce ? false : { opacity: 0, x: -10 }}
        whileInView={reduce ? {} : { opacity: 1, x: 0 }}
        viewport={{ once: true }}
        transition={{ delay: 0.4, type: "spring", stiffness: 200, damping: 20 }}
      >
        <span className="font-bold text-emerald-200">Gerçek zamanlı</span>
        <p className="mt-0.5 leading-snug text-white/50">Harita ve liste aynı veriyi gösterir.</p>
      </motion.div>
    </motion.div>
  );
}

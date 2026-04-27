"use client";

type Props = { reduce: boolean };

/**
 * Teknolojik arka plan: CSS grid + aurora + tarama çizgisi (SSR ile uyumlu).
 * `reduce` true iken animasyon sınıfları eklenmez.
 */
export function NatureMotionBackdrop({ reduce }: Props) {
  const on = !reduce;

  return (
    <div aria-hidden className="pointer-events-none fixed inset-0 z-0 overflow-hidden bg-[#020807]">
      {/* hareketli ızgara */}
      <div
        className={
          on
            ? "absolute inset-0 opacity-[0.45] motion-safe:animate-tech-grid [background-image:linear-gradient(rgba(16,185,129,0.08)_1px,transparent_1px),linear-gradient(90deg,rgba(16,185,129,0.06)_1px,transparent_1px)] [background-size:56px_56px]"
            : "absolute inset-0 opacity-[0.35] [background-image:linear-gradient(rgba(16,185,129,0.06)_1px,transparent_1px),linear-gradient(90deg,rgba(16,185,129,0.05)_1px,transparent_1px)] [background-size:56px_56px]"
        }
      />

      {/* aurora katmanları */}
      <div
        className={
          on
            ? "absolute -left-[25%] top-[-10%] h-[min(70vh,640px)] w-[min(90vw,720px)] rounded-full bg-emerald-500/20 blur-[100px] motion-safe:animate-blob"
            : "absolute -left-[25%] top-[-10%] h-[min(70vh,640px)] w-[min(90vw,720px)] rounded-full bg-emerald-500/12 blur-[100px]"
        }
      />
      <div
        className={
          on
            ? "absolute -right-[20%] bottom-[5%] h-[min(55vh,520px)] w-[min(75vw,600px)] rounded-full bg-teal-500/15 blur-[90px] motion-safe:animate-blob"
            : "absolute -right-[20%] bottom-[5%] h-[min(55vh,520px)] w-[min(75vw,600px)] rounded-full bg-teal-500/10 blur-[90px]"
        }
        style={on ? { animationDelay: "2.5s" } : undefined}
      />
      <div className="absolute inset-0 bg-[radial-gradient(ellipse_100%_55%_at_50%_-12%,rgba(22,163,74,0.12),transparent_50%)]" />
      <div className="absolute inset-0 bg-[radial-gradient(circle_at_88%_30%,rgba(45,212,191,0.06),transparent_40%)]" />

      {/* ince tarama çizgisi */}
      {on && (
        <div className="pointer-events-none absolute inset-x-0 top-0 h-24 bg-gradient-to-b from-emerald-400/10 to-transparent motion-safe:animate-tech-scan" />
      )}

      <div className="absolute inset-x-0 bottom-0 h-[45%] bg-gradient-to-t from-[#020807] via-[#020807]/70 to-transparent" />
    </div>
  );
}

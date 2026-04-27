"use client";

import { motion } from "framer-motion";

type Size = "xs" | "sm" | "md" | "lg";

const boxClass: Record<Size, string> = {
  xs: "h-6 w-9",
  sm: "h-8 w-12",
  md: "h-12 w-[4.5rem]",
  lg: "h-14 w-[5.25rem] sm:h-20 sm:w-32",
};

export type BikeIllustrationProps = {
  size?: Size;
  className?: string;
  variant?: "line" | "solid";
  animate?: boolean;
};

export function BikeIllustration({
  size = "md",
  className = "",
  variant = "line",
  animate = false,
}: BikeIllustrationProps) {
  const box = boxClass[size];
  const stroke = variant === "line" ? "currentColor" : "none";
  const fillFrame = variant === "solid" ? "#38bdf8" : "none";
  const fillWheel = variant === "solid" ? "#0ea5e9" : "none";
  const op = variant === "line" ? 1 : 0.95;

  const svg = (
    <svg viewBox="0 0 120 80" fill="none" className={`${box} ${className}`.trim()} style={{ opacity: op }} aria-hidden>
      <circle cx="22" cy="56" r="14" stroke={stroke} strokeWidth="2.4" fill={fillWheel} className="text-sky-300/90" />
      <circle cx="22" cy="56" r="2.5" fill="currentColor" className="text-white/35" />
      <circle cx="98" cy="56" r="14" stroke={stroke} strokeWidth="2.4" fill={fillWheel} className="text-sky-300/90" />
      <circle cx="98" cy="56" r="2.5" fill="currentColor" className="text-white/35" />
      <path
        d="M22 56 L48 32 L86 32 L98 56 M48 32 L40 56 M86 32 L68 22 L52 22"
        stroke={stroke}
        strokeWidth="2.6"
        strokeLinecap="round"
        strokeLinejoin="round"
        fill={fillFrame}
        className="text-sky-200"
      />
      <path d="M52 22 L62 17" stroke={stroke} strokeWidth="2.2" strokeLinecap="round" className="text-sky-200" />
      <path d="M68 22 L70 14" stroke={stroke} strokeWidth="2.2" strokeLinecap="round" className="text-sky-200" />
      <path d="M22 56 Q60 48 98 56" stroke="currentColor" strokeWidth="1.1" strokeDasharray="3 4" className="text-white/25" />
    </svg>
  );

  if (!animate) return svg;

  return (
    <motion.div className="inline-flex" animate={{ y: [0, -3, 0] }} transition={{ duration: 2.8, repeat: Infinity, ease: "easeInOut" }}>
      {svg}
    </motion.div>
  );
}

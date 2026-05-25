"use client";

import Image from "next/image";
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
  const tone = variant === "solid" ? "opacity-100" : "opacity-95";

  const inner = (
    <span className={`relative inline-block ${box} ${tone} ${className}`.trim()}>
      <Image src="/bisikletli.png" alt="" fill className="object-contain object-center" sizes="(max-width: 640px) 128px, 160px" />
    </span>
  );

  if (!animate) return inner;

  return (
    <motion.span className="inline-flex" animate={{ y: [0, -3, 0] }} transition={{ duration: 2.8, repeat: Infinity, ease: "easeInOut" }}>
      {inner}
    </motion.span>
  );
}

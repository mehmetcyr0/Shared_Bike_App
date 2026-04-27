"use client";

import { useEffect, useRef } from "react";
import type { AnimationItem } from "lottie-web";

interface Props {
  src: string;
  /** Animasyon hızı — 1 = normal, 0.5 = yarı hız */
  speed?: number;
  /** Her loop bitiminde beklenecek süre (ms) */
  loopDelay?: number;
  className?: string;
}

export function LottieAnimation({
  src,
  speed = 0.6,
  loopDelay = 0,
  className,
}: Props) {
  const ref = useRef<HTMLDivElement>(null);
  const animRef = useRef<AnimationItem | null>(null);
  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    let cancelled = false;

    import("lottie-web").then((lottie) => {
      if (cancelled || !ref.current) return;

      const anim = lottie.default.loadAnimation({
        container: ref.current,
        renderer: "svg",
        loop: false,       // manuel kontrol ediyoruz
        autoplay: true,
        path: src,
      });

      anim.setSpeed(speed);
      animRef.current = anim;

      // Her loop bitiminde belirtilen süre bekle, sonra yeniden başlat
      anim.addEventListener("complete", () => {
        if (cancelled) return;
        timerRef.current = setTimeout(() => {
          if (!cancelled) {
            anim.goToAndPlay(0);
          }
        }, loopDelay);
      });
    });

    return () => {
      cancelled = true;
      if (timerRef.current) clearTimeout(timerRef.current);
      animRef.current?.destroy();
    };
  }, [src, speed, loopDelay]);

  return <div ref={ref} className={className} />;
}

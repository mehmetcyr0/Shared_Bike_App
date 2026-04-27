"use client";

type Props = {
  reduce: boolean;
  /** Extra classes on outer rounded map area */
  className?: string;
  children?: React.ReactNode;
};

/**
 * CSS-only map mock reminiscent of Google Maps “Default” style:
 * beige blocks, blue water, white roads, no green terrain.
 */
export function GoogleStyleMapCanvas({ reduce, className = "", children }: Props) {
  return (
    <div
      className={`relative overflow-hidden rounded-2xl border border-black/10 bg-[#e8e4dc] shadow-inner ${className}`}
      style={{
        boxShadow: "inset 0 0 0 1px rgba(255,255,255,0.35), inset 0 1px 2px rgba(0,0,0,0.06)",
      }}
    >
      {/* water bodies */}
      <svg className="pointer-events-none absolute inset-0 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden>
        <path
          d="M0 18 C22 12 38 28 55 22 C72 16 88 8 100 14 L100 42 C78 48 62 34 45 40 C28 46 12 54 0 48 Z"
          fill="#aad3df"
          opacity={0.95}
        />
        <path d="M100 70 C85 78 70 88 100 100 L100 70 Z" fill="#aad3df" opacity={0.9} />
        <path d="M0 78 C18 72 28 88 0 100 Z" fill="#aad3df" opacity={0.85} />
        {/* parks / yeşil alanlar */}
        <ellipse cx="18" cy="62" rx="14" ry="10" fill="#c8e6c9" opacity={0.92} />
        <ellipse cx="48" cy="44" rx="11" ry="9" fill="#a5d6a7" opacity={0.88} />
        <ellipse cx="82" cy="58" rx="16" ry="11" fill="#81c784" opacity={0.85} />
        <ellipse cx="65" cy="78" rx="10" ry="7" fill="#c8e6c9" opacity={0.9} />
      </svg>

      {/* building blocks */}
      <div className="pointer-events-none absolute inset-0">
        {[
          { l: 6, t: 52, w: 18, h: 14, r: 2 },
          { l: 26, t: 58, w: 14, h: 10, r: 1 },
          { l: 62, t: 48, w: 20, h: 16, r: 2 },
          { l: 78, t: 62, w: 12, h: 12, r: 1 },
          { l: 44, t: 68, w: 16, h: 9, r: 1 },
          { l: 10, t: 30, w: 12, h: 10, r: 1 },
          { l: 72, t: 28, w: 16, h: 12, r: 2 },
        ].map((b, i) => (
          <div
            key={i}
            className="absolute bg-[#dcd8d0] shadow-[inset_0_1px_0_rgba(255,255,255,0.35)]"
            style={{
              left: `${b.l}%`,
              top: `${b.t}%`,
              width: `${b.w}%`,
              height: `${b.h}%`,
              borderRadius: `${b.r}px`,
            }}
          />
        ))}
      </div>

      {/* major roads (white) + minor (light) */}
      <svg className="pointer-events-none absolute inset-0 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden>
        <path d="M0 44 L100 38" stroke="#d0cdc6" strokeWidth="2.2" strokeLinecap="round" />
        <path d="M0 44 L100 38" stroke="#ffffff" strokeWidth="1.35" strokeLinecap="round" />
        <path d="M22 0 L28 100" stroke="#d0cdc6" strokeWidth="1.8" strokeLinecap="round" />
        <path d="M22 0 L28 100" stroke="#ffffff" strokeWidth="1.05" strokeLinecap="round" />
        <path d="M100 52 Q55 58 0 66" stroke="#d0cdc6" strokeWidth="1.4" fill="none" strokeLinecap="round" />
        <path d="M100 52 Q55 58 0 66" stroke="#ffffff" strokeWidth="0.85" fill="none" strokeLinecap="round" />
        {/* motorway hint — amber stroke like Google */}
        <path d="M0 28 Q50 24 100 20" stroke="#fbbf24" strokeWidth="0.55" fill="none" strokeLinecap="round" opacity={0.85} />
      </svg>

      {/* subtle paper grain */}
      <div
        className={`pointer-events-none absolute inset-0 mix-blend-multiply ${reduce ? "opacity-[0.04]" : "opacity-[0.07]"}`}
        style={{
          backgroundImage: "url(\"data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.9' numOctaves='4' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E\")",
        }}
      />

      {/* vignette */}
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_center,transparent_40%,rgba(0,0,0,0.08)_100%)]" />

      {children}
    </div>
  );
}

/** Classic red map pin (simplified) */
export function GoogleMapPin({ className = "" }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 24 36" width="28" height="36" aria-hidden>
      <path
        d="M12 0C5.4 0 0 5.2 0 11.6 0 20.2 12 36 12 36s12-15.8 12-24.4C24 5.2 18.6 0 12 0z"
        fill="#EA4335"
      />
      <circle cx="12" cy="11" r="4" fill="#fff" />
    </svg>
  );
}

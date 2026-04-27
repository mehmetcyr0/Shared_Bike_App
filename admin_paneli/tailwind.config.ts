import type { Config } from "tailwindcss";

const config: Config = {
  content: [
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        primary: {
          DEFAULT: "#2E7D32",
          light:   "#4CAF50",
          dark:    "#1B5E20",
        },
        accent: {
          DEFAULT: "#FFA726",
          light:   "#FFD54F",
        },
        app: {
          bg:      "#F1F5F1",
          card:    "#FFFFFF",
          border:  "#E0E5E0",
          fg:      "#1A1A2E",
          muted:   "#6B7280",
          hint:    "#9CA3AF",
        },
      },
      fontFamily: {
        sans: ["Inter", "system-ui", "sans-serif"],
      },
      keyframes: {
        blob: {
          "0%, 100%": { transform: "translate(0, 0) scale(1)" },
          "33%": { transform: "translate(24px, -40px) scale(1.04)" },
          "66%": { transform: "translate(-18px, 20px) scale(0.98)" },
        },
        "fade-up": {
          "0%": { opacity: "0", transform: "translateY(18px)" },
          "100%": { opacity: "1", transform: "translateY(0)" },
        },
        "tech-shimmer": {
          "0%": { transform: "translateX(-120%) skewX(-12deg)" },
          "100%": { transform: "translateX(220%) skewX(-12deg)" },
        },
        "tech-scan": {
          "0%": { transform: "translateY(-100%)", opacity: "0" },
          "8%": { opacity: "0.12" },
          "92%": { opacity: "0.12" },
          "100%": { transform: "translateY(100vh)", opacity: "0" },
        },
        "tech-hue": {
          "0%, 100%": { opacity: "0.35", filter: "hue-rotate(0deg)" },
          "50%": { opacity: "0.5", filter: "hue-rotate(25deg)" },
        },
        "tech-grid": {
          "0%": { backgroundPosition: "0 0, 0 0" },
          "100%": { backgroundPosition: "56px 56px, 56px 56px" },
        },
      },
      animation: {
        blob: "blob 14s ease-in-out infinite",
        "fade-up": "fade-up 0.75s ease-out forwards",
        "tech-shimmer": "tech-shimmer 2.8s ease-in-out infinite",
        "tech-scan": "tech-scan 11s linear infinite",
        "tech-hue": "tech-hue 14s ease-in-out infinite",
        "tech-grid": "tech-grid 28s linear infinite",
      },
    },
  },
  plugins: [],
};

export default config;

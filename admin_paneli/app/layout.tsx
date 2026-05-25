import type { Metadata } from "next";
import { Inter } from "next/font/google";
import "./globals.css";

const inter = Inter({ subsets: ["latin"] });

export const metadata: Metadata = {
  title: { default: "Binelim", template: "%s | Binelim" },
  description: "Paylaşımlı bisiklet ve yönetim paneli",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="tr" className="scroll-smooth">
      <body className={`${inter.className} min-h-screen antialiased bg-[var(--background)]`}>
        {children}
      </body>
    </html>
  );
}

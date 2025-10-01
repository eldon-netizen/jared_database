import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Jared Loan Dashboard",
  description: "Secure loan management dashboard powered by Next.js and Supabase"
};

export default function RootLayout({
  children
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}

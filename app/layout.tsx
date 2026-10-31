import type { Metadata } from "next";
import Link from "next/link";
import "./globals.css";

export const metadata: Metadata = {
  title: "Valley Vibes",
  description: "Consent-first social discovery for California's Central Valley."
};

const links = [
  ["Discover", "/discover"],
  ["Moments", "/moments"],
  ["Messages", "/messages"],
  ["Profile", "/profile"]
] as const;

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>
        <header className="site-header">
          <Link className="brand" href="/">Valley Vibes<span aria-hidden="true">™</span></Link>
          <nav aria-label="Primary navigation">
            {links.map(([label, href]) => <Link key={href} href={href}>{label}</Link>)}
          </nav>
          <Link className="button button-small" href="/login">Sign in</Link>
        </header>
        <main>{children}</main>
        <footer className="site-footer">18+ only · Consent, privacy, and safety come first.</footer>
      </body>
    </html>
  );
}

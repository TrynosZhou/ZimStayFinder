import './globals.css';
import type { ReactNode } from 'react';
import AdminChrome from './admin-chrome';

export const metadata = {
  title: 'ZimStay Admin',
  description: 'Monetization admin dashboard',
};

export const viewport = {
  width: 'device-width',
  initialScale: 1,
  maximumScale: 1,
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body>
        <AdminChrome>{children}</AdminChrome>
      </body>
    </html>
  );
}

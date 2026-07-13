'use client';

import type { ReactNode } from 'react';
import { usePathname } from 'next/navigation';

export default function AdminChrome({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const isLogin = pathname === '/login';

  if (isLogin) {
    return <div className="login-wrap">{children}</div>;
  }

  return (
    <div className="shell">
      <aside className="nav">
        <div className="brand">ZimStay Admin</div>
        <a href="/">Overview</a>
        <a href="/featured">Featured listings</a>
        <a href="/subscriptions">Subscriptions</a>
        <a href="/transactions">Transactions</a>
        <a href="/login">Login</a>
      </aside>
      <main className="content">{children}</main>
    </div>
  );
}

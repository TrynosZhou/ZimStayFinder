'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  Bar,
  BarChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { clearSession, fetchOverview, getToken } from '@/lib/api';

export default function OverviewPage() {
  const router = useRouter();
  const [data, setData] = useState<Record<string, number> | null>(null);
  const [error, setError] = useState('');

  useEffect(() => {
    if (!getToken()) {
      router.replace('/login');
      return;
    }
    fetchOverview()
      .then(setData)
      .catch((e) => setError(e.message));
  }, [router]);

  if (error) {
    return (
      <div className="card">
        <p className="error">{error}</p>
        <button
          onClick={() => {
            clearSession();
            router.push('/login');
          }}
        >
          Re-login
        </button>
      </div>
    );
  }

  if (!data) return <p>Loading overview…</p>;

  const chart = [
    { name: 'Featured $', value: data.featuredRevenueUsd || 0 },
    { name: 'Sub MRR $', value: data.subscriptionMrrUsd || 0 },
    { name: 'Commissions $', value: data.commissionTotalUsd || 0 },
    { name: 'Deal volume $', value: data.dealVolumeUsd || 0 },
  ];

  return (
    <div>
      <div className="row" style={{ justifyContent: 'space-between' }}>
        <h1>Overview</h1>
        <button
          className="secondary"
          onClick={() => {
            clearSession();
            router.push('/login');
          }}
        >
          Log out
        </button>
      </div>
      <p className="muted">Phase 1–3 revenue & inventory snapshot</p>
      <div className="grid">
        {[
          ['Active listings', data.activeListings],
          ['Total listings', data.totalListings],
          ['Active featured', data.activeFeatured],
          ['Featured revenue (USD)', data.featuredRevenueUsd],
          ['Subscription MRR (USD)', data.subscriptionMrrUsd],
          ['Paid subscribers', data.paidSubscribers ?? data.activeSubscribers],
          ['Commission collected (USD)', data.commissionTotalUsd],
          ['Deal volume (USD)', data.dealVolumeUsd],
          ['Completed deals', data.completedDeals],
          ['Users', data.users],
        ].map(([label, value]) => (
          <div className="card stat" key={String(label)}>
            <h3>{label}</h3>
            <p>{value}</p>
          </div>
        ))}
      </div>
      <div className="card" style={{ height: 320 }}>
        <h2>Revenue & engagement</h2>
        <ResponsiveContainer width="100%" height="85%">
          <BarChart data={chart}>
            <XAxis dataKey="name" />
            <YAxis />
            <Tooltip />
            <Bar dataKey="value" fill="#1f6b4a" radius={[6, 6, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
}

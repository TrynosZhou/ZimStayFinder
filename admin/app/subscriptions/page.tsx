'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  fetchSubscriptions,
  getToken,
  patchSubscription,
} from '@/lib/api';

type SubRow = {
  id: string;
  userId: string;
  planId: string;
  planName?: string;
  status: string;
  userEmail?: string;
  userName?: string;
  currentPeriodEnd?: string | null;
  canceledAt?: string | null;
};

type Stats = {
  activeSubscribers: number;
  canceledSubscribers: number;
  paidActive: number;
  mrrCents: number;
};

export default function SubscriptionsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<SubRow[]>([]);
  const [stats, setStats] = useState<Stats | null>(null);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState<string | null>(null);

  async function load() {
    const data = await fetchSubscriptions();
    setRows(data.data || []);
    setStats(data.stats || null);
  }

  useEffect(() => {
    if (!getToken()) {
      router.replace('/login');
      return;
    }
    load().catch((e) => setError(e.message));
  }, [router]);

  async function setPlan(userId: string, planId: string) {
    setBusy(userId);
    try {
      await patchSubscription(userId, {
        action: planId === 'free' ? 'cancel' : 'set',
        planId,
      });
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div>
      <h1>Subscriptions</h1>
      <p className="muted">
        View plans, renewals, and manually upgrade / downgrade / cancel.
      </p>
      {stats ? (
        <div className="grid">
          <div className="card stat">
            <h3>Paid active</h3>
            <p>{stats.paidActive}</p>
          </div>
          <div className="card stat">
            <h3>Canceled</h3>
            <p>{stats.canceledSubscribers}</p>
          </div>
          <div className="card stat">
            <h3>MRR (USD)</h3>
            <p>{(stats.mrrCents / 100).toFixed(2)}</p>
          </div>
        </div>
      ) : null}
      {error ? <p className="error">{error}</p> : null}
      <div className="card">
        <div className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>User</th>
              <th>Plan</th>
              <th>Status</th>
              <th>Period end</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id}>
                <td>
                  <div>{r.userName || r.userId}</div>
                  <div className="muted">{r.userEmail}</div>
                </td>
                <td>{r.planName || r.planId}</td>
                <td>{r.status}</td>
                <td>
                  {r.currentPeriodEnd
                    ? new Date(r.currentPeriodEnd).toLocaleDateString()
                    : '—'}
                </td>
                <td>
                  <div className="row">
                    {['free', 'pro', 'agency'].map((p) => (
                      <button
                        key={p}
                        className={r.planId === p ? '' : 'secondary'}
                        disabled={busy === r.userId || r.planId === p}
                        onClick={() => setPlan(r.userId, p)}
                      >
                        {p}
                      </button>
                    ))}
                    <button
                      className="danger"
                      disabled={busy === r.userId || r.planId === 'free'}
                      onClick={() => setPlan(r.userId, 'free')}
                    >
                      Cancel
                    </button>
                  </div>
                </td>
              </tr>
            ))}
            {rows.length === 0 ? (
              <tr>
                <td colSpan={5} className="muted">
                  No subscription rows yet — owners get Free on first limit check.
                </td>
              </tr>
            ) : null}
          </tbody>
        </table>
        </div>
      </div>
    </div>
  );
}

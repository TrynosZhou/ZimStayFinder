'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import {
  exportTransactionsCsv,
  fetchTransactions,
  getToken,
  patchTransaction,
} from '@/lib/api';

type Tx = {
  id: string;
  listingTitle: string;
  listingId: string;
  ownerId: string;
  dealType: string;
  amount: number;
  commissionAmount: number;
  commissionPercent: number;
  status: string;
  connectOnboarded?: boolean;
  createdAt: string;
  completedAt?: string | null;
};

type Report = {
  totalDeals: number;
  completedDeals: number;
  grossVolume: number;
  commissionCollected: number;
  pendingCommission: number;
};

export default function TransactionsPage() {
  const router = useRouter();
  const [rows, setRows] = useState<Tx[]>([]);
  const [report, setReport] = useState<Report | null>(null);
  const [status, setStatus] = useState('all');
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState<string | null>(null);

  async function load(nextStatus = status) {
    const qs = new URLSearchParams();
    if (nextStatus && nextStatus !== 'all') qs.set('status', nextStatus);
    if (from) qs.set('from', from);
    if (to) qs.set('to', to);
    const data = await fetchTransactions(qs.toString());
    setRows(data.data || []);
    setReport(data.report || null);
  }

  useEffect(() => {
    if (!getToken()) {
      router.replace('/login');
      return;
    }
    load().catch((e) => setError(e.message));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [router]);

  async function onAction(id: string, action: string) {
    setBusy(id);
    try {
      await patchTransaction(id, { action });
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  async function onExport() {
    try {
      const qs = new URLSearchParams();
      if (status !== 'all') qs.set('status', status);
      if (from) qs.set('from', from);
      if (to) qs.set('to', to);
      await exportTransactionsCsv(qs.toString());
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    }
  }

  return (
    <div>
      <h1>Transactions & commissions</h1>
      <p className="muted">
        Filter deals, collect commission totals, export CSV.
      </p>
      {report ? (
        <div className="grid">
          <div className="card stat">
            <h3>Completed deals</h3>
            <p>{report.completedDeals}</p>
          </div>
          <div className="card stat">
            <h3>Gross volume</h3>
            <p>${report.grossVolume}</p>
          </div>
          <div className="card stat">
            <h3>Commission collected</h3>
            <p>${report.commissionCollected}</p>
          </div>
          <div className="card stat">
            <h3>Pending commission</h3>
            <p>${report.pendingCommission}</p>
          </div>
        </div>
      ) : null}
      <div className="row" style={{ marginBottom: 12 }}>
        {['all', 'pending', 'completed', 'disputed', 'refunded'].map((s) => (
          <button
            key={s}
            className={status === s ? '' : 'secondary'}
            onClick={async () => {
              setStatus(s);
              try {
                await load(s);
              } catch (e) {
                setError(e instanceof Error ? e.message : String(e));
              }
            }}
          >
            {s}
          </button>
        ))}
        <input
          type="date"
          value={from}
          onChange={(e) => setFrom(e.target.value)}
          style={{ width: 160, marginBottom: 0 }}
        />
        <input
          type="date"
          value={to}
          onChange={(e) => setTo(e.target.value)}
          style={{ width: 160, marginBottom: 0 }}
        />
        <button
          className="secondary"
          onClick={() => load().catch((e) => setError(e.message))}
        >
          Apply dates
        </button>
        <button onClick={onExport}>Export CSV</button>
      </div>
      {error ? <p className="error">{error}</p> : null}
      <div className="card">
        <div className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Listing</th>
              <th>Type</th>
              <th>Amount</th>
              <th>Commission</th>
              <th>Status</th>
              <th>Connect</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id}>
                <td>
                  <div>{r.listingTitle || r.listingId}</div>
                  <div className="muted">{r.ownerId.slice(0, 8)}…</div>
                </td>
                <td>{r.dealType}</td>
                <td>${Number(r.amount).toFixed(2)}</td>
                <td>
                  ${Number(r.commissionAmount).toFixed(2)} (
                  {Number(r.commissionPercent).toFixed(0)}%)
                </td>
                <td>{r.status}</td>
                <td>{r.connectOnboarded ? 'Yes' : 'No'}</td>
                <td>
                  <div className="row">
                    {r.status === 'pending' ? (
                      <button
                        disabled={busy === r.id}
                        onClick={() => onAction(r.id, 'complete')}
                      >
                        Complete
                      </button>
                    ) : null}
                    <button
                      className="secondary"
                      disabled={busy === r.id}
                      onClick={() => onAction(r.id, 'dispute')}
                    >
                      Dispute
                    </button>
                    <button
                      className="danger"
                      disabled={busy === r.id}
                      onClick={() => onAction(r.id, 'refund')}
                    >
                      Refund
                    </button>
                  </div>
                </td>
              </tr>
            ))}
            {rows.length === 0 ? (
              <tr>
                <td colSpan={7} className="muted">
                  No transactions yet.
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

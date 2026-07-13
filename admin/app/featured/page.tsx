'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import { fetchFeatured, getToken, patchFeatured } from '@/lib/api';

type Listing = {
  id: string;
  title: string;
  town: string;
  ownerName: string;
  isFeatured: boolean;
  featuredUntil: string | null;
};

export default function FeaturedPage() {
  const router = useRouter();
  const [status, setStatus] = useState('all');
  const [listings, setListings] = useState<Listing[]>([]);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState<string | null>(null);

  async function load(nextStatus = status) {
    const data = await fetchFeatured(nextStatus);
    setListings(data.listings || []);
  }

  useEffect(() => {
    if (!getToken()) {
      router.replace('/login');
      return;
    }
    load().catch((e) => setError(e.message));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [router]);

  async function onAction(listingId: string, action: 'extend' | 'revoke') {
    setBusy(listingId);
    try {
      await patchFeatured(listingId, {
        action,
        days: action === 'extend' ? 7 : undefined,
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
      <h1>Featured listings</h1>
      <p className="muted">
        View, extend, or revoke paid featured placement (Phase 1).
      </p>
      <div className="row" style={{ marginBottom: 12 }}>
        {['all', 'active', 'expired', 'featured'].map((s) => (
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
      </div>
      {error ? <p className="error">{error}</p> : null}
      <div className="card">
        <div className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Listing</th>
              <th>Owner</th>
              <th>Town</th>
              <th>Status</th>
              <th>Until</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {listings.map((l) => (
              <tr key={l.id}>
                <td>{l.title}</td>
                <td>{l.ownerName}</td>
                <td>{l.town}</td>
                <td>
                  {l.isFeatured ? (
                    <span className="badge">★ Featured</span>
                  ) : (
                    '—'
                  )}
                </td>
                <td>
                  {l.featuredUntil
                    ? new Date(l.featuredUntil).toLocaleString()
                    : '—'}
                </td>
                <td className="row">
                  <button
                    disabled={busy === l.id}
                    onClick={() => onAction(l.id, 'extend')}
                  >
                    +7 days
                  </button>
                  <button
                    className="danger"
                    disabled={busy === l.id}
                    onClick={() => onAction(l.id, 'revoke')}
                  >
                    Revoke
                  </button>
                </td>
              </tr>
            ))}
            {listings.length === 0 ? (
              <tr>
                <td colSpan={6} className="muted">
                  No listings for this filter.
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

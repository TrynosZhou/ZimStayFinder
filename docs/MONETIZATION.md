# ZimStay Finder — Monetization

Stack: **Flutter** + **Express/TypeORM/PostgreSQL** + **Next.js admin** + **Stripe**.

## Phase 1 — Free listings + Featured fees
- Max 5 photos; featured packages 7/14/30 days via Stripe Checkout.
- Admin: Featured extend/revoke.

## Phase 3 — Subscriptions
- Free (5) / Pro ($19, 25) / Agency ($49, 200).
- Listing create returns `403 PLAN_LIMIT`.
- Admin: set/cancel plans + MRR.

## Phase 4 — Transaction commissions (implemented)

### Model
`DealTransaction`: listing, owner, amount, commission %, commission amount, status (`pending|completed|disputed|refunded`), Stripe refs.

Default platform fee: **5%** (`COMMISSION_PERCENT` env).

### Owner API
| Method | Path | Purpose |
|--------|------|---------|
| GET | `/api/transactions/commission-rate` | Current % |
| GET | `/api/transactions/me` | Owner history |
| POST | `/api/transactions` | Start pending deal |
| POST | `/api/transactions/:id/complete` | Complete + apply commission |

On complete: listing marked unavailable. With Stripe + `user.stripeConnectAccountId`, creates PaymentIntent with `application_fee_amount` (Connect). Otherwise records commission locally / `dev_` reference.

### Admin API
| Method | Path | Purpose |
|--------|------|---------|
| GET | `/api/admin/transactions` | Filter + report totals |
| GET | `/api/admin/transactions/export.csv` | CSV export |
| PATCH | `/api/admin/transactions/:id` | complete / dispute / refund |

### Flutter
- **Mark rented/sold** → deal sheet (amount + complete).
- **Receipt icon** on My Listings → deal history.

### Admin UI
- **Transactions** screen: filters, stats, CSV, dispute/refund.

## Stripe Connect (owner payouts)

Owners onboard via **Express Account Links**.

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/api/connect/status` | charges/payouts/onboarded flags |
| POST | `/api/connect/onboard` | Create Express account + Account Link |
| POST | `/api/connect/dashboard-link` | Express Dashboard login |
| POST | `/api/connect/disconnect` | Clear local Connect linkage |
| POST | `/api/connect/deal-checkout` | Checkout with `application_fee` + `transfer_data` |

Webhook: `account.updated` syncs capability flags; `checkout.session.completed` with `type=deal_commission` completes the deal.

Without `STRIPE_SECRET_KEY`, onboard creates a **dev** `acct_dev_…` account so flows work offline.

Flutter: My Listings → wallet icon → **Payouts**. Deal sheet can **Collect via Stripe Connect**.

## Security
- Never store card data.
- Webhook signature verification for Checkout/Billing/Connect.
- Admin JWT `role=admin`.
- Commission % only from server config (not client-controlled on complete recalc uses stored/server %).

## Run
```bash
cd server && npm run dev
cd admin && npm run dev
# Flutter: My Listings → wallet (Connect) → Mark rented → Collect via Stripe
```

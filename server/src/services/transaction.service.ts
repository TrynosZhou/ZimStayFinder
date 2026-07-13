import { v4 as uuidv4 } from 'uuid';
import { Between, FindOptionsWhere, LessThanOrEqual, MoreThanOrEqual } from 'typeorm';
import { AppDataSource } from '../data-source';
import { DealTransaction } from '../entities/Transaction';
import { Listing } from '../entities/Listing';
import { User } from '../entities/User';
import {
  calcCommissionAmount,
  getCommissionPercent,
} from '../config/monetization';
import { getStripe } from './subscription.service';

export type DealType = 'rent' | 'sale';

export function transactionToJson(tx: DealTransaction) {
  return {
    id: tx.id,
    listingId: tx.listingId,
    listingTitle: tx.listingTitle,
    ownerId: tx.ownerId,
    tenantId: tx.tenantId,
    dealType: tx.dealType,
    amount: Number(tx.amount),
    currency: tx.currency,
    commissionAmount: Number(tx.commissionAmount),
    commissionPercent: Number(tx.commissionPercent),
    status: tx.status,
    paymentReference: tx.paymentReference,
    stripePaymentId: tx.stripePaymentId,
    stripeTransferId: tx.stripeTransferId,
    notes: tx.notes,
    createdAt: tx.createdAt,
    updatedAt: tx.updatedAt,
    completedAt: tx.completedAt,
  };
}

export async function initiateTransaction(input: {
  listingId: string;
  ownerId?: string;
  tenantId?: string | null;
  amount: number;
  dealType?: string;
  notes?: string;
  currency?: string;
}): Promise<DealTransaction> {
  const listing = await AppDataSource.getRepository(Listing).findOneBy({
    id: input.listingId,
  });
  if (!listing) throw new Error('Listing not found');

  if (input.ownerId && input.ownerId !== listing.ownerId) {
    throw new Error('Not your listing');
  }

  const amount = Number(input.amount);
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new Error('amount must be a positive number');
  }

  const dealType: DealType =
    input.dealType === 'sale' || listing.listingPurpose === 'sale'
      ? 'sale'
      : 'rent';

  const percent = getCommissionPercent();
  const repo = AppDataSource.getRepository(DealTransaction);
  const tx = repo.create({
    id: uuidv4(),
    listingId: listing.id,
    listingTitle: listing.title,
    ownerId: listing.ownerId,
    tenantId: input.tenantId ?? null,
    dealType,
    amount,
    currency: (input.currency || listing.currency || 'USD').toUpperCase(),
    commissionPercent: percent,
    commissionAmount: calcCommissionAmount(amount, percent),
    status: 'pending',
    paymentReference: null,
    stripePaymentId: null,
    stripeTransferId: null,
    notes: input.notes || '',
    completedAt: null,
  });
  return repo.save(tx);
}

/**
 * Mark deal completed. Optionally records a Stripe PaymentIntent with
 * application_fee (Connect) when STRIPE_SECRET_KEY is set — otherwise
 * local commission bookkeeping only (dev / offline deals).
 */
export async function completeTransaction(
  txId: string,
  opts: {
    paymentReference?: string;
    ownerId?: string;
    markListingUnavailable?: boolean;
    /** When true, skip creating a new PaymentIntent (e.g. Checkout webhook). */
    skipStripeCharge?: boolean;
    stripePaymentId?: string;
  } = {},
): Promise<DealTransaction> {
  const repo = AppDataSource.getRepository(DealTransaction);
  const tx = await repo.findOneBy({ id: txId });
  if (!tx) throw new Error('Transaction not found');
  if (opts.ownerId && opts.ownerId !== tx.ownerId) {
    throw new Error('Not your transaction');
  }
  if (tx.status === 'completed') return tx;
  if (tx.status === 'refunded') throw new Error('Cannot complete a refunded deal');

  const percent = Number(tx.commissionPercent) || getCommissionPercent();
  tx.commissionPercent = percent;
  tx.commissionAmount = calcCommissionAmount(Number(tx.amount), percent);
  tx.status = 'completed';
  tx.completedAt = new Date();
  if (opts.paymentReference) {
    tx.paymentReference = opts.paymentReference;
  }
  if (opts.stripePaymentId) {
    tx.stripePaymentId = opts.stripePaymentId;
  }

  if (!opts.skipStripeCharge) {
    const stripe = getStripe();
    if (stripe) {
      const owner = await AppDataSource.getRepository(User).findOneBy({
        id: tx.ownerId,
      });
      const connectId = owner?.stripeConnectAccountId || null;
      const isDevAccount = connectId?.startsWith('acct_dev_');

      if (connectId && !isDevAccount && owner?.stripeConnectChargesEnabled) {
        const amountCents = Math.round(Number(tx.amount) * 100);
        const feeCents = Math.round(Number(tx.commissionAmount) * 100);
        const intent = await stripe.paymentIntents.create({
          amount: amountCents,
          currency: tx.currency.toLowerCase(),
          application_fee_amount: feeCents,
          transfer_data: { destination: connectId },
          metadata: {
            transactionId: tx.id,
            listingId: tx.listingId,
            ownerId: tx.ownerId,
            type: 'deal_commission',
          },
          confirm: false,
        });
        tx.stripePaymentId = intent.id;
        tx.paymentReference = tx.paymentReference || intent.id;
        tx.notes =
          (tx.notes ? tx.notes + '\n' : '') +
          'PaymentIntent created (unconfirmed) — prefer Connect Checkout for live collection.';
      } else if (connectId && isDevAccount) {
        tx.paymentReference =
          tx.paymentReference || `dev_connect_${tx.id.slice(0, 8)}`;
        tx.notes =
          (tx.notes ? tx.notes + '\n' : '') +
          'Completed with dev Connect account — commission recorded locally.';
      } else {
        tx.paymentReference =
          tx.paymentReference || `local_${tx.id.slice(0, 8)}`;
        tx.notes =
          (tx.notes ? tx.notes + '\n' : '') +
          'Completed without Stripe Connect — commission recorded locally.';
      }
    } else {
      tx.paymentReference =
        tx.paymentReference || `dev_${tx.id.slice(0, 8)}`;
    }
  }

  await repo.save(tx);

  if (opts.markListingUnavailable !== false) {
    const listingRepo = AppDataSource.getRepository(Listing);
    const listing = await listingRepo.findOneBy({ id: tx.listingId });
    if (listing) {
      listing.isAvailable = false;
      await listingRepo.save(listing);
    }
  }

  return tx;
}

export async function setTransactionStatus(
  txId: string,
  status: 'disputed' | 'refunded' | 'pending' | 'completed',
): Promise<DealTransaction> {
  const repo = AppDataSource.getRepository(DealTransaction);
  const tx = await repo.findOneBy({ id: txId });
  if (!tx) throw new Error('Transaction not found');
  tx.status = status;
  if (status === 'completed' && !tx.completedAt) {
    tx.completedAt = new Date();
  }
  return repo.save(tx);
}

export async function listOwnerTransactions(
  ownerId: string,
): Promise<DealTransaction[]> {
  return AppDataSource.getRepository(DealTransaction).find({
    where: { ownerId },
    order: { createdAt: 'DESC' },
  });
}

export async function queryTransactions(filters: {
  status?: string;
  ownerId?: string;
  listingId?: string;
  from?: Date;
  to?: Date;
}): Promise<DealTransaction[]> {
  const where: FindOptionsWhere<DealTransaction> = {};
  if (filters.status) where.status = filters.status;
  if (filters.ownerId) where.ownerId = filters.ownerId;
  if (filters.listingId) where.listingId = filters.listingId;

  if (filters.from && filters.to) {
    where.createdAt = Between(filters.from, filters.to);
  } else if (filters.from) {
    where.createdAt = MoreThanOrEqual(filters.from);
  } else if (filters.to) {
    where.createdAt = LessThanOrEqual(filters.to);
  }

  return AppDataSource.getRepository(DealTransaction).find({
    where,
    order: { createdAt: 'DESC' },
  });
}

export async function commissionReport(filters: {
  from?: Date;
  to?: Date;
}): Promise<{
  totalDeals: number;
  completedDeals: number;
  grossVolume: number;
  commissionCollected: number;
  pendingCommission: number;
}> {
  const txs = await queryTransactions(filters);
  let completedDeals = 0;
  let grossVolume = 0;
  let commissionCollected = 0;
  let pendingCommission = 0;

  for (const tx of txs) {
    const amount = Number(tx.amount);
    const commission = Number(tx.commissionAmount);
    if (tx.status === 'completed') {
      completedDeals += 1;
      grossVolume += amount;
      commissionCollected += commission;
    } else if (tx.status === 'pending') {
      pendingCommission += commission;
    }
  }

  return {
    totalDeals: txs.length,
    completedDeals,
    grossVolume: Math.round(grossVolume * 100) / 100,
    commissionCollected: Math.round(commissionCollected * 100) / 100,
    pendingCommission: Math.round(pendingCommission * 100) / 100,
  };
}

export function transactionsToCsv(txs: DealTransaction[]): string {
  const header = [
    'id',
    'listingId',
    'listingTitle',
    'ownerId',
    'tenantId',
    'dealType',
    'amount',
    'currency',
    'commissionPercent',
    'commissionAmount',
    'status',
    'paymentReference',
    'createdAt',
    'completedAt',
  ];
  const rows = txs.map((tx) =>
    [
      tx.id,
      tx.listingId,
      csvEscape(tx.listingTitle),
      tx.ownerId,
      tx.tenantId || '',
      tx.dealType,
      Number(tx.amount),
      tx.currency,
      Number(tx.commissionPercent),
      Number(tx.commissionAmount),
      tx.status,
      tx.paymentReference || '',
      tx.createdAt?.toISOString?.() || '',
      tx.completedAt?.toISOString?.() || '',
    ].join(','),
  );
  return [header.join(','), ...rows].join('\n');
}

function csvEscape(value: string): string {
  if (/[",\n]/.test(value)) return `"${value.replace(/"/g, '""')}"`;
  return value;
}

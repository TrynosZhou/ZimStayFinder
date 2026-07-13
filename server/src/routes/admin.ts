import { Router, Request, Response } from 'express';
import { AppDataSource } from '../data-source';
import { Listing } from '../entities/Listing';
import { FeaturedPayment } from '../entities/FeaturedPayment';
import { User } from '../entities/User';
import { listingToJson } from '../mappers/listing.mapper';
import { requireAdmin, AuthedRequest } from '../middleware/requireAdmin';
import {
  FEATURED_PACKAGES,
  isFeaturedPackageId,
  isSubscriptionPlanId,
} from '../config/monetization';
import {
  applyPlanToUser,
  cancelSubscription,
  listSubscriptionsAdmin,
  subscriptionStats,
} from '../services/subscription.service';
import {
  commissionReport,
  completeTransaction,
  queryTransactions,
  setTransactionStatus,
  transactionToJson,
  transactionsToCsv,
} from '../services/transaction.service';
import { getConnectStatus } from '../services/connect.service';

export const adminRouter = Router();
adminRouter.use(requireAdmin);

adminRouter.get('/overview', async (_req: Request, res: Response) => {
  try {
    const listingRepo = AppDataSource.getRepository(Listing);
    const paymentRepo = AppDataSource.getRepository(FeaturedPayment);
    const userRepo = AppDataSource.getRepository(User);

    const listings = await listingRepo.find();
    const now = Date.now();
    const activeFeatured = listings.filter(
      (l) =>
        l.isFeatured &&
        (!l.featuredUntil || new Date(l.featuredUntil).getTime() > now),
    );
    const paid = await paymentRepo.findBy({ status: 'paid' });
    const featuredRevenueCents = paid.reduce((s, p) => s + p.amountCents, 0);

    const subStats = await subscriptionStats();
    const commission = await commissionReport({});

    res.json({
      activeListings: listings.filter((l) => l.status === 'active').length,
      totalListings: listings.length,
      activeFeatured: activeFeatured.length,
      featuredRevenueUsd: featuredRevenueCents / 100,
      featuredPaymentsPaid: paid.length,
      commissionTotalUsd: commission.commissionCollected,
      dealVolumeUsd: commission.grossVolume,
      completedDeals: commission.completedDeals,
      pendingCommissionUsd: commission.pendingCommission,
      activeSubscribers: subStats.activeSubscribers,
      paidSubscribers: subStats.paidActive,
      canceledSubscribers: subStats.canceledSubscribers,
      subscriptionMrrUsd: subStats.mrrCents / 100,
      users: await userRepo.count(),
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

adminRouter.get('/featured', async (req: Request, res: Response) => {
  try {
    const status = String(req.query.status || 'all');
    const listingRepo = AppDataSource.getRepository(Listing);
    const paymentRepo = AppDataSource.getRepository(FeaturedPayment);
    let listings = await listingRepo.find({ order: { timestamp: 'DESC' } });
    const now = Date.now();

    if (status === 'active') {
      listings = listings.filter(
        (l) =>
          l.isFeatured &&
          (!l.featuredUntil || new Date(l.featuredUntil).getTime() > now),
      );
    } else if (status === 'expired') {
      listings = listings.filter(
        (l) =>
          l.featuredUntil != null &&
          new Date(l.featuredUntil).getTime() <= now,
      );
    } else if (status === 'featured') {
      listings = listings.filter((l) => l.isFeatured || l.featuredUntil != null);
    }

    const payments = await paymentRepo.find({ order: { createdAt: 'DESC' } });
    res.json({
      listings: listings.map(listingToJson),
      payments,
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

adminRouter.patch('/featured/:listingId', async (req: Request, res: Response) => {
  try {
    const listingId = String(req.params.listingId);
    const { action, days, packageId } = req.body ?? {};
    const listingRepo = AppDataSource.getRepository(Listing);
    const listing = await listingRepo.findOneBy({ id: listingId });
    if (!listing) return res.status(404).json({ error: 'Not found' });

    if (action === 'revoke') {
      listing.isFeatured = false;
      listing.featuredUntil = new Date();
      await listingRepo.save(listing);
      return res.json(listingToJson(listing));
    }

    if (action === 'extend') {
      let addDays = Number(days) || 7;
      if (isFeaturedPackageId(String(packageId ?? ''))) {
        addDays =
          FEATURED_PACKAGES[packageId as keyof typeof FEATURED_PACKAGES].days;
      }
      const base =
        listing.featuredUntil && listing.featuredUntil > new Date()
          ? new Date(listing.featuredUntil)
          : new Date();
      base.setDate(base.getDate() + addDays);
      listing.isFeatured = true;
      listing.featuredUntil = base;
      await listingRepo.save(listing);
      return res.json(listingToJson(listing));
    }

    return res.status(400).json({ error: 'action must be extend|revoke' });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

adminRouter.get('/subscriptions', async (_req: AuthedRequest, res: Response) => {
  try {
    const data = await listSubscriptionsAdmin();
    const stats = await subscriptionStats();
    res.json({ data, stats });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/**
 * Manually set a user's plan on behalf of support.
 * Body: { action: 'set'|'cancel', planId?: 'free'|'pro'|'agency' }
 */
adminRouter.patch(
  '/subscriptions/:userId',
  async (req: Request, res: Response) => {
    try {
      const userId = String(req.params.userId);
      const { action, planId } = req.body ?? {};
      const user = await AppDataSource.getRepository(User).findOneBy({
        id: userId,
      });
      if (!user) return res.status(404).json({ error: 'User not found' });

      if (action === 'cancel' || planId === 'free') {
        const sub = await cancelSubscription(userId);
        return res.json({ subscription: sub });
      }

      if (action === 'set' || action === 'upgrade' || action === 'downgrade') {
        if (!isSubscriptionPlanId(String(planId))) {
          return res.status(400).json({ error: 'Invalid planId' });
        }
        const periodEnd = new Date();
        periodEnd.setMonth(periodEnd.getMonth() + 1);
        const sub = await applyPlanToUser(
          userId,
          planId as 'free' | 'pro' | 'agency',
          {
            status: 'active',
            currentPeriodEnd: periodEnd,
            canceledAt: null,
          },
        );
        return res.json({ subscription: sub });
      }

      return res
        .status(400)
        .json({ error: 'action must be set|upgrade|downgrade|cancel' });
    } catch (err) {
      res.status(500).json({ error: String(err) });
    }
  },
);

adminRouter.get('/transactions', async (req: Request, res: Response) => {
  try {
    const fromRaw = req.query.from
      ? new Date(String(req.query.from))
      : undefined;
    const toRaw = req.query.to ? new Date(String(req.query.to)) : undefined;
    const from =
      fromRaw && !Number.isNaN(fromRaw.getTime()) ? fromRaw : undefined;
    const to = toRaw && !Number.isNaN(toRaw.getTime()) ? toRaw : undefined;
    const txs = await queryTransactions({
      status: req.query.status ? String(req.query.status) : undefined,
      ownerId: req.query.ownerId ? String(req.query.ownerId) : undefined,
      listingId: req.query.listingId ? String(req.query.listingId) : undefined,
      from,
      to,
    });
    const report = await commissionReport({ from, to });
    const withConnect = await Promise.all(
      txs.map(async (tx) => {
        let connectOnboarded = false;
        try {
          const st = await getConnectStatus(tx.ownerId);
          connectOnboarded = st.onboarded;
        } catch {
          connectOnboarded = false;
        }
        return { ...transactionToJson(tx), connectOnboarded };
      }),
    );
    res.json({
      data: withConnect,
      report,
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

adminRouter.get('/transactions/export.csv', async (req: Request, res: Response) => {
  try {
    const fromRaw = req.query.from
      ? new Date(String(req.query.from))
      : undefined;
    const toRaw = req.query.to ? new Date(String(req.query.to)) : undefined;
    const from =
      fromRaw && !Number.isNaN(fromRaw.getTime()) ? fromRaw : undefined;
    const to = toRaw && !Number.isNaN(toRaw.getTime()) ? toRaw : undefined;
    const txs = await queryTransactions({
      status: req.query.status ? String(req.query.status) : undefined,
      ownerId: req.query.ownerId ? String(req.query.ownerId) : undefined,
      listingId: req.query.listingId ? String(req.query.listingId) : undefined,
      from,
      to,
    });
    const csv = transactionsToCsv(txs);
    res.setHeader('Content-Type', 'text/csv');
    res.setHeader(
      'Content-Disposition',
      'attachment; filename="zimstay-transactions.csv"',
    );
    res.send(csv);
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

adminRouter.patch('/transactions/:id', async (req: Request, res: Response) => {
  try {
    const id = String(req.params.id);
    const { action, status } = req.body ?? {};
    if (action === 'complete') {
      const tx = await completeTransaction(id, {
        paymentReference: req.body?.paymentReference,
        markListingUnavailable: true,
      });
      return res.json(transactionToJson(tx));
    }
    const next =
      status ||
      (action === 'refund'
        ? 'refunded'
        : action === 'dispute'
          ? 'disputed'
          : null);
    if (!next || !['pending', 'completed', 'disputed', 'refunded'].includes(next)) {
      return res
        .status(400)
        .json({ error: 'action must be complete|refund|dispute or status set' });
    }
    const tx = await setTransactionStatus(
      id,
      next as 'pending' | 'completed' | 'disputed' | 'refunded',
    );
    res.json(transactionToJson(tx));
  } catch (err) {
    res.status(500).json({ error: String(err).replace(/^Error:\s*/, '') });
  }
});

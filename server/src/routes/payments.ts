import { Router, Request, Response } from 'express';
import Stripe from 'stripe';
import { v4 as uuidv4 } from 'uuid';
import { AppDataSource } from '../data-source';
import { Listing } from '../entities/Listing';
import { FeaturedPayment } from '../entities/FeaturedPayment';
import {
  FEATURED_PACKAGES,
  isFeaturedPackageId,
} from '../config/monetization';
import { listingToJson } from '../mappers/listing.mapper';
import { verifyToken } from '../utils/auth';

export const paymentsRouter = Router();

function getStripe(): Stripe | null {
  const key = process.env.STRIPE_SECRET_KEY?.trim();
  if (!key) return null;
  return new Stripe(key);
}

function bearerUser(req: Request) {
  const auth = req.headers.authorization;
  const token = auth?.replace(/^Bearer\s+/i, '');
  if (!token) return null;
  return verifyToken(token);
}

paymentsRouter.get('/featured-packages', (_req: Request, res: Response) => {
  const packages = Object.entries(FEATURED_PACKAGES).map(([id, p]) => ({
    id,
    days: p.days,
    amountCents: p.amountCents,
    amountUsd: p.amountCents / 100,
    label: p.label,
  }));
  res.json({ data: packages });
});

/**
 * POST /api/payments/featured/checkout
 * Body: { listingId, packageId: '7'|'14'|'30', successUrl?, cancelUrl? }
 */
paymentsRouter.post('/featured/checkout', async (req: Request, res: Response) => {
  try {
    const { listingId, packageId, successUrl, cancelUrl } = req.body ?? {};
    if (!listingId || !isFeaturedPackageId(String(packageId))) {
      return res.status(400).json({
        error: 'listingId and packageId (7|14|30) are required',
      });
    }

    const pack = FEATURED_PACKAGES[packageId as keyof typeof FEATURED_PACKAGES];
    const listingRepo = AppDataSource.getRepository(Listing);
    const listing = await listingRepo.findOneBy({ id: listingId });
    if (!listing) return res.status(404).json({ error: 'Listing not found' });

    const user = bearerUser(req);
    if (user && user.role === 'owner' && user.sub !== listing.ownerId) {
      return res.status(403).json({ error: 'Not your listing' });
    }

    const paymentRepo = AppDataSource.getRepository(FeaturedPayment);
    const paymentId = uuidv4();
    const payment = paymentRepo.create({
      id: paymentId,
      listingId: listing.id,
      ownerId: listing.ownerId,
      packageId: String(packageId),
      days: pack.days,
      amountCents: pack.amountCents,
      currency: 'usd',
      status: 'pending',
      stripeSessionId: null,
      stripePaymentIntentId: null,
      paidAt: null,
    });

    const stripe = getStripe();
    const appBase =
      process.env.PUBLIC_APP_URL ||
      process.env.CORS_ORIGIN ||
      'http://localhost:3000';
    const success =
      (successUrl as string) ||
      `${appBase}/featured-success?listingId=${listing.id}&session_id={CHECKOUT_SESSION_ID}`;
    const cancel =
      (cancelUrl as string) ||
      `${appBase}/featured-cancel?listingId=${listing.id}`;

    if (!stripe) {
      // Dev fallback: mark featured immediately when Stripe is not configured.
      const until = new Date();
      until.setDate(until.getDate() + pack.days);
      listing.isFeatured = true;
      listing.featuredUntil = until;
      listing.featuredPaymentId = paymentId;
      payment.status = 'paid';
      payment.paidAt = new Date();
      payment.stripeSessionId = `dev_${paymentId}`;
      await paymentRepo.save(payment);
      await listingRepo.save(listing);
      return res.status(201).json({
        mode: 'dev_bypass',
        paymentId,
        listing: listingToJson(listing),
        message:
          'STRIPE_SECRET_KEY not set — featured applied for development only',
      });
    }

    const session = await stripe.checkout.sessions.create({
      mode: 'payment',
      payment_method_types: ['card'],
      line_items: [
        {
          quantity: 1,
          price_data: {
            currency: 'usd',
            unit_amount: pack.amountCents,
            product_data: {
              name: `Feature listing: ${listing.title}`,
              description: `${pack.days}-day featured placement on ZimStay Finder`,
            },
          },
        },
      ],
      metadata: {
        paymentId,
        listingId: listing.id,
        ownerId: listing.ownerId,
        packageId: String(packageId),
        days: String(pack.days),
      },
      success_url: success,
      cancel_url: cancel,
    });

    payment.stripeSessionId = session.id;
    await paymentRepo.save(payment);

    res.status(201).json({
      mode: 'stripe',
      paymentId,
      sessionId: session.id,
      checkoutUrl: session.url,
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/**
 * Apply featured status after successful Checkout (webhook or confirm).
 */
export async function applyFeaturedFromSession(session: {
  id: string;
  payment_intent?: string | null;
  metadata?: Record<string, string> | null;
}): Promise<Listing | null> {
  const paymentRepo = AppDataSource.getRepository(FeaturedPayment);
  const listingRepo = AppDataSource.getRepository(Listing);

  let payment = await paymentRepo.findOneBy({
    stripeSessionId: session.id,
  });
  if (!payment && session.metadata?.paymentId) {
    payment = await paymentRepo.findOneBy({ id: session.metadata.paymentId });
  }
  if (!payment) return null;
  if (payment.status === 'paid') {
    return listingRepo.findOneBy({ id: payment.listingId });
  }

  const listing = await listingRepo.findOneBy({ id: payment.listingId });
  if (!listing) return null;

  const base =
    listing.isFeatured && listing.featuredUntil && listing.featuredUntil > new Date()
      ? new Date(listing.featuredUntil)
      : new Date();
  base.setDate(base.getDate() + payment.days);

  listing.isFeatured = true;
  listing.featuredUntil = base;
  listing.featuredPaymentId = payment.id;

  payment.status = 'paid';
  payment.paidAt = new Date();
  payment.stripePaymentIntentId =
    typeof session.payment_intent === 'string'
      ? session.payment_intent
      : payment.stripePaymentIntentId;

  await paymentRepo.save(payment);
  await listingRepo.save(listing);
  return listing;
}

/** Confirm checkout session after redirect (mobile WebView / browser). */
paymentsRouter.post('/featured/confirm', async (req: Request, res: Response) => {
  try {
    const sessionId = req.body?.sessionId as string | undefined;
    if (!sessionId) {
      return res.status(400).json({ error: 'sessionId required' });
    }
    const stripe = getStripe();
    if (!stripe) {
      return res.status(400).json({ error: 'Stripe not configured' });
    }
    const session = await stripe.checkout.sessions.retrieve(sessionId);
    if (session.payment_status !== 'paid' && session.status !== 'complete') {
      return res.status(402).json({ error: 'Payment not completed', session });
    }
    const listing = await applyFeaturedFromSession({
      id: session.id,
      payment_intent:
        typeof session.payment_intent === 'string'
          ? session.payment_intent
          : null,
      metadata: session.metadata as Record<string, string> | null,
    });
    if (!listing) return res.status(404).json({ error: 'Payment not found' });
    res.json({ listing: listingToJson(listing) });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

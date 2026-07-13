import { Router, Request, Response } from 'express';
import {
  SUBSCRIPTION_PLANS,
  isSubscriptionPlanId,
} from '../config/monetization';
import { verifyToken } from '../utils/auth';
import {
  applyPlanToUser,
  applySubscriptionFromCheckoutSession,
  cancelSubscription,
  checkCanCreateListing,
  getEffectiveSubscription,
  getStripe,
  listPlans,
} from '../services/subscription.service';

export const subscriptionsRouter = Router();

function bearerUser(req: Request) {
  const auth = req.headers.authorization;
  const token = auth?.replace(/^Bearer\s+/i, '');
  if (!token) return null;
  return verifyToken(token);
}

subscriptionsRouter.get('/plans', async (_req: Request, res: Response) => {
  try {
    const plans = await listPlans();
    res.json({
      data: plans.map((p) => ({
        id: p.id,
        name: p.name,
        description: p.description,
        maxListings: p.maxListings,
        analyticsAccess: p.analyticsAccess,
        prioritySupport: p.prioritySupport,
        priceCentsMonthly: p.priceCentsMonthly,
        priceUsdMonthly: p.priceCentsMonthly / 100,
      })),
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/** Current plan + listing usage for the authenticated owner (or ?userId= with API key). */
subscriptionsRouter.get('/me', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const userId =
      user?.sub ||
      (typeof req.query.userId === 'string' ? req.query.userId : null);
    if (!userId) {
      return res.status(401).json({ error: 'Auth token or userId required' });
    }
    const limits = await checkCanCreateListing(userId);
    const { subscription, plan } = await getEffectiveSubscription(userId);
    res.json({
      subscription: {
        id: subscription.id,
        userId: subscription.userId,
        planId: subscription.planId,
        status: subscription.status,
        currentPeriodEnd: subscription.currentPeriodEnd,
        canceledAt: subscription.canceledAt,
      },
      plan: {
        id: plan.id,
        name: plan.name,
        description: plan.description,
        maxListings: plan.maxListings,
        analyticsAccess: plan.analyticsAccess,
        prioritySupport: plan.prioritySupport,
        priceCentsMonthly: plan.priceCentsMonthly,
        priceUsdMonthly: plan.priceCentsMonthly / 100,
      },
      usage: {
        listingCount: limits.listingCount,
        maxListings: limits.maxListings,
        canCreateListing: limits.allowed,
      },
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/**
 * Start Stripe Billing Checkout (mode=subscription) or apply plan in dev bypass.
 * Body: { planId: 'pro'|'agency', successUrl?, cancelUrl? }
 */
subscriptionsRouter.post('/checkout', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const userId = user?.sub || (req.body?.userId as string | undefined);
    const planId = String(req.body?.planId || '');
    if (!userId) {
      return res.status(401).json({ error: 'Owner auth required' });
    }
    if (!isSubscriptionPlanId(planId) || planId === 'free') {
      return res.status(400).json({ error: 'planId must be pro or agency' });
    }

    const planMeta = SUBSCRIPTION_PLANS[planId];
    const plans = await listPlans();
    const dbPlan = plans.find((p) => p.id === planId);
    const stripe = getStripe();
    const appBase =
      process.env.PUBLIC_APP_URL ||
      process.env.CORS_ORIGIN ||
      'http://localhost:3000';
    const success =
      (req.body?.successUrl as string) ||
      `${appBase}/subscription-success?session_id={CHECKOUT_SESSION_ID}`;
    const cancel =
      (req.body?.cancelUrl as string) || `${appBase}/subscription-cancel`;

    if (!stripe) {
      const periodEnd = new Date();
      periodEnd.setMonth(periodEnd.getMonth() + 1);
      const sub = await applyPlanToUser(userId, planId, {
        status: 'active',
        currentPeriodEnd: periodEnd,
        canceledAt: null,
      });
      return res.status(201).json({
        mode: 'dev_bypass',
        subscription: sub,
        plan: dbPlan || planMeta,
        message:
          'STRIPE_SECRET_KEY not set — subscription activated for development only',
      });
    }

    const lineItem = dbPlan?.stripePriceId
      ? { price: dbPlan.stripePriceId, quantity: 1 }
      : {
          quantity: 1,
          price_data: {
            currency: 'usd',
            unit_amount: planMeta.priceCentsMonthly,
            recurring: { interval: 'month' as const },
            product_data: {
              name: `ZimStay ${planMeta.name}`,
              description: planMeta.description,
            },
          },
        };

    const session = await stripe.checkout.sessions.create({
      mode: 'subscription',
      payment_method_types: ['card'],
      line_items: [lineItem],
      success_url: success,
      cancel_url: cancel,
      metadata: { userId, planId, type: 'subscription' },
      subscription_data: {
        metadata: { userId, planId, type: 'subscription' },
      },
      client_reference_id: userId,
    });

    res.status(201).json({
      mode: 'stripe',
      sessionId: session.id,
      checkoutUrl: session.url,
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

subscriptionsRouter.post('/confirm', async (req: Request, res: Response) => {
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
    if (session.status !== 'complete' && session.payment_status !== 'paid') {
      return res.status(402).json({ error: 'Checkout not completed' });
    }
    const sub = await applySubscriptionFromCheckoutSession({
      id: session.id,
      mode: session.mode,
      customer:
        typeof session.customer === 'string' ? session.customer : null,
      subscription:
        typeof session.subscription === 'string'
          ? session.subscription
          : null,
      metadata: session.metadata as Record<string, string> | null,
    });
    if (!sub) return res.status(404).json({ error: 'Subscription not applied' });
    const { plan } = await getEffectiveSubscription(sub.userId);
    res.json({ subscription: sub, plan });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/**
 * Upgrade / downgrade.
 * Free → cancel. Paid plans → same as checkout (Stripe or dev bypass).
 */
subscriptionsRouter.post('/change', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const userId = user?.sub || (req.body?.userId as string | undefined);
    const planId = String(req.body?.planId || '');
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    if (!isSubscriptionPlanId(planId)) {
      return res.status(400).json({ error: 'Invalid planId' });
    }
    if (planId === 'free') {
      const sub = await cancelSubscription(userId);
      return res.json({ subscription: sub, planId: 'free' });
    }

    // Delegate to checkout path by mutating body and invoking handler logic inline.
    const planMeta = SUBSCRIPTION_PLANS[planId];
    const plans = await listPlans();
    const dbPlan = plans.find((p) => p.id === planId);
    const stripe = getStripe();
    const appBase =
      process.env.PUBLIC_APP_URL ||
      process.env.CORS_ORIGIN ||
      'http://localhost:3000';
    const success =
      (req.body?.successUrl as string) ||
      `${appBase}/subscription-success?session_id={CHECKOUT_SESSION_ID}`;
    const cancel =
      (req.body?.cancelUrl as string) || `${appBase}/subscription-cancel`;

    if (!stripe) {
      const periodEnd = new Date();
      periodEnd.setMonth(periodEnd.getMonth() + 1);
      const sub = await applyPlanToUser(userId, planId, {
        status: 'active',
        currentPeriodEnd: periodEnd,
        canceledAt: null,
      });
      return res.json({
        mode: 'dev_bypass',
        subscription: sub,
        plan: dbPlan || planMeta,
      });
    }

    const lineItem = dbPlan?.stripePriceId
      ? { price: dbPlan.stripePriceId, quantity: 1 }
      : {
          quantity: 1,
          price_data: {
            currency: 'usd',
            unit_amount: planMeta.priceCentsMonthly,
            recurring: { interval: 'month' as const },
            product_data: {
              name: `ZimStay ${planMeta.name}`,
              description: planMeta.description,
            },
          },
        };

    const session = await stripe.checkout.sessions.create({
      mode: 'subscription',
      payment_method_types: ['card'],
      line_items: [lineItem],
      success_url: success,
      cancel_url: cancel,
      metadata: { userId, planId, type: 'subscription' },
      subscription_data: {
        metadata: { userId, planId, type: 'subscription' },
      },
      client_reference_id: userId,
    });

    res.json({
      mode: 'stripe',
      sessionId: session.id,
      checkoutUrl: session.url,
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

subscriptionsRouter.post('/cancel', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const userId = user?.sub || (req.body?.userId as string | undefined);
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    const sub = await cancelSubscription(userId);
    res.json({ subscription: sub, planId: 'free' });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

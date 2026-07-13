import { v4 as uuidv4 } from 'uuid';
import Stripe from 'stripe';
import { AppDataSource } from '../data-source';
import { Listing } from '../entities/Listing';
import { User } from '../entities/User';
import { Subscription, SubscriptionPlan } from '../entities/Subscription';
import {
  SUBSCRIPTION_PLANS,
  SubscriptionPlanId,
  isSubscriptionPlanId,
} from '../config/monetization';

const ACTIVE_STATUSES = new Set(['active', 'trialing']);

function stripePeriodEnd(stripeSub: unknown): Date {
  const end = (stripeSub as { current_period_end?: number } | null)
    ?.current_period_end;
  if (typeof end === 'number') return new Date(end * 1000);
  const d = new Date();
  d.setMonth(d.getMonth() + 1);
  return d;
}

export function getStripe(): Stripe | null {
  const key = process.env.STRIPE_SECRET_KEY?.trim();
  if (!key) return null;
  return new Stripe(key);
}

export async function seedSubscriptionPlans(): Promise<void> {
  const repo = AppDataSource.getRepository(SubscriptionPlan);
  for (const plan of Object.values(SUBSCRIPTION_PLANS)) {
    const envPrice =
      process.env[`STRIPE_PRICE_${plan.id.toUpperCase()}`]?.trim() || null;
    await repo.save(
      repo.create({
        id: plan.id,
        name: plan.name,
        description: plan.description,
        maxListings: plan.maxListings,
        analyticsAccess: plan.analyticsAccess,
        prioritySupport: plan.prioritySupport,
        priceCentsMonthly: plan.priceCentsMonthly,
        stripePriceId: envPrice,
      }),
    );
  }
}

export async function listPlans(): Promise<SubscriptionPlan[]> {
  const repo = AppDataSource.getRepository(SubscriptionPlan);
  let plans = await repo.find({ order: { priceCentsMonthly: 'ASC' } });
  if (plans.length === 0) {
    await seedSubscriptionPlans();
    plans = await repo.find({ order: { priceCentsMonthly: 'ASC' } });
  }
  return plans;
}

export async function getPlan(planId: string): Promise<SubscriptionPlan | null> {
  return AppDataSource.getRepository(SubscriptionPlan).findOneBy({ id: planId });
}

/** Ensure every owner has at least a Free subscription row. */
export async function ensureFreeSubscription(userId: string): Promise<Subscription> {
  const repo = AppDataSource.getRepository(Subscription);
  let sub = await repo.findOneBy({ userId });
  if (sub) return sub;
  sub = repo.create({
    id: uuidv4(),
    userId,
    planId: 'free',
    status: 'active',
    stripeCustomerId: null,
    stripeSubscriptionId: null,
    currentPeriodEnd: null,
    canceledAt: null,
  });
  return repo.save(sub);
}

export function isSubscriptionActive(sub: Subscription): boolean {
  if (!ACTIVE_STATUSES.has(sub.status)) return false;
  if (sub.planId === 'free') return true;
  if (sub.currentPeriodEnd && new Date(sub.currentPeriodEnd).getTime() < Date.now()) {
    return false;
  }
  return true;
}

export async function getEffectiveSubscription(userId: string): Promise<{
  subscription: Subscription;
  plan: SubscriptionPlan;
}> {
  await seedSubscriptionPlans();
  const subscription = await ensureFreeSubscription(userId);
  let planId = subscription.planId;
  if (!isSubscriptionActive(subscription)) {
    planId = 'free';
  }
  let plan = await getPlan(planId);
  if (!plan) {
    plan = await getPlan('free');
  }
  return { subscription, plan: plan! };
}

export async function countOwnerListings(ownerId: string): Promise<number> {
  return AppDataSource.getRepository(Listing).count({ where: { ownerId } });
}

export async function checkCanCreateListing(ownerId: string): Promise<{
  allowed: boolean;
  listingCount: number;
  maxListings: number;
  planId: string;
  planName: string;
  analyticsAccess: boolean;
  prioritySupport: boolean;
}> {
  const { subscription, plan } = await getEffectiveSubscription(ownerId);
  const listingCount = await countOwnerListings(ownerId);
  const maxListings = plan.maxListings;
  return {
    allowed: listingCount < maxListings,
    listingCount,
    maxListings,
    planId: plan.id,
    planName: plan.name,
    analyticsAccess: plan.analyticsAccess,
    prioritySupport: plan.prioritySupport,
  };
}

export async function applyPlanToUser(
  userId: string,
  planId: SubscriptionPlanId,
  opts: {
    status?: string;
    stripeCustomerId?: string | null;
    stripeSubscriptionId?: string | null;
    currentPeriodEnd?: Date | null;
    canceledAt?: Date | null;
  } = {},
): Promise<Subscription> {
  const repo = AppDataSource.getRepository(Subscription);
  let sub = await ensureFreeSubscription(userId);
  sub.planId = planId;
  sub.status = opts.status ?? 'active';
  if (opts.stripeCustomerId !== undefined) {
    sub.stripeCustomerId = opts.stripeCustomerId;
  }
  if (opts.stripeSubscriptionId !== undefined) {
    sub.stripeSubscriptionId = opts.stripeSubscriptionId;
  }
  if (opts.currentPeriodEnd !== undefined) {
    sub.currentPeriodEnd = opts.currentPeriodEnd;
  }
  if (opts.canceledAt !== undefined) {
    sub.canceledAt = opts.canceledAt;
  }
  return repo.save(sub);
}

export async function cancelSubscription(userId: string): Promise<Subscription> {
  const stripe = getStripe();
  const sub = await ensureFreeSubscription(userId);

  if (stripe && sub.stripeSubscriptionId) {
    try {
      await stripe.subscriptions.update(sub.stripeSubscriptionId, {
        cancel_at_period_end: true,
      });
    } catch {
      // Fall through to local cancel if Stripe fails in test.
    }
  }

  // Immediate downgrade to Free for product simplicity (admin can re-upgrade).
  return applyPlanToUser(userId, 'free', {
    status: 'canceled',
    canceledAt: new Date(),
    stripeSubscriptionId: sub.stripeSubscriptionId,
    stripeCustomerId: sub.stripeCustomerId,
    currentPeriodEnd: sub.currentPeriodEnd,
  });
}

export async function applySubscriptionFromCheckoutSession(session: {
  id: string;
  mode?: string | null;
  customer?: string | null;
  subscription?: string | null;
  metadata?: Record<string, string> | null;
}): Promise<Subscription | null> {
  if (session.mode && session.mode !== 'subscription') return null;
  const userId = session.metadata?.userId;
  const planId = session.metadata?.planId;
  if (!userId || !planId || !isSubscriptionPlanId(planId) || planId === 'free') {
    return null;
  }

  let periodEnd: Date | null = null;
  const stripe = getStripe();
  const stripeSubId =
    typeof session.subscription === 'string' ? session.subscription : null;

  if (stripe && stripeSubId) {
    try {
      const stripeSub = await stripe.subscriptions.retrieve(stripeSubId);
      periodEnd = stripePeriodEnd(stripeSub);
    } catch {
      periodEnd = new Date();
      periodEnd.setMonth(periodEnd.getMonth() + 1);
    }
  } else {
    periodEnd = new Date();
    periodEnd.setMonth(periodEnd.getMonth() + 1);
  }

  return applyPlanToUser(userId, planId, {
    status: 'active',
    stripeCustomerId:
      typeof session.customer === 'string' ? session.customer : null,
    stripeSubscriptionId: stripeSubId,
    currentPeriodEnd: periodEnd,
    canceledAt: null,
  });
}

export async function syncFromStripeSubscription(
  stripeSub: Stripe.Subscription,
): Promise<Subscription | null> {
  const userId = stripeSub.metadata?.userId;
  const planId = stripeSub.metadata?.planId;
  if (!userId) return null;

  const statusMap: Record<string, string> = {
    active: 'active',
    trialing: 'trialing',
    past_due: 'past_due',
    canceled: 'canceled',
    unpaid: 'past_due',
    incomplete: 'incomplete',
    incomplete_expired: 'canceled',
  };
  const status = statusMap[stripeSub.status] || stripeSub.status;

  if (status === 'canceled' || status === 'incomplete') {
    return applyPlanToUser(userId, 'free', {
      status: 'canceled',
      stripeCustomerId:
        typeof stripeSub.customer === 'string' ? stripeSub.customer : null,
      stripeSubscriptionId: stripeSub.id,
      currentPeriodEnd: stripePeriodEnd(stripeSub),
      canceledAt: new Date(),
    });
  }

  const effectivePlan =
    planId && isSubscriptionPlanId(planId) && planId !== 'free'
      ? planId
      : ((await ensureFreeSubscription(userId)).planId as SubscriptionPlanId);

  return applyPlanToUser(userId, isSubscriptionPlanId(effectivePlan) ? effectivePlan : 'pro', {
    status,
    stripeCustomerId:
      typeof stripeSub.customer === 'string' ? stripeSub.customer : null,
    stripeSubscriptionId: stripeSub.id,
    currentPeriodEnd: stripePeriodEnd(stripeSub),
    canceledAt: null,
  });
}

export async function listSubscriptionsAdmin(): Promise<
  Array<Subscription & { userEmail?: string; userName?: string; planName?: string }>
> {
  const subs = await AppDataSource.getRepository(Subscription).find({
    order: { createdAt: 'DESC' },
  });
  const users = await AppDataSource.getRepository(User).find();
  const plans = await listPlans();
  const userMap = new Map(users.map((u) => [u.id, u]));
  const planMap = new Map(plans.map((p) => [p.id, p]));

  return subs.map((s) => ({
    ...s,
    userEmail: userMap.get(s.userId)?.email,
    userName: userMap.get(s.userId)?.name,
    planName: planMap.get(s.planId)?.name ?? s.planId,
  }));
}

export async function subscriptionStats(): Promise<{
  activeSubscribers: number;
  canceledSubscribers: number;
  paidActive: number;
  mrrCents: number;
}> {
  const subs = await AppDataSource.getRepository(Subscription).find();
  const plans = await listPlans();
  const planMap = new Map(plans.map((p) => [p.id, p]));

  let activeSubscribers = 0;
  let canceledSubscribers = 0;
  let paidActive = 0;
  let mrrCents = 0;

  for (const s of subs) {
    if (ACTIVE_STATUSES.has(s.status) && s.planId !== 'free') {
      activeSubscribers += 1;
      paidActive += 1;
      mrrCents += planMap.get(s.planId)?.priceCentsMonthly ?? 0;
    } else if (s.status === 'canceled') {
      canceledSubscribers += 1;
    } else if (ACTIVE_STATUSES.has(s.status) && s.planId === 'free') {
      // free active — not counted as paid subscriber
    }
  }

  return { activeSubscribers, canceledSubscribers, paidActive, mrrCents };
}

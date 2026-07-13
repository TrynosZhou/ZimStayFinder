/** Monetization constants — free listings, featured fees, subscriptions. */
export const MAX_FREE_LISTING_PHOTOS = 5;

/** Featured listing packages (amounts in USD cents for Stripe). */
export const FEATURED_PACKAGES = {
  '7': { days: 7, amountCents: 500, label: '7 days — $5' },
  '14': { days: 14, amountCents: 900, label: '14 days — $9' },
  '30': { days: 30, amountCents: 1500, label: '30 days — $15' },
} as const;

export type FeaturedPackageId = keyof typeof FEATURED_PACKAGES;

export function isFeaturedPackageId(id: string): id is FeaturedPackageId {
  return id in FEATURED_PACKAGES;
}

/**
 * Subscription tiers for agents / property managers.
 * Stripe Price IDs optional — Checkout can use price_data when unset.
 */
export const SUBSCRIPTION_PLANS = {
  free: {
    id: 'free',
    name: 'Free',
    maxListings: 5,
    analyticsAccess: false,
    prioritySupport: false,
    priceCentsMonthly: 0,
    description: 'Up to 5 listings. No analytics.',
  },
  pro: {
    id: 'pro',
    name: 'Pro',
    maxListings: 25,
    analyticsAccess: true,
    prioritySupport: false,
    priceCentsMonthly: 1900,
    description: 'Up to 25 listings + analytics.',
  },
  agency: {
    id: 'agency',
    name: 'Agency',
    maxListings: 200,
    analyticsAccess: true,
    prioritySupport: true,
    priceCentsMonthly: 4900,
    description: 'Up to 200 listings, analytics & priority support.',
  },
} as const;

export type SubscriptionPlanId = keyof typeof SUBSCRIPTION_PLANS;

export function isSubscriptionPlanId(id: string): id is SubscriptionPlanId {
  return id in SUBSCRIPTION_PLANS;
}

export const DEFAULT_COMMISSION_PERCENT = 5;

/** Platform commission % — overridable via COMMISSION_PERCENT env. */
export function getCommissionPercent(): number {
  const raw = process.env.COMMISSION_PERCENT?.trim();
  if (!raw) return DEFAULT_COMMISSION_PERCENT;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0 || n > 100) return DEFAULT_COMMISSION_PERCENT;
  return n;
}

export function calcCommissionAmount(
  amount: number,
  percent: number = getCommissionPercent(),
): number {
  const value = (Number(amount) * Number(percent)) / 100;
  return Math.round(value * 100) / 100;
}


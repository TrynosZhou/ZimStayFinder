-- Phase 1 monetization schema (TypeORM synchronize also applies these).
-- Run manually if synchronize is disabled.

ALTER TABLE listings ADD COLUMN IF NOT EXISTS status VARCHAR NOT NULL DEFAULT 'active';
ALTER TABLE listings ADD COLUMN IF NOT EXISTS "isFeatured" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE listings ADD COLUMN IF NOT EXISTS "featuredUntil" TIMESTAMPTZ NULL;
ALTER TABLE listings ADD COLUMN IF NOT EXISTS "featuredPaymentId" VARCHAR NULL;

CREATE TABLE IF NOT EXISTS featured_payments (
  id UUID PRIMARY KEY,
  "listingId" UUID NOT NULL,
  "ownerId" UUID NOT NULL,
  "packageId" VARCHAR NOT NULL DEFAULT '30',
  days INTEGER NOT NULL,
  "amountCents" INTEGER NOT NULL,
  currency VARCHAR NOT NULL DEFAULT 'usd',
  status VARCHAR NOT NULL DEFAULT 'pending',
  "stripeSessionId" VARCHAR NULL,
  "stripePaymentIntentId" VARCHAR NULL,
  "createdAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "paidAt" TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_featured_payments_listing ON featured_payments ("listingId");
CREATE INDEX IF NOT EXISTS idx_featured_payments_owner ON featured_payments ("ownerId");

-- Phase 3/4 stub tables (created by TypeORM entities as well)
CREATE TABLE IF NOT EXISTS subscription_plans (
  id VARCHAR PRIMARY KEY,
  name VARCHAR NOT NULL,
  "maxListings" INTEGER NOT NULL DEFAULT 0,
  "analyticsAccess" BOOLEAN NOT NULL DEFAULT false,
  "priceCentsMonthly" INTEGER NOT NULL DEFAULT 0,
  "stripePriceId" VARCHAR NULL
);

CREATE TABLE IF NOT EXISTS subscriptions (
  id UUID PRIMARY KEY,
  "userId" UUID NOT NULL UNIQUE,
  "planId" VARCHAR NOT NULL,
  status VARCHAR NOT NULL DEFAULT 'active',
  "stripeCustomerId" VARCHAR NULL,
  "stripeSubscriptionId" VARCHAR NULL,
  "currentPeriodEnd" TIMESTAMPTZ NULL,
  "createdAt" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY,
  "listingId" UUID NOT NULL,
  "ownerId" UUID NOT NULL,
  "tenantId" UUID NULL,
  amount DECIMAL(12,2) NOT NULL,
  "commissionAmount" DECIMAL(12,2) NOT NULL DEFAULT 0,
  "commissionPercent" DECIMAL(5,2) NOT NULL DEFAULT 5,
  status VARCHAR NOT NULL DEFAULT 'pending',
  "paymentReference" VARCHAR NULL,
  "createdAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "completedAt" TIMESTAMPTZ NULL
);

-- Promote an existing user to admin (replace email):
-- UPDATE users SET role = 'admin' WHERE email = 'admin@zimstay.local';

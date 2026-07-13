-- Phase 4b: Stripe Connect flags on users
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS "stripeConnectAccountId" varchar(255) NULL,
  ADD COLUMN IF NOT EXISTS "stripeConnectChargesEnabled" boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS "stripeConnectPayoutsEnabled" boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS "stripeConnectDetailsSubmitted" boolean DEFAULT false;

-- Phase 4: Deal transactions & commissions

ALTER TABLE transactions
  ADD COLUMN IF NOT EXISTS "listingTitle" varchar(255) DEFAULT '',
  ADD COLUMN IF NOT EXISTS "dealType" varchar DEFAULT 'rent',
  ADD COLUMN IF NOT EXISTS currency varchar DEFAULT 'USD',
  ADD COLUMN IF NOT EXISTS "stripePaymentId" varchar(255) NULL,
  ADD COLUMN IF NOT EXISTS "stripeTransferId" varchar(255) NULL,
  ADD COLUMN IF NOT EXISTS notes text DEFAULT '',
  ADD COLUMN IF NOT EXISTS "updatedAt" timestamptz DEFAULT now();

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS "stripeConnectAccountId" varchar(255) NULL;

-- Phase 3: Subscriptions (also applied via TypeORM synchronize: true)

ALTER TABLE subscription_plans
  ADD COLUMN IF NOT EXISTS description text DEFAULT '',
  ADD COLUMN IF NOT EXISTS "prioritySupport" boolean DEFAULT false;

ALTER TABLE subscriptions
  ADD COLUMN IF NOT EXISTS "canceledAt" timestamptz NULL,
  ADD COLUMN IF NOT EXISTS "updatedAt" timestamptz DEFAULT now();

INSERT INTO subscription_plans (id, name, description, "maxListings", "analyticsAccess", "prioritySupport", "priceCentsMonthly", "stripePriceId")
VALUES
  ('free', 'Free', 'Up to 5 listings. No analytics.', 5, false, false, 0, ''),
  ('pro', 'Pro', 'Up to 25 listings + analytics.', 25, true, false, 1900, ''),
  ('agency', 'Agency', 'Up to 200 listings, analytics & priority support.', 200, true, true, 4900, '')
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  "maxListings" = EXCLUDED."maxListings",
  "analyticsAccess" = EXCLUDED."analyticsAccess",
  "prioritySupport" = EXCLUDED."prioritySupport",
  "priceCentsMonthly" = EXCLUDED."priceCentsMonthly";

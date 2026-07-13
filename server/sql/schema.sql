-- ZimStay Finder — PostgreSQL schema for zim_db
-- Run: psql -U postgres -f sql/schema.sql
-- Or use: npm run db:init (TypeORM synchronize)

CREATE DATABASE zim_db
  WITH ENCODING 'UTF8'
       LC_COLLATE 'en_US.utf8'
       LC_CTYPE 'en_US.utf8'
       TEMPLATE template0;

\c zim_db

-- users
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY,
  name VARCHAR NOT NULL,
  email VARCHAR NOT NULL UNIQUE,
  role VARCHAR NOT NULL DEFAULT 'tenant',
  phone VARCHAR NOT NULL DEFAULT '',
  location VARCHAR NOT NULL DEFAULT 'Harare, Zimbabwe',
  token VARCHAR NOT NULL DEFAULT '',
  "passwordHash" VARCHAR NOT NULL DEFAULT '',
  "createdAt" TIMESTAMP NOT NULL DEFAULT NOW()
);

-- listings
CREATE TABLE IF NOT EXISTS listings (
  id UUID PRIMARY KEY,
  "ownerId" UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  "ownerName" VARCHAR NOT NULL DEFAULT '',
  title VARCHAR NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  price DECIMAL(12, 2) NOT NULL,
  currency VARCHAR NOT NULL DEFAULT 'USD',
  country VARCHAR NOT NULL DEFAULT 'Zimbabwe',
  town VARCHAR NOT NULL DEFAULT 'Harare',
  "streetAddress" VARCHAR NOT NULL DEFAULT '',
  amenities JSONB NOT NULL DEFAULT '[]',
  "imageUrls" JSONB NOT NULL DEFAULT '[]',
  "panoramaUrl" VARCHAR NOT NULL DEFAULT '',
  "isAvailable" BOOLEAN NOT NULL DEFAULT TRUE,
  "contactPhone" VARCHAR NOT NULL DEFAULT '',
  latitude DOUBLE PRECISION NOT NULL DEFAULT -17.8252,
  longitude DOUBLE PRECISION NOT NULL DEFAULT 31.0335,
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

-- reviews
CREATE TABLE IF NOT EXISTS reviews (
  id UUID PRIMARY KEY,
  "listingId" UUID NOT NULL,
  "tenantId" UUID NOT NULL,
  "tenantName" VARCHAR NOT NULL DEFAULT '',
  rating INTEGER NOT NULL,
  feedback TEXT NOT NULL DEFAULT '',
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

-- saved_filters
CREATE TABLE IF NOT EXISTS saved_filters (
  id UUID PRIMARY KEY,
  "tenantId" UUID NOT NULL,
  name VARCHAR NOT NULL,
  country VARCHAR NOT NULL DEFAULT 'Zimbabwe',
  town VARCHAR NOT NULL DEFAULT 'All',
  "maxPrice" DECIMAL(12, 2),
  "emailNotificationsEnabled" BOOLEAN NOT NULL DEFAULT FALSE,
  "pushNotificationsEnabled" BOOLEAN NOT NULL DEFAULT TRUE
);

-- inquiries
CREATE TABLE IF NOT EXISTS inquiries (
  id UUID PRIMARY KEY,
  "tenantId" UUID NOT NULL,
  "listingId" UUID NOT NULL,
  "listingTitle" VARCHAR NOT NULL DEFAULT '',
  "agentName" VARCHAR NOT NULL DEFAULT '',
  "agentEmail" VARCHAR NOT NULL DEFAULT '',
  message TEXT NOT NULL DEFAULT '',
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

-- chat_messages
CREATE TABLE IF NOT EXISTS chat_messages (
  id UUID PRIMARY KEY,
  "listingId" UUID NOT NULL,
  "senderId" UUID NOT NULL,
  "senderName" VARCHAR NOT NULL DEFAULT '',
  message TEXT NOT NULL,
  "isFromOwner" BOOLEAN NOT NULL DEFAULT FALSE,
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

-- notifications
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY,
  "tenantId" UUID NOT NULL,
  title VARCHAR NOT NULL DEFAULT '',
  message TEXT NOT NULL DEFAULT '',
  "propertyId" VARCHAR NOT NULL DEFAULT '',
  "isRead" BOOLEAN NOT NULL DEFAULT FALSE,
  timestamp TIMESTAMP NOT NULL DEFAULT NOW()
);

-- favorites (composite primary key)
CREATE TABLE IF NOT EXISTS favorites (
  "tenantId" UUID NOT NULL,
  "listingId" UUID NOT NULL,
  PRIMARY KEY ("tenantId", "listingId")
);

CREATE INDEX IF NOT EXISTS idx_listings_town ON listings(town);
CREATE INDEX IF NOT EXISTS idx_listings_country ON listings(country);
CREATE INDEX IF NOT EXISTS idx_listings_owner ON listings("ownerId");
CREATE INDEX IF NOT EXISTS idx_reviews_listing ON reviews("listingId");
CREATE INDEX IF NOT EXISTS idx_inquiries_listing ON inquiries("listingId");
CREATE INDEX IF NOT EXISTS idx_chat_listing ON chat_messages("listingId");

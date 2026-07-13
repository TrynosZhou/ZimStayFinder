import { Router, Request, Response } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { AppDataSource } from '../data-source';
import { Listing } from '../entities/Listing';
import {
  isActivelyFeatured,
  listingFromBody,
  listingToJson,
} from '../mappers/listing.mapper';
import { MAX_FREE_LISTING_PHOTOS } from '../config/monetization';
import { checkCanCreateListing } from '../services/subscription.service';

export const listingsRouter = Router();
const repo = () => AppDataSource.getRepository(Listing);

function paramId(req: Request): string {
  const id = req.params.id;
  return Array.isArray(id) ? id[0] : id;
}

/** Featured (still active) first, then newest. */
function sortForFeed(listings: Listing[]): Listing[] {
  return [...listings].sort((a, b) => {
    const aFeat = isActivelyFeatured(a) ? 1 : 0;
    const bFeat = isActivelyFeatured(b) ? 1 : 0;
    if (aFeat !== bFeat) return bFeat - aFeat;
    return (
      new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime()
    );
  });
}

async function expireStaleFeatured(listings: Listing[]): Promise<void> {
  const now = Date.now();
  const stale = listings.filter(
    (l) =>
      l.isFeatured &&
      l.featuredUntil &&
      new Date(l.featuredUntil).getTime() <= now,
  );
  if (stale.length === 0) return;
  for (const listing of stale) {
    listing.isFeatured = false;
  }
  await repo().save(stale);
}

listingsRouter.get('/', async (_req: Request, res: Response) => {
  try {
    const listings = await repo().find();
    await expireStaleFeatured(listings);
    res.json({ data: sortForFeed(listings).map(listingToJson) });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

listingsRouter.get('/:id', async (req: Request, res: Response) => {
  try {
    const listing = await repo().findOneBy({ id: paramId(req) });
    if (!listing) return res.status(404).json({ error: 'Not found' });
    await expireStaleFeatured([listing]);
    res.json(listingToJson(listing));
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

listingsRouter.post('/', async (req: Request, res: Response) => {
  try {
    const data = listingFromBody(req.body);
    if ((data.imageUrls?.length ?? 0) > MAX_FREE_LISTING_PHOTOS) {
      return res.status(400).json({
        error: `Listings allow at most ${MAX_FREE_LISTING_PHOTOS} photos`,
      });
    }

    const ownerId = data.ownerId as string | undefined;
    if (ownerId) {
      const listingId = (data.id as string) || '';
      const existing = listingId
        ? await repo().findOneBy({ id: listingId })
        : null;
      // Only enforce on true creates (not idempotent re-push of same id).
      if (!existing) {
        const limits = await checkCanCreateListing(ownerId);
        if (!limits.allowed) {
          return res.status(403).json({
            error: `Listing limit reached (${limits.listingCount}/${limits.maxListings} on ${limits.planName}). Upgrade your plan to add more.`,
            code: 'PLAN_LIMIT',
            planId: limits.planId,
            listingCount: limits.listingCount,
            maxListings: limits.maxListings,
          });
        }
      }
    }

    const listing = repo().create({
      ...data,
      id: (data.id as string) || uuidv4(),
      status: data.status ?? 'active',
      isFeatured: false,
      featuredUntil: null,
      featuredPaymentId: null,
      timestamp: data.timestamp ?? new Date(),
    });
    await repo().save(listing);
    res.status(201).json(listingToJson(listing));
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

listingsRouter.put('/:id', async (req: Request, res: Response) => {
  try {
    const id = paramId(req);
    const existing = await repo().findOneBy({ id });
    if (!existing) return res.status(404).json({ error: 'Not found' });
    const data = listingFromBody(req.body);
    if ((data.imageUrls?.length ?? 0) > MAX_FREE_LISTING_PHOTOS) {
      return res.status(400).json({
        error: `Free listings allow at most ${MAX_FREE_LISTING_PHOTOS} photos`,
      });
    }
    // Never let clients set featured flags via PUT.
    await repo().save({
      ...existing,
      ...data,
      id,
      isFeatured: existing.isFeatured,
      featuredUntil: existing.featuredUntil,
      featuredPaymentId: existing.featuredPaymentId,
    });
    const updated = await repo().findOneBy({ id });
    res.json(listingToJson(updated!));
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

listingsRouter.delete('/:id', async (req: Request, res: Response) => {
  try {
    const result = await repo().delete({ id: paramId(req) });
    if (!result.affected) return res.status(404).json({ error: 'Not found' });
    res.status(204).send();
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

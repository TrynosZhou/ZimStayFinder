import { Listing } from '../entities/Listing';
import { MAX_FREE_LISTING_PHOTOS } from '../config/monetization';

function clampImageUrls(urls: unknown): string[] {
  const list = Array.isArray(urls) ? (urls as string[]) : [];
  return list.slice(0, MAX_FREE_LISTING_PHOTOS);
}

function isActivelyFeatured(listing: Listing): boolean {
  if (!listing.isFeatured) return false;
  if (!listing.featuredUntil) return listing.isFeatured;
  return new Date(listing.featuredUntil).getTime() > Date.now();
}

/** Maps TypeORM Listing entity to Flutter-compatible JSON (camelCase). */
export function listingToJson(listing: Listing) {
  const featured = isActivelyFeatured(listing);
  return {
    id: listing.id,
    ownerId: listing.ownerId,
    ownerName: listing.ownerName,
    title: listing.title,
    description: listing.description,
    price: Number(listing.price),
    currency: listing.currency,
    country: listing.country,
    town: listing.town,
    streetAddress: listing.streetAddress,
    amenities: listing.amenities ?? [],
    imageUrls: listing.imageUrls ?? [],
    panoramaUrl: listing.panoramaUrl ?? '',
    listingPurpose: listing.listingPurpose ?? 'rent',
    isAvailable: listing.isAvailable,
    contactPhone: listing.contactPhone,
    latitude: Number(listing.latitude),
    longitude: Number(listing.longitude),
    status: listing.status ?? 'active',
    isFeatured: featured,
    featuredUntil: listing.featuredUntil
      ? new Date(listing.featuredUntil).toISOString()
      : null,
    featuredPaymentId: listing.featuredPaymentId ?? null,
    timestamp: listing.timestamp?.toISOString?.() ?? new Date().toISOString(),
  };
}

export function listingFromBody(body: Record<string, unknown>): Partial<Listing> {
  return {
    id: body.id as string,
    ownerId: body.ownerId as string,
    ownerName: (body.ownerName as string) ?? '',
    title: body.title as string,
    description: (body.description as string) ?? '',
    price: Number(body.price),
    currency: (body.currency as string) ?? 'USD',
    country: (body.country as string) ?? 'Zimbabwe',
    town: (body.town as string) ?? 'Harare',
    streetAddress: (body.streetAddress as string) ?? '',
    amenities: (body.amenities as string[]) ?? [],
    imageUrls: clampImageUrls(body.imageUrls),
    panoramaUrl: (body.panoramaUrl as string) ?? '',
    listingPurpose: (body.listingPurpose as string) ?? 'rent',
    isAvailable: body.isAvailable !== false,
    contactPhone: (body.contactPhone as string) ?? '',
    latitude: Number(body.latitude ?? -17.8252),
    longitude: Number(body.longitude ?? 31.0335),
    status: (body.status as string) ?? 'active',
    // Clients cannot self-feature; preserve via merge on PUT, default on create.
    timestamp: body.timestamp
      ? new Date(body.timestamp as string)
      : new Date(),
  };
}

export { isActivelyFeatured };

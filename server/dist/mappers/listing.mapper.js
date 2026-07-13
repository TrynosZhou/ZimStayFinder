"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.listingToJson = listingToJson;
exports.listingFromBody = listingFromBody;
/** Maps TypeORM Listing entity to Flutter-compatible JSON (camelCase). */
function listingToJson(listing) {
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
        timestamp: listing.timestamp?.toISOString?.() ?? new Date().toISOString(),
    };
}
function listingFromBody(body) {
    return {
        id: body.id,
        ownerId: body.ownerId,
        ownerName: body.ownerName ?? '',
        title: body.title,
        description: body.description ?? '',
        price: Number(body.price),
        currency: body.currency ?? 'USD',
        country: body.country ?? 'Zimbabwe',
        town: body.town ?? 'Harare',
        streetAddress: body.streetAddress ?? '',
        amenities: body.amenities ?? [],
        imageUrls: body.imageUrls ?? [],
        panoramaUrl: body.panoramaUrl ?? '',
        listingPurpose: body.listingPurpose ?? 'rent',
        isAvailable: body.isAvailable !== false,
        contactPhone: body.contactPhone ?? '',
        latitude: Number(body.latitude ?? -17.8252),
        longitude: Number(body.longitude ?? 31.0335),
        timestamp: body.timestamp
            ? new Date(body.timestamp)
            : new Date(),
    };
}

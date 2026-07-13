"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
require("reflect-metadata");
const dotenv_1 = __importDefault(require("dotenv"));
const data_source_1 = require("./data-source");
const User_1 = require("./entities/User");
const Listing_1 = require("./entities/Listing");
const Review_1 = require("./entities/Review");
const demo_ids_1 = require("./demo-ids");
const auth_1 = require("./utils/auth");
dotenv_1.default.config();
const PANORAMA_DEMO = 'https://photo-sphere-viewer-data.netlify.app/assets/sphere.jpg';
async function seed() {
    await data_source_1.AppDataSource.initialize();
    const userRepo = data_source_1.AppDataSource.getRepository(User_1.User);
    const listingRepo = data_source_1.AppDataSource.getRepository(Listing_1.Listing);
    const reviewRepo = data_source_1.AppDataSource.getRepository(Review_1.Review);
    const count = await listingRepo.count();
    if (count > 0) {
        console.log('Database already seeded, skipping.');
        process.exit(0);
    }
    const { owner, tenant, intlOwnerUk, intlOwnerZa, listings: L, reviews: R } = demo_ids_1.DEMO_IDS;
    await userRepo.save([
        {
            id: owner,
            name: 'Tendai Moyo',
            email: 'owner@zimstay.demo',
            role: 'owner',
            phone: '+263771234567',
            location: 'Borrowdale, Harare',
            passwordHash: (0, auth_1.hashPassword)('demo1234'),
            token: '',
        },
        {
            id: tenant,
            name: 'Rudo Chikwanda',
            email: 'tenant@zimstay.demo',
            role: 'tenant',
            phone: '+263772345678',
            location: 'Hillside, Bulawayo',
            passwordHash: (0, auth_1.hashPassword)('demo1234'),
            token: '',
        },
        {
            id: intlOwnerUk,
            name: 'James Wright',
            email: 'owner.uk@zimstay.demo',
            role: 'owner',
            phone: '+442071234567',
            location: 'London, UK',
            passwordHash: (0, auth_1.hashPassword)('demo1234'),
            token: '',
        },
        {
            id: intlOwnerZa,
            name: 'Nomsa Dlamini',
            email: 'owner.za@zimstay.demo',
            role: 'owner',
            phone: '+27211234567',
            location: 'Cape Town, South Africa',
            passwordHash: (0, auth_1.hashPassword)('demo1234'),
            token: '',
        },
    ]);
    const listings = [
        {
            id: L.l1,
            ownerId: owner,
            ownerName: 'Tendai Moyo',
            title: '3-Bedroom House in Borrowdale',
            description: 'Spacious family home with borehole, solar backup, and fenced yard.',
            price: 850,
            town: 'Harare',
            streetAddress: '12 Borrowdale Brook Drive',
            amenities: ['Borehole', 'Solar backup', 'Fenced', 'Parking'],
            imageUrls: [
                'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=800',
                'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=800',
            ],
            panoramaUrl: PANORAMA_DEMO,
            contactPhone: '+263771234567',
            latitude: -17.795,
            longitude: 31.052,
        },
        {
            id: L.l2,
            ownerId: owner,
            ownerName: 'Tendai Moyo',
            title: 'Modern 2-Bed Apartment in Hillside',
            description: 'Secure complex with Wi-Fi, parking, and backup generator.',
            price: 450,
            town: 'Bulawayo',
            streetAddress: '8 Hillside Road',
            amenities: ['Wi-Fi', 'Parking', 'Fenced'],
            imageUrls: [
                'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=800',
            ],
            panoramaUrl: PANORAMA_DEMO,
            contactPhone: '+263771234567',
            latitude: -20.156,
            longitude: 28.585,
        },
        {
            id: L.l3,
            ownerId: owner,
            ownerName: 'Tendai Moyo',
            title: 'Cottage near Mutare Vumba',
            description: 'Quiet cottage with mountain views and borehole water.',
            price: 320,
            town: 'Mutare',
            streetAddress: 'Vumba Road',
            amenities: ['Borehole', 'Pets Allowed', 'Parking'],
            imageUrls: [
                'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=800',
            ],
            contactPhone: '+263771234567',
            latitude: -18.9707,
            longitude: 32.6709,
        },
        {
            id: L.l4,
            ownerId: owner,
            ownerName: 'Tendai Moyo',
            title: '4-Bedroom Home in Gweru',
            description: 'Large property with solar backup near MSU.',
            price: 600,
            town: 'Gweru',
            listingPurpose: 'sale',
            streetAddress: '15 Ascot Drive',
            amenities: ['Solar backup', 'Fenced', 'Parking', 'Borehole'],
            imageUrls: [
                'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=800',
            ],
            panoramaUrl: PANORAMA_DEMO,
            contactPhone: '+263771234567',
            latitude: -19.45,
            longitude: 29.8167,
        },
        {
            id: L.l5,
            ownerId: intlOwnerUk,
            ownerName: 'James Wright',
            title: '2-Bed Flat in London',
            description: 'Bright flat near transport links.',
            price: 2200,
            country: 'United Kingdom',
            listingPurpose: 'sale',
            town: 'London',
            streetAddress: '42 Camden High Street',
            amenities: ['Wi-Fi', 'Parking'],
            imageUrls: [
                'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800',
            ],
            contactPhone: '+442071234567',
            latitude: 51.539,
            longitude: -0.1426,
        },
        {
            id: L.l6,
            ownerId: intlOwnerZa,
            ownerName: 'Nomsa Dlamini',
            title: '3-Bed House in Cape Town',
            description: 'Sea-view home in Sea Point.',
            price: 1500,
            country: 'South Africa',
            town: 'Cape Town',
            streetAddress: '7 Beach Road, Sea Point',
            amenities: ['Solar backup', 'Parking', 'Fenced'],
            imageUrls: [
                'https://images.unsplash.com/photo-1613490493576-7fde63acd811?w=800',
            ],
            panoramaUrl: PANORAMA_DEMO,
            contactPhone: '+27211234567',
            latitude: -33.9173,
            longitude: 18.387,
        },
    ];
    for (const data of listings) {
        await listingRepo.save(listingRepo.create({ ...data, timestamp: new Date() }));
    }
    await reviewRepo.save([
        {
            id: R.r1,
            listingId: L.l1,
            tenantId: tenant,
            tenantName: 'Rudo Chikwanda',
            rating: 5,
            feedback: 'Excellent borehole and solar setup!',
        },
        {
            id: R.r2,
            listingId: L.l2,
            tenantId: tenant,
            tenantName: 'Rudo Chikwanda',
            rating: 4,
            feedback: 'Great location in Hillside.',
        },
        {
            id: R.r3,
            listingId: L.l3,
            tenantId: tenant,
            tenantName: 'Rudo Chikwanda',
            rating: 5,
            feedback: 'Peaceful Vumba cottage.',
        },
    ]);
    console.log('Seeded 4 users, 6 listings, and 3 reviews into zim_db.');
    process.exit(0);
}
seed().catch((err) => {
    console.error(err);
    process.exit(1);
});

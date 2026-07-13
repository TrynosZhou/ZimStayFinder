import 'reflect-metadata';
import dotenv from 'dotenv';
import { AppDataSource } from './data-source';
import { User } from './entities/User';
import { Listing } from './entities/Listing';
import { Review } from './entities/Review';
import { DEMO_IDS } from './demo-ids';
import { hashPassword } from './utils/auth';

dotenv.config();

const PANORAMA_DEMO =
  'https://photo-sphere-viewer-data.netlify.app/assets/sphere.jpg';

async function seed() {
  await AppDataSource.initialize();
  const userRepo = AppDataSource.getRepository(User);
  const listingRepo = AppDataSource.getRepository(Listing);
  const reviewRepo = AppDataSource.getRepository(Review);

  const { owner, tenant, intlOwnerUk, intlOwnerZa, listings: L, reviews: R } =
    DEMO_IDS;

  const userCount = await userRepo.count();
  if (userCount === 0) {
    await userRepo.save([
      {
        id: owner,
        name: 'Tendai Moyo',
        email: 'owner@zimstay.demo',
        role: 'owner',
        phone: '+263771234567',
        location: 'Borrowdale, Harare',
        passwordHash: hashPassword('demo1234'),
        token: '',
      },
      {
        id: tenant,
        name: 'Rudo Chikwanda',
        email: 'tenant@zimstay.demo',
        role: 'tenant',
        phone: '+263772345678',
        location: 'Hillside, Bulawayo',
        passwordHash: hashPassword('demo1234'),
        token: '',
      },
      {
        id: intlOwnerUk,
        name: 'James Wright',
        email: 'owner.uk@zimstay.demo',
        role: 'owner',
        phone: '+442071234567',
        location: 'London, UK',
        passwordHash: hashPassword('demo1234'),
        token: '',
      },
      {
        id: intlOwnerZa,
        name: 'Nomsa Dlamini',
        email: 'owner.za@zimstay.demo',
        role: 'owner',
        phone: '+27211234567',
        location: 'Cape Town, South Africa',
        passwordHash: hashPassword('demo1234'),
        token: '',
      },
    ]);
  }

  const listings: Partial<Listing>[] = [
    {
      id: L.l1,
      ownerId: owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bedroom House in Borrowdale',
      description:
        'Spacious family home with borehole, solar backup, and fenced yard.',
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
    {
      id: L.l7,
      ownerId: owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bedroom House to Let in Masvingo',
      description:
        'Quiet family home near Great Zimbabwe ruins with borehole and solar backup.',
      price: 400,
      town: 'Masvingo',
      listingPurpose: 'rent',
      streetAddress: '22 Rhododendron Avenue',
      amenities: ['Borehole', 'Solar backup', 'Fenced', 'Parking'],
      imageUrls: [
        'https://images.unsplash.com/photo-1570129477492-45c003edd2be?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -20.0637,
      longitude: 30.8276,
    },
    {
      id: L.l8,
      ownerId: owner,
      ownerName: 'Tendai Moyo',
      title: '2-Bed Cottage for Sale in Masvingo',
      description: 'Affordable cottage close to town centre.',
      price: 35000,
      town: 'Masvingo',
      listingPurpose: 'sale',
      streetAddress: '5 Rujeko Drive',
      amenities: ['Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1568605114967-8130f3a36994?w=800',
      ],
      panoramaUrl: PANORAMA_DEMO,
      contactPhone: '+263771234567',
      latitude: -20.0745,
      longitude: 30.832,
    },
    {
      id: L.l9,
      ownerId: owner,
      ownerName: 'Tendai Moyo',
      title: 'Lodge Cottage to Let — Victoria Falls',
      description: 'Tourist-friendly cottage near the Falls.',
      price: 700,
      town: 'Victoria Falls',
      listingPurpose: 'rent',
      streetAddress: '14 Mosi-oa-Tunya Road',
      amenities: ['Wi-Fi', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1600047509807-ba8f99d2cdde?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -17.9316,
      longitude: 25.83,
    },
    {
      id: L.l10,
      ownerId: owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bed House in Kwekwe',
      description: 'Spacious home with borehole near CBD.',
      price: 380,
      town: 'Kwekwe',
      listingPurpose: 'rent',
      streetAddress: '9 Amaveni Extension',
      amenities: ['Borehole', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1605276374104-dee2a0ed3cd6?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -18.928,
      longitude: 29.814,
    },
  ];

  let inserted = 0;
  for (const data of listings) {
    const existing = await listingRepo.findOneBy({ id: data.id as string });
    if (!existing) {
      await listingRepo.save(
        listingRepo.create({ ...data, timestamp: new Date() }),
      );
      inserted += 1;
    }
  }

  const reviewCount = await reviewRepo.count();
  if (reviewCount === 0) {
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
  }

  const total = await listingRepo.count();
  console.log(
    `Seed complete. Inserted ${inserted} new listings. Total listings in zim_db: ${total}`,
  );
  process.exit(0);
}

seed().catch((err) => {
  console.error(err);
  process.exit(1);
});

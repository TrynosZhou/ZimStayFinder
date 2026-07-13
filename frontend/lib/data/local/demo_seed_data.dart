import 'package:zimstay_finder/core/constants/app_constants.dart';
import 'package:zimstay_finder/core/utils/local_jwt_service.dart';
import 'package:zimstay_finder/data/local/demo_ids.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';
import 'package:zimstay_finder/domain/models/review_model.dart';
import 'package:zimstay_finder/domain/models/user_model.dart';

class DemoSeedData {
  DemoSeedData._();

  static const panoramaDemoUrl =
      'https://photo-sphere-viewer-data.netlify.app/assets/sphere.jpg';

  static const demoOwnerId = DemoIds.owner;
  static const demoTenantId = DemoIds.tenant;

  static final demoUsers = [
    UserModel(
      id: DemoIds.owner,
      name: 'Tendai Moyo',
      email: 'owner@zimstay.demo',
      role: UserRole.owner,
      phone: '+263771234567',
      location: 'Borrowdale, Harare',
      passwordHash: LocalJwtService.generatePasswordHash('demo1234'),
    ),
    UserModel(
      id: DemoIds.tenant,
      name: 'Rudo Chikwanda',
      email: 'tenant@zimstay.demo',
      role: UserRole.tenant,
      phone: '+263772345678',
      location: 'Hillside, Bulawayo',
      passwordHash: LocalJwtService.generatePasswordHash('demo1234'),
    ),
  ];

  static final listings = [
    ListingModel(
      id: DemoIds.listing1,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bedroom House in Borrowdale',
      description:
          'Spacious family home with borehole, solar backup, and fenced yard. '
          'Close to schools and shopping. Ideal during load shedding with full inverter setup.',
      price: 850,
      town: 'Harare',
      streetAddress: '12 Borrowdale Brook Drive',
      amenities: ['Borehole', 'Solar backup', 'Fenced', 'Parking'],
      imageUrls: [
        'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=800',
        'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=800',
      ],
      panoramaUrl: panoramaDemoUrl,
      contactPhone: '+263771234567',
      latitude: -17.7950,
      longitude: 31.0520,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
    ),
    ListingModel(
      id: DemoIds.listing2,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: 'Modern 2-Bed Apartment in Hillside',
      description:
          'Secure complex with Wi-Fi, parking, and backup generator. Walking distance to CBD.',
      price: 450,
      town: 'Bulawayo',
      streetAddress: '8 Hillside Road',
      amenities: ['Wi-Fi', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=800',
      ],
      panoramaUrl: panoramaDemoUrl,
      contactPhone: '+263771234567',
      latitude: -20.1560,
      longitude: 28.5850,
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
    ),
    ListingModel(
      id: DemoIds.listing3,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: 'Cottage near Mutare Vumba',
      description:
          'Quiet cottage with mountain views, borehole water, and pets allowed. Perfect weekend retreat.',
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
      timestamp: DateTime.now().subtract(const Duration(days: 7)),
    ),
    ListingModel(
      id: DemoIds.listing4,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: '4-Bedroom Home in Gweru',
      description:
          'Large property with solar backup and fenced garden. Near Midlands State University.',
      price: 600,
      town: 'Gweru',
      listingPurpose: ListingPurpose.sale,
      streetAddress: '15 Ascot Drive',
      amenities: ['Solar backup', 'Fenced', 'Parking', 'Borehole'],
      imageUrls: [
        'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=800',
      ],
      panoramaUrl: panoramaDemoUrl,
      contactPhone: '+263771234567',
      latitude: -19.4500,
      longitude: 29.8167,
      timestamp: DateTime.now().subtract(const Duration(days: 10)),
    ),
    ListingModel(
      id: DemoIds.listing5,
      ownerId: DemoIds.intlOwnerUk,
      ownerName: 'James Wright',
      title: '2-Bed Flat in London',
      description: 'Bright flat near transport links. Modern kitchen and central heating.',
      price: 2200,
      country: 'United Kingdom',
      listingPurpose: ListingPurpose.sale,
      town: 'London',
      streetAddress: '42 Camden High Street',
      amenities: ['Wi-Fi', 'Parking'],
      imageUrls: [
        'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800',
      ],
      contactPhone: '+442071234567',
      latitude: 51.5390,
      longitude: -0.1426,
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
    ),
    ListingModel(
      id: DemoIds.listing6,
      ownerId: DemoIds.intlOwnerZa,
      ownerName: 'Nomsa Dlamini',
      title: '3-Bed House in Cape Town',
      description: 'Sea-view home with solar panels and secure parking in Sea Point.',
      price: 1500,
      country: 'South Africa',
      town: 'Cape Town',
      streetAddress: '7 Beach Road, Sea Point',
      amenities: ['Solar backup', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1613490493576-7fde63acd811?w=800',
      ],
      panoramaUrl: panoramaDemoUrl,
      contactPhone: '+27211234567',
      latitude: -33.9173,
      longitude: 18.3870,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    ListingModel(
      id: DemoIds.listing7,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bedroom House to Let in Masvingo',
      description:
          'Quiet family home near Great Zimbabwe ruins. Borehole water, '
          'fenced yard, and solar backup for reliable power.',
      price: 400,
      town: 'Masvingo',
      listingPurpose: ListingPurpose.rent,
      streetAddress: '22 Rhododendron Avenue',
      amenities: ['Borehole', 'Solar backup', 'Fenced', 'Parking'],
      imageUrls: [
        'https://images.unsplash.com/photo-1570129477492-45c003edd2be?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -20.0637,
      longitude: 30.8276,
      timestamp: DateTime.now().subtract(const Duration(days: 4)),
    ),
    ListingModel(
      id: DemoIds.listing8,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: '2-Bed Cottage for Sale in Masvingo',
      description:
          'Affordable cottage close to town centre. Ideal starter home with parking.',
      price: 35000,
      town: 'Masvingo',
      listingPurpose: ListingPurpose.sale,
      streetAddress: '5 Rujeko Drive',
      amenities: ['Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1568605114967-8130f3a36994?w=800',
      ],
      panoramaUrl: panoramaDemoUrl,
      contactPhone: '+263771234567',
      latitude: -20.0745,
      longitude: 30.8320,
      timestamp: DateTime.now().subtract(const Duration(days: 6)),
    ),
    ListingModel(
      id: DemoIds.listing9,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: 'Lodge Cottage to Let — Victoria Falls',
      description:
          'Tourist-friendly cottage near the Falls. Wi-Fi, parking, and secure fencing.',
      price: 700,
      town: 'Victoria Falls',
      listingPurpose: ListingPurpose.rent,
      streetAddress: '14 Mosi-oa-Tunya Road',
      amenities: ['Wi-Fi', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1600047509807-ba8f99d2cdde?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -17.9316,
      longitude: 25.8300,
      timestamp: DateTime.now().subtract(const Duration(days: 8)),
    ),
    ListingModel(
      id: DemoIds.listing10,
      ownerId: DemoIds.owner,
      ownerName: 'Tendai Moyo',
      title: '3-Bed House in Kwekwe',
      description:
          'Spacious home with borehole and parking. Close to CBD and schools.',
      price: 380,
      town: 'Kwekwe',
      listingPurpose: ListingPurpose.rent,
      streetAddress: '9 Amaveni Extension',
      amenities: ['Borehole', 'Parking', 'Fenced'],
      imageUrls: [
        'https://images.unsplash.com/photo-1605276374104-dee2a0ed3cd6?w=800',
      ],
      contactPhone: '+263771234567',
      latitude: -18.9280,
      longitude: 29.8140,
      timestamp: DateTime.now().subtract(const Duration(hours: 20)),
    ),
  ];

  static final reviews = [
    ReviewModel(
      id: DemoIds.review1,
      listingId: DemoIds.listing1,
      tenantId: DemoIds.tenant,
      tenantName: 'Rudo Chikwanda',
      rating: 5,
      feedback: 'Excellent borehole and solar setup — no load shedding worries!',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    ReviewModel(
      id: DemoIds.review2,
      listingId: DemoIds.listing2,
      tenantId: DemoIds.tenant,
      tenantName: 'Rudo Chikwanda',
      rating: 4,
      feedback: 'Great location in Hillside, landlord was very responsive.',
      timestamp: DateTime.now().subtract(const Duration(days: 4)),
    ),
    ReviewModel(
      id: DemoIds.review3,
      listingId: DemoIds.listing3,
      tenantId: DemoIds.tenant,
      tenantName: 'Rudo Chikwanda',
      rating: 5,
      feedback: 'Peaceful Vumba cottage, pets welcome as advertised.',
      timestamp: DateTime.now().subtract(const Duration(days: 6)),
    ),
  ];
}

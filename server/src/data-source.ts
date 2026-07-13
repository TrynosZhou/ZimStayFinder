import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { User } from './entities/User';
import { Listing } from './entities/Listing';
import { Review, SavedFilter, Inquiry, ChatMessage, PropertyNotification, Favorite } from './entities/Review';
import { FeaturedPayment } from './entities/FeaturedPayment';
import { Subscription, SubscriptionPlan } from './entities/Subscription';
import { DealTransaction } from './entities/Transaction';

export const AppDataSource = new DataSource({
  type: 'postgres',
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT || '5432', 10),
  username: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'admin',
  database: process.env.DB_NAME || 'zim_db',
  synchronize: true,
  logging: process.env.NODE_ENV === 'development',
  entities: [
    User,
    Listing,
    Review,
    SavedFilter,
    Inquiry,
    ChatMessage,
    PropertyNotification,
    Favorite,
    FeaturedPayment,
    SubscriptionPlan,
    Subscription,
    DealTransaction,
  ],
});

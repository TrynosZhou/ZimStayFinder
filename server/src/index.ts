import 'reflect-metadata';
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { AppDataSource } from './data-source';
import { listingsRouter } from './routes/listings';
import { syncRouter } from './routes/sync';
import { authRouter } from './routes/auth';
import { uploadsRouter, UPLOADS_DIR } from './routes/uploads';
import { paymentsRouter } from './routes/payments';
import { subscriptionsRouter } from './routes/subscriptions';
import { transactionsRouter } from './routes/transactions';
import { connectRouter } from './routes/connect';
import { stripeWebhookHandler } from './routes/stripeWebhook';
import { adminRouter } from './routes/admin';
import { verifyToken } from './utils/auth';
import { seedSubscriptionPlans } from './services/subscription.service';

dotenv.config();

const app = express();
const PORT = parseInt(process.env.PORT || '3000', 10);
const API_KEY = process.env.API_KEY || 'zimstay_dev_api_key';

app.use(
  cors({
    origin: process.env.CORS_ORIGIN || '*',
  }),
);

/**
 * Stripe webhooks need the raw body for signature verification.
 * Must be registered BEFORE express.json().
 */
app.post(
  '/api/payments/stripe-webhook',
  express.raw({ type: 'application/json' }),
  stripeWebhookHandler,
);

app.use(express.json());

app.use('/uploads', express.static(UPLOADS_DIR));

/** API key or valid user JWT required for /api routes (webhook already handled). */
app.use('/api', (req, res, next) => {
  if (req.path === '/payments/stripe-webhook') return next();
  const apiKey = req.headers['apikey'] as string | undefined;
  const auth = req.headers.authorization as string | undefined;
  const bearer = auth?.replace(/^Bearer\s+/i, '');
  if (apiKey === API_KEY || bearer === API_KEY) return next();
  if (bearer && verifyToken(bearer)) return next();
  res.status(401).json({ error: 'Unauthorized — invalid API key or token' });
});

app.use('/api/auth', authRouter);
app.use('/api/listings', listingsRouter);
app.use('/api/sync', syncRouter);
app.use('/api/uploads', uploadsRouter);
app.use('/api/payments', paymentsRouter);
app.use('/api/subscriptions', subscriptionsRouter);
app.use('/api/transactions', transactionsRouter);
app.use('/api/connect', connectRouter);
app.use('/api/admin', adminRouter);

app.get('/', (_req, res) => {
  res.json({
    name: 'ZimStay Finder API',
    version: '1.1.0',
    orm: 'TypeORM',
    database: 'PostgreSQL',
    monetization: {
      phase1: ['free_listings', 'featured_fees'],
      phase3: ['subscriptions'],
      phase4: ['commissions', 'transactions', 'stripe_connect'],
    },
    endpoints: [
      '/api/auth/register',
      '/api/auth/login',
      '/api/auth/me',
      '/api/listings',
      '/api/uploads',
      '/api/payments/featured-packages',
      '/api/payments/featured/checkout',
      '/api/payments/featured/confirm',
      '/api/payments/stripe-webhook',
      '/api/subscriptions/plans',
      '/api/subscriptions/me',
      '/api/subscriptions/checkout',
      '/api/subscriptions/cancel',
      '/api/transactions/me',
      '/api/transactions',
      '/api/connect/status',
      '/api/connect/onboard',
      '/api/connect/deal-checkout',
      '/api/admin/overview',
      '/api/admin/featured',
      '/api/admin/subscriptions',
      '/api/admin/transactions',
      '/api/sync/pull',
      '/api/sync/health',
    ],
  });
});

async function bootstrap() {
  await AppDataSource.initialize();
  console.log('TypeORM connected to PostgreSQL');
  await seedSubscriptionPlans();
  console.log('Subscription plans seeded (free / pro / agency)');

  app.listen(PORT, () => {
    console.log(`ZimStay API running on http://localhost:${PORT}`);
    console.log(`Connect: http://localhost:${PORT}/api/connect/status`);
  });
}

bootstrap().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});

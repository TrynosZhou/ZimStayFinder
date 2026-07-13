import Stripe from 'stripe';
import { AppDataSource } from '../data-source';
import { User } from '../entities/User';
import { getStripe } from './subscription.service';

export type ConnectStatus = {
  configured: boolean;
  mode: 'stripe' | 'dev_bypass';
  accountId: string | null;
  chargesEnabled: boolean;
  payoutsEnabled: boolean;
  detailsSubmitted: boolean;
  onboarded: boolean;
  email?: string;
};

function appBaseUrl(): string {
  return (
    process.env.PUBLIC_APP_URL ||
    process.env.CORS_ORIGIN ||
    'http://localhost:3000'
  ).replace(/\/$/, '');
}

export async function getConnectStatus(userId: string): Promise<ConnectStatus> {
  const user = await AppDataSource.getRepository(User).findOneBy({ id: userId });
  if (!user) throw new Error('User not found');

  const stripe = getStripe();
  if (!stripe) {
    return {
      configured: false,
      mode: 'dev_bypass',
      accountId: user.stripeConnectAccountId,
      chargesEnabled: !!user.stripeConnectAccountId,
      payoutsEnabled: !!user.stripeConnectAccountId,
      detailsSubmitted: !!user.stripeConnectAccountId,
      onboarded: !!user.stripeConnectAccountId,
      email: user.email,
    };
  }

  if (user.stripeConnectAccountId) {
    try {
      await syncConnectAccountFromStripe(user.stripeConnectAccountId);
      const refreshed = await AppDataSource.getRepository(User).findOneBy({
        id: userId,
      });
      if (refreshed) {
        return statusFromUser(refreshed, true);
      }
    } catch {
      // fall through to local flags
    }
  }

  return statusFromUser(user, true);
}

function statusFromUser(user: User, configured: boolean): ConnectStatus {
  const onboarded =
    !!user.stripeConnectAccountId &&
    user.stripeConnectDetailsSubmitted &&
    user.stripeConnectChargesEnabled;
  return {
    configured,
    mode: configured ? 'stripe' : 'dev_bypass',
    accountId: user.stripeConnectAccountId,
    chargesEnabled: user.stripeConnectChargesEnabled,
    payoutsEnabled: user.stripeConnectPayoutsEnabled,
    detailsSubmitted: user.stripeConnectDetailsSubmitted,
    onboarded,
    email: user.email,
  };
}

export async function syncConnectAccountFromStripe(
  accountId: string,
): Promise<User | null> {
  const stripe = getStripe();
  if (!stripe) return null;

  const account = await stripe.accounts.retrieve(accountId);
  const repo = AppDataSource.getRepository(User);
  const user =
    (await repo.findOneBy({ stripeConnectAccountId: accountId })) ||
    (account.metadata?.userId
      ? await repo.findOneBy({ id: account.metadata.userId })
      : null);
  if (!user) return null;

  user.stripeConnectAccountId = account.id;
  user.stripeConnectChargesEnabled = !!account.charges_enabled;
  user.stripeConnectPayoutsEnabled = !!account.payouts_enabled;
  user.stripeConnectDetailsSubmitted = !!account.details_submitted;
  return repo.save(user);
}

/**
 * Create Express Connect account (or reuse) and return Account Link URL.
 */
export async function startConnectOnboarding(
  userId: string,
  opts: { refreshUrl?: string; returnUrl?: string } = {},
): Promise<{
  mode: 'stripe' | 'dev_bypass';
  accountId: string;
  onboardingUrl: string | null;
  status: ConnectStatus;
}> {
  const repo = AppDataSource.getRepository(User);
  const user = await repo.findOneBy({ id: userId });
  if (!user) throw new Error('User not found');
  if (user.role !== 'owner' && user.role !== 'admin') {
    throw new Error('Only property owners can connect payouts');
  }

  const stripe = getStripe();
  if (!stripe) {
    // Dev: fake connected account so split-payment path can be tested offline.
    user.stripeConnectAccountId = user.stripeConnectAccountId || `acct_dev_${user.id.slice(0, 8)}`;
    user.stripeConnectChargesEnabled = true;
    user.stripeConnectPayoutsEnabled = true;
    user.stripeConnectDetailsSubmitted = true;
    await repo.save(user);
    return {
      mode: 'dev_bypass',
      accountId: user.stripeConnectAccountId,
      onboardingUrl: null,
      status: statusFromUser(user, false),
    };
  }

  let accountId = user.stripeConnectAccountId;
  if (!accountId) {
    const account = await stripe.accounts.create({
      type: 'express',
      email: user.email,
      capabilities: {
        card_payments: { requested: true },
        transfers: { requested: true },
      },
      business_type: 'individual',
      metadata: { userId: user.id, email: user.email },
    });
    accountId = account.id;
    user.stripeConnectAccountId = accountId;
    user.stripeConnectChargesEnabled = !!account.charges_enabled;
    user.stripeConnectPayoutsEnabled = !!account.payouts_enabled;
    user.stripeConnectDetailsSubmitted = !!account.details_submitted;
    await repo.save(user);
  }

  const base = appBaseUrl();
  const link = await stripe.accountLinks.create({
    account: accountId,
    refresh_url:
      opts.refreshUrl ||
      `${base}/connect/refresh?userId=${encodeURIComponent(userId)}`,
    return_url:
      opts.returnUrl ||
      `${base}/connect/return?userId=${encodeURIComponent(userId)}`,
    type: 'account_onboarding',
  });

  return {
    mode: 'stripe',
    accountId,
    onboardingUrl: link.url,
    status: await getConnectStatus(userId),
  };
}

/** Express Dashboard login link for already-onboarded owners. */
export async function createConnectDashboardLink(
  userId: string,
): Promise<{ url: string; mode: 'stripe' | 'dev_bypass' }> {
  const user = await AppDataSource.getRepository(User).findOneBy({ id: userId });
  if (!user?.stripeConnectAccountId) {
    throw new Error('Connect account not found — start onboarding first');
  }

  const stripe = getStripe();
  if (!stripe) {
    return {
      mode: 'dev_bypass',
      url: 'https://dashboard.stripe.com/test/connect/accounts/overview',
    };
  }

  const login = await stripe.accounts.createLoginLink(user.stripeConnectAccountId);
  return { mode: 'stripe', url: login.url };
}

export async function disconnectConnect(userId: string): Promise<ConnectStatus> {
  const repo = AppDataSource.getRepository(User);
  const user = await repo.findOneBy({ id: userId });
  if (!user) throw new Error('User not found');

  const stripe = getStripe();
  if (stripe && user.stripeConnectAccountId && !user.stripeConnectAccountId.startsWith('acct_dev_')) {
    try {
      await stripe.accounts.del(user.stripeConnectAccountId);
    } catch {
      // Account may already be deleted in Dashboard.
    }
  }

  user.stripeConnectAccountId = null;
  user.stripeConnectChargesEnabled = false;
  user.stripeConnectPayoutsEnabled = false;
  user.stripeConnectDetailsSubmitted = false;
  await repo.save(user);
  return statusFromUser(user, !!stripe);
}

/** Create Checkout Session that pays owner via Connect and takes platform fee. */
export async function createDealCheckoutSession(input: {
  transactionId: string;
  successUrl?: string;
  cancelUrl?: string;
}): Promise<{
  mode: 'stripe' | 'dev_bypass';
  checkoutUrl: string | null;
  sessionId: string | null;
}> {
  const { DealTransaction } = await import('../entities/Transaction');
  const {
    calcCommissionAmount,
    getCommissionPercent,
  } = await import('../config/monetization');
  const { completeTransaction } = await import('./transaction.service');

  const repo = AppDataSource.getRepository(DealTransaction);
  const tx = await repo.findOneBy({ id: input.transactionId });
  if (!tx) throw new Error('Transaction not found');
  if (tx.status === 'completed') {
    throw new Error('Transaction already completed');
  }

  const owner = await AppDataSource.getRepository(User).findOneBy({
    id: tx.ownerId,
  });
  if (!owner?.stripeConnectAccountId) {
    throw new Error('Owner has not connected Stripe payouts yet');
  }

  const stripe = getStripe();
  if (!stripe || owner.stripeConnectAccountId.startsWith('acct_dev_')) {
    await completeTransaction(tx.id, { markListingUnavailable: true });
    return { mode: 'dev_bypass', checkoutUrl: null, sessionId: null };
  }

  if (!owner.stripeConnectChargesEnabled) {
    throw new Error('Owner Connect onboarding is incomplete');
  }

  const percent = Number(tx.commissionPercent) || getCommissionPercent();
  const commission = calcCommissionAmount(Number(tx.amount), percent);
  const amountCents = Math.round(Number(tx.amount) * 100);
  const feeCents = Math.round(commission * 100);
  const base = appBaseUrl();

  const session = await stripe.checkout.sessions.create({
    mode: 'payment',
    payment_method_types: ['card'],
    line_items: [
      {
        quantity: 1,
        price_data: {
          currency: tx.currency.toLowerCase(),
          unit_amount: amountCents,
          product_data: {
            name: `ZimStay deal: ${tx.listingTitle || tx.listingId}`,
            description: `${tx.dealType} agreement (platform fee ${percent}%)`,
          },
        },
      },
    ],
    payment_intent_data: {
      application_fee_amount: feeCents,
      transfer_data: { destination: owner.stripeConnectAccountId },
      metadata: {
        transactionId: tx.id,
        listingId: tx.listingId,
        ownerId: tx.ownerId,
        type: 'deal_commission',
      },
    },
    metadata: {
      transactionId: tx.id,
      listingId: tx.listingId,
      ownerId: tx.ownerId,
      type: 'deal_commission',
    },
    success_url:
      input.successUrl ||
      `${base}/deal-success?transactionId=${tx.id}&session_id={CHECKOUT_SESSION_ID}`,
    cancel_url:
      input.cancelUrl || `${base}/deal-cancel?transactionId=${tx.id}`,
  });

  tx.stripePaymentId = session.id;
  tx.paymentReference = session.id;
  tx.notes =
    (tx.notes ? tx.notes + '\n' : '') +
    'Stripe Connect Checkout session created for destination charge.';
  await repo.save(tx);

  return {
    mode: 'stripe',
    checkoutUrl: session.url,
    sessionId: session.id,
  };
}

export async function applyDealFromCheckoutSession(session: {
  id: string;
  payment_intent?: string | null;
  metadata?: Record<string, string> | null;
}): Promise<void> {
  if (session.metadata?.type !== 'deal_commission') return;
  const txId = session.metadata.transactionId;
  if (!txId) return;
  const { completeTransaction } = await import('./transaction.service');
  await completeTransaction(txId, {
    paymentReference: session.id,
    markListingUnavailable: true,
    skipStripeCharge: true,
    stripePaymentId:
      typeof session.payment_intent === 'string'
        ? session.payment_intent
        : session.id,
  });
}

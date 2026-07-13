import { Request, Response } from 'express';
import Stripe from 'stripe';
import { applyFeaturedFromSession } from './payments';
import {
  applySubscriptionFromCheckoutSession,
  syncFromStripeSubscription,
} from '../services/subscription.service';
import {
  applyDealFromCheckoutSession,
  syncConnectAccountFromStripe,
} from '../services/connect.service';

/**
 * Stripe webhook — must receive raw Buffer body for signature verification.
 * Mounted at POST /api/payments/stripe-webhook BEFORE express.json().
 */
export async function stripeWebhookHandler(req: Request, res: Response) {
  const secret = process.env.STRIPE_WEBHOOK_SECRET?.trim();
  const key = process.env.STRIPE_SECRET_KEY?.trim();
  if (!key || !secret) {
    return res.status(503).json({ error: 'Stripe webhook not configured' });
  }

  const stripe = new Stripe(key);
  const signature = req.headers['stripe-signature'];
  if (!signature || typeof signature !== 'string') {
    return res.status(400).send('Missing stripe-signature');
  }

  let event: Stripe.Event;
  try {
    event = stripe.webhooks.constructEvent(
      req.body as Buffer,
      signature,
      secret,
    );
  } catch (err) {
    return res.status(400).send(`Webhook Error: ${String(err)}`);
  }

  try {
    switch (event.type) {
      case 'checkout.session.completed': {
        const session = event.data.object as Stripe.Checkout.Session;
        if (session.metadata?.type === 'deal_commission') {
          await applyDealFromCheckoutSession({
            id: session.id,
            payment_intent:
              typeof session.payment_intent === 'string'
                ? session.payment_intent
                : null,
            metadata: session.metadata as Record<string, string>,
          });
        } else if (
          session.mode === 'subscription' ||
          session.metadata?.type === 'subscription'
        ) {
          await applySubscriptionFromCheckoutSession({
            id: session.id,
            mode: session.mode,
            customer:
              typeof session.customer === 'string' ? session.customer : null,
            subscription:
              typeof session.subscription === 'string'
                ? session.subscription
                : null,
            metadata: session.metadata as Record<string, string>,
          });
        } else if (session.metadata?.paymentId || session.metadata?.listingId) {
          await applyFeaturedFromSession({
            id: session.id,
            payment_intent:
              typeof session.payment_intent === 'string'
                ? session.payment_intent
                : null,
            metadata: session.metadata as Record<string, string>,
          });
        }
        break;
      }
      case 'customer.subscription.updated':
      case 'customer.subscription.deleted': {
        const stripeSub = event.data.object as Stripe.Subscription;
        await syncFromStripeSubscription(stripeSub);
        break;
      }
      case 'account.updated': {
        const account = event.data.object as Stripe.Account;
        await syncConnectAccountFromStripe(account.id);
        break;
      }
      default:
        break;
    }
    res.json({ received: true });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
}

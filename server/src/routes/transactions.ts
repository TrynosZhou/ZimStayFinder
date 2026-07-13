import { Router, Request, Response } from 'express';
import { verifyToken } from '../utils/auth';
import { getCommissionPercent } from '../config/monetization';
import {
  completeTransaction,
  initiateTransaction,
  listOwnerTransactions,
  transactionToJson,
} from '../services/transaction.service';

export const transactionsRouter = Router();

function bearerUser(req: Request) {
  const auth = req.headers.authorization;
  const token = auth?.replace(/^Bearer\s+/i, '');
  if (!token) return null;
  return verifyToken(token);
}

transactionsRouter.get('/commission-rate', (_req: Request, res: Response) => {
  const percent = getCommissionPercent();
  res.json({
    commissionPercent: percent,
    note: 'Platform fee applied when a rent/sale deal is completed',
  });
});

/** Owner transaction history. */
transactionsRouter.get('/me', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const ownerId =
      user?.sub ||
      (typeof req.query.ownerId === 'string' ? req.query.ownerId : null);
    if (!ownerId) {
      return res.status(401).json({ error: 'Auth token or ownerId required' });
    }
    const txs = await listOwnerTransactions(ownerId);
    res.json({ data: txs.map(transactionToJson) });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/**
 * Start a pending deal.
 * Body: { listingId, amount, tenantId?, dealType?, notes?, currency? }
 */
transactionsRouter.post('/', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const body = req.body ?? {};
    const tx = await initiateTransaction({
      listingId: String(body.listingId || ''),
      ownerId: user?.role === 'owner' ? user.sub : body.ownerId,
      tenantId: body.tenantId ?? null,
      amount: Number(body.amount),
      dealType: body.dealType,
      notes: body.notes,
      currency: body.currency,
    });
    res.status(201).json(transactionToJson(tx));
  } catch (err) {
    const msg = String(err).replace(/^Error:\s*/, '');
    let status = 500;
    if (msg.includes('amount')) status = 400;
    else if (msg.includes('Not your')) status = 403;
    else if (msg.includes('not found')) status = 404;
    res.status(status).json({ error: msg });
  }
});

/** Complete a pending deal — applies commission + optional Connect fee. */
transactionsRouter.post('/:id/complete', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const id = String(req.params.id);
    const tx = await completeTransaction(id, {
      paymentReference: req.body?.paymentReference,
      ownerId: user?.role === 'owner' ? user.sub : undefined,
      markListingUnavailable: req.body?.markListingUnavailable !== false,
    });
    res.json(transactionToJson(tx));
  } catch (err) {
    const msg = String(err).replace(/^Error:\s*/, '');
    let status = 500;
    if (msg.includes('not found')) status = 404;
    else if (msg.includes('Not your') || msg.includes('Cannot')) status = 403;
    res.status(status).json({ error: msg });
  }
});

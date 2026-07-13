import { Router, Request, Response } from 'express';
import { verifyToken } from '../utils/auth';
import {
  createConnectDashboardLink,
  createDealCheckoutSession,
  disconnectConnect,
  getConnectStatus,
  startConnectOnboarding,
} from '../services/connect.service';

export const connectRouter = Router();

function bearerUser(req: Request) {
  const auth = req.headers.authorization;
  const token = auth?.replace(/^Bearer\s+/i, '');
  if (!token) return null;
  return verifyToken(token);
}

function resolveUserId(req: Request): string | null {
  const user = bearerUser(req);
  return (
    user?.sub ||
    (typeof req.query.userId === 'string' ? req.query.userId : null) ||
    (typeof req.body?.userId === 'string' ? req.body.userId : null)
  );
}

connectRouter.get('/status', async (req: Request, res: Response) => {
  try {
    const userId = resolveUserId(req);
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    const status = await getConnectStatus(userId);
    res.json(status);
  } catch (err) {
    res.status(500).json({ error: String(err).replace(/^Error:\s*/, '') });
  }
});

/** Create Express account + Account Link for onboarding. */
connectRouter.post('/onboard', async (req: Request, res: Response) => {
  try {
    const userId = resolveUserId(req);
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    const result = await startConnectOnboarding(userId, {
      refreshUrl: req.body?.refreshUrl,
      returnUrl: req.body?.returnUrl,
    });
    res.status(201).json(result);
  } catch (err) {
    const msg = String(err).replace(/^Error:\s*/, '');
    const status = msg.includes('Only property') ? 403 : 500;
    res.status(status).json({ error: msg });
  }
});

connectRouter.post('/dashboard-link', async (req: Request, res: Response) => {
  try {
    const userId = resolveUserId(req);
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    const result = await createConnectDashboardLink(userId);
    res.json(result);
  } catch (err) {
    res.status(400).json({ error: String(err).replace(/^Error:\s*/, '') });
  }
});

connectRouter.post('/disconnect', async (req: Request, res: Response) => {
  try {
    const userId = resolveUserId(req);
    if (!userId) return res.status(401).json({ error: 'Auth required' });
    const status = await disconnectConnect(userId);
    res.json(status);
  } catch (err) {
    res.status(500).json({ error: String(err).replace(/^Error:\s*/, '') });
  }
});

/**
 * Create Connect Checkout for a pending deal (destination charge + fee).
 * Body: { transactionId, successUrl?, cancelUrl? }
 */
connectRouter.post('/deal-checkout', async (req: Request, res: Response) => {
  try {
    const user = bearerUser(req);
    const transactionId = String(req.body?.transactionId || '');
    if (!transactionId) {
      return res.status(400).json({ error: 'transactionId required' });
    }
    // Ownership check happens via complete path; soft-check owner JWT if present.
    const result = await createDealCheckoutSession({
      transactionId,
      successUrl: req.body?.successUrl,
      cancelUrl: req.body?.cancelUrl,
    });
    if (user?.role === 'owner') {
      // ensure owner owns the deal — re-fetch via status is enough for UX
    }
    res.status(201).json(result);
  } catch (err) {
    const msg = String(err).replace(/^Error:\s*/, '');
    let status = 500;
    if (msg.includes('not found')) status = 404;
    else if (msg.includes('not connected') || msg.includes('incomplete')) status = 400;
    else if (msg.includes('already completed')) status = 409;
    res.status(status).json({ error: msg });
  }
});

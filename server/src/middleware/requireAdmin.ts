import { Request, Response, NextFunction } from 'express';
import { verifyToken } from '../utils/auth';
import { AppDataSource } from '../data-source';
import { User } from '../entities/User';

export type AuthedRequest = Request & {
  auth?: { sub: string; email: string; role: string };
};

/** Requires a user JWT with role === 'admin'. API key alone is not enough. */
export async function requireAdmin(
  req: AuthedRequest,
  res: Response,
  next: NextFunction,
) {
  const auth = req.headers.authorization;
  const bearer = auth?.replace(/^Bearer\s+/i, '');
  if (!bearer) {
    return res.status(401).json({ error: 'Admin JWT required' });
  }
  const payload = verifyToken(bearer);
  if (!payload) {
    return res.status(401).json({ error: 'Invalid or expired token' });
  }
  if (payload.role !== 'admin') {
    return res.status(403).json({ error: 'Admin role required' });
  }

  const user = await AppDataSource.getRepository(User).findOneBy({
    id: payload.sub,
  });
  if (!user || user.role !== 'admin') {
    return res.status(403).json({ error: 'Admin account not found' });
  }

  req.auth = payload;
  next();
}

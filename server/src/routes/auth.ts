import { Router, Request, Response } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { AppDataSource } from '../data-source';
import { User } from '../entities/User';
import { userToJson } from '../mappers/user.mapper';
import {
  createToken,
  hashPassword,
  verifyPassword,
  verifyToken,
} from '../utils/auth';

export const authRouter = Router();
const repo = () => AppDataSource.getRepository(User);

authRouter.post('/register', async (req: Request, res: Response) => {
  try {
    const { name, email, password, phone, location, role } = req.body as {
      name?: string;
      email?: string;
      password?: string;
      phone?: string;
      location?: string;
      role?: string;
    };

    if (!name?.trim() || !email?.trim() || !password) {
      return res.status(400).json({ error: 'Name, email, and password are required' });
    }
    if (password.length < 6) {
      return res.status(400).json({ error: 'Password must be at least 6 characters' });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const normalizedRole = role?.toLowerCase() === 'owner' ? 'owner' : 'tenant';

    const existing = await repo().findOneBy({ email: normalizedEmail });
    if (existing) {
      return res.status(409).json({ error: 'An account with this email already exists' });
    }

    const user = repo().create({
      id: uuidv4(),
      name: name.trim(),
      email: normalizedEmail,
      role: normalizedRole,
      phone: phone?.trim() ?? '',
      location: location?.trim() ?? 'Harare, Zimbabwe',
      passwordHash: hashPassword(password),
      token: '',
    });
    await repo().save(user);

    const token = createToken(user);
    user.token = token;
    await repo().save(user);

    res.status(201).json({ user: userToJson(user), token });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

authRouter.post('/login', async (req: Request, res: Response) => {
  try {
    const { email, password, role } = req.body as {
      email?: string;
      password?: string;
      role?: string;
    };

    if (!email?.trim() || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const user = await repo().findOneBy({ email: normalizedEmail });
    if (!user || !verifyPassword(password, user.passwordHash)) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    if (role && user.role !== role.toLowerCase()) {
      const registeredRole =
        user.role.charAt(0).toUpperCase() + user.role.slice(1);
      return res.status(403).json({
        error: `This account is registered as ${registeredRole}. Please sign in as ${registeredRole}.`,
      });
    }

    const token = createToken(user);
    user.token = token;
    await repo().save(user);

    res.json({ user: userToJson(user), token });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

authRouter.get('/me', async (req: Request, res: Response) => {
  try {
    const auth = req.headers.authorization as string | undefined;
    const token = auth?.replace(/^Bearer\s+/i, '');
    if (!token) {
      return res.status(401).json({ error: 'Missing auth token' });
    }

    const claims = verifyToken(token);
    if (!claims) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }

    const user = await repo().findOneBy({ id: claims.sub });
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json({ user: userToJson(user), token });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

/** Update profile fields (name, phone, location) for the signed-in user. */
authRouter.patch('/me', async (req: Request, res: Response) => {
  try {
    const auth = req.headers.authorization as string | undefined;
    const token = auth?.replace(/^Bearer\s+/i, '');
    if (!token) {
      return res.status(401).json({ error: 'Missing auth token' });
    }

    const claims = verifyToken(token);
    if (!claims) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }

    const user = await repo().findOneBy({ id: claims.sub });
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    const { name, phone, location } = req.body as {
      name?: string;
      phone?: string;
      location?: string;
    };

    if (name !== undefined) {
      const trimmed = name.trim();
      if (!trimmed) {
        return res.status(400).json({ error: 'Full name cannot be empty' });
      }
      user.name = trimmed;
    }
    if (phone !== undefined) {
      user.phone = phone.trim();
    }
    if (location !== undefined) {
      user.location = location.trim() || user.location;
    }

    await repo().save(user);
    res.json({ user: userToJson(user), token });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

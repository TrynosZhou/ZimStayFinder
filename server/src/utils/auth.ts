import { createHash } from 'crypto';

const JWT_SECRET = process.env.JWT_SECRET || 'zimstay_secret';
const JWT_EXPIRY_HOURS = parseInt(process.env.JWT_EXPIRY_HOURS || '24', 10);

export function hashPassword(password: string): string {
  return createHash('sha256').update(password).digest('hex');
}

export function verifyPassword(password: string, hash: string): boolean {
  return hashPassword(password) === hash;
}

function base64Url(input: Buffer | string): string {
  const buffer = typeof input === 'string' ? Buffer.from(input) : input;
  return buffer.toString('base64url');
}

export function createToken(user: {
  id: string;
  email: string;
  role: string;
}): string {
  const header = base64Url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const expiry = Date.now() + JWT_EXPIRY_HOURS * 60 * 60 * 1000;
  const payload = base64Url(
    JSON.stringify({
      sub: user.id,
      email: user.email,
      role: user.role,
      exp: expiry,
    }),
  );
  const signature = base64Url(
    createHash('sha256')
      .update(`${header}.${payload}.${JWT_SECRET}`)
      .digest(),
  );
  return `${header}.${payload}.${signature}`;
}

export function verifyToken(token: string): {
  sub: string;
  email: string;
  role: string;
} | null {
  const parts = token.split('.');
  if (parts.length !== 3) return null;

  try {
    const payloadJson = Buffer.from(parts[1], 'base64url').toString('utf8');
    const payload = JSON.parse(payloadJson) as {
      sub?: string;
      email?: string;
      role?: string;
      exp?: number;
    };
    if (!payload.sub || !payload.email || !payload.role || !payload.exp) {
      return null;
    }
    if (Date.now() >= payload.exp) return null;

    const expectedSignature = base64Url(
      createHash('sha256')
        .update(`${parts[0]}.${parts[1]}.${JWT_SECRET}`)
        .digest(),
    );
    if (expectedSignature !== parts[2]) return null;

    return {
      sub: payload.sub,
      email: payload.email,
      role: payload.role,
    };
  } catch {
    return null;
  }
}

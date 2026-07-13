"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.hashPassword = hashPassword;
exports.verifyPassword = verifyPassword;
exports.createToken = createToken;
exports.verifyToken = verifyToken;
const crypto_1 = require("crypto");
const JWT_SECRET = process.env.JWT_SECRET || 'zimstay_secret';
const JWT_EXPIRY_HOURS = parseInt(process.env.JWT_EXPIRY_HOURS || '24', 10);
function hashPassword(password) {
    return (0, crypto_1.createHash)('sha256').update(password).digest('hex');
}
function verifyPassword(password, hash) {
    return hashPassword(password) === hash;
}
function base64Url(input) {
    const buffer = typeof input === 'string' ? Buffer.from(input) : input;
    return buffer.toString('base64url');
}
function createToken(user) {
    const header = base64Url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
    const expiry = Date.now() + JWT_EXPIRY_HOURS * 60 * 60 * 1000;
    const payload = base64Url(JSON.stringify({
        sub: user.id,
        email: user.email,
        role: user.role,
        exp: expiry,
    }));
    const signature = base64Url((0, crypto_1.createHash)('sha256')
        .update(`${header}.${payload}.${JWT_SECRET}`)
        .digest());
    return `${header}.${payload}.${signature}`;
}
function verifyToken(token) {
    const parts = token.split('.');
    if (parts.length !== 3)
        return null;
    try {
        const payloadJson = Buffer.from(parts[1], 'base64url').toString('utf8');
        const payload = JSON.parse(payloadJson);
        if (!payload.sub || !payload.email || !payload.role || !payload.exp) {
            return null;
        }
        if (Date.now() >= payload.exp)
            return null;
        const expectedSignature = base64Url((0, crypto_1.createHash)('sha256')
            .update(`${parts[0]}.${parts[1]}.${JWT_SECRET}`)
            .digest());
        if (expectedSignature !== parts[2])
            return null;
        return {
            sub: payload.sub,
            email: payload.email,
            role: payload.role,
        };
    }
    catch {
        return null;
    }
}

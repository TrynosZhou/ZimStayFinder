"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.authRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const data_source_1 = require("../data-source");
const User_1 = require("../entities/User");
const user_mapper_1 = require("../mappers/user.mapper");
const auth_1 = require("../utils/auth");
exports.authRouter = (0, express_1.Router)();
const repo = () => data_source_1.AppDataSource.getRepository(User_1.User);
exports.authRouter.post('/register', async (req, res) => {
    try {
        const { name, email, password, phone, location, role } = req.body;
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
            id: (0, uuid_1.v4)(),
            name: name.trim(),
            email: normalizedEmail,
            role: normalizedRole,
            phone: phone?.trim() ?? '',
            location: location?.trim() ?? 'Harare, Zimbabwe',
            passwordHash: (0, auth_1.hashPassword)(password),
            token: '',
        });
        await repo().save(user);
        const token = (0, auth_1.createToken)(user);
        user.token = token;
        await repo().save(user);
        res.status(201).json({ user: (0, user_mapper_1.userToJson)(user), token });
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.authRouter.post('/login', async (req, res) => {
    try {
        const { email, password, role } = req.body;
        if (!email?.trim() || !password) {
            return res.status(400).json({ error: 'Email and password are required' });
        }
        const normalizedEmail = email.trim().toLowerCase();
        const user = await repo().findOneBy({ email: normalizedEmail });
        if (!user || !(0, auth_1.verifyPassword)(password, user.passwordHash)) {
            return res.status(401).json({ error: 'Invalid email or password' });
        }
        if (role && user.role !== role.toLowerCase()) {
            const registeredRole = user.role.charAt(0).toUpperCase() + user.role.slice(1);
            return res.status(403).json({
                error: `This account is registered as ${registeredRole}. Please sign in as ${registeredRole}.`,
            });
        }
        const token = (0, auth_1.createToken)(user);
        user.token = token;
        await repo().save(user);
        res.json({ user: (0, user_mapper_1.userToJson)(user), token });
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.authRouter.get('/me', async (req, res) => {
    try {
        const auth = req.headers.authorization;
        const token = auth?.replace(/^Bearer\s+/i, '');
        if (!token) {
            return res.status(401).json({ error: 'Missing auth token' });
        }
        const claims = (0, auth_1.verifyToken)(token);
        if (!claims) {
            return res.status(401).json({ error: 'Invalid or expired token' });
        }
        const user = await repo().findOneBy({ id: claims.sub });
        if (!user) {
            return res.status(404).json({ error: 'User not found' });
        }
        res.json({ user: (0, user_mapper_1.userToJson)(user), token });
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});

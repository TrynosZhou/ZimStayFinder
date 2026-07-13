"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
require("reflect-metadata");
const express_1 = __importDefault(require("express"));
const cors_1 = __importDefault(require("cors"));
const dotenv_1 = __importDefault(require("dotenv"));
const data_source_1 = require("./data-source");
const listings_1 = require("./routes/listings");
const sync_1 = require("./routes/sync");
const auth_1 = require("./routes/auth");
const auth_2 = require("./utils/auth");
dotenv_1.default.config();
const app = (0, express_1.default)();
const PORT = parseInt(process.env.PORT || '3000', 10);
const API_KEY = process.env.API_KEY || 'zimstay_dev_api_key';
app.use((0, cors_1.default)({
    origin: process.env.CORS_ORIGIN || '*',
}));
app.use(express_1.default.json());
/** API key or valid user JWT required for /api routes */
app.use('/api', (req, res, next) => {
    const apiKey = req.headers['apikey'];
    const auth = req.headers['authorization'];
    const bearer = auth?.replace(/^Bearer\s+/i, '');
    if (apiKey === API_KEY || bearer === API_KEY)
        return next();
    if (bearer && (0, auth_2.verifyToken)(bearer))
        return next();
    res.status(401).json({ error: 'Unauthorized — invalid API key or token' });
});
app.use('/api/auth', auth_1.authRouter);
app.use('/api/listings', listings_1.listingsRouter);
app.use('/api/sync', sync_1.syncRouter);
app.get('/', (_req, res) => {
    res.json({
        name: 'ZimStay Finder API',
        version: '1.0.0',
        orm: 'TypeORM',
        database: 'PostgreSQL',
        endpoints: [
            '/api/auth/register',
            '/api/auth/login',
            '/api/auth/me',
            '/api/listings',
            '/api/sync/pull',
            '/api/sync/health',
        ],
    });
});
async function bootstrap() {
    await data_source_1.AppDataSource.initialize();
    console.log('TypeORM connected to PostgreSQL');
    app.listen(PORT, () => {
        console.log(`ZimStay API running on http://localhost:${PORT}`);
        console.log(`Listings: http://localhost:${PORT}/api/listings`);
    });
}
bootstrap().catch((err) => {
    console.error('Failed to start server:', err);
    process.exit(1);
});

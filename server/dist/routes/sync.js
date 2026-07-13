"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.syncRouter = void 0;
const express_1 = require("express");
const data_source_1 = require("../data-source");
const Review_1 = require("../entities/Review");
const listing_mapper_1 = require("../mappers/listing.mapper");
const Listing_1 = require("../entities/Listing");
exports.syncRouter = (0, express_1.Router)();
exports.syncRouter.get('/health', (_req, res) => {
    res.json({ status: 'ok', database: data_source_1.AppDataSource.isInitialized });
});
exports.syncRouter.get('/pull', async (_req, res) => {
    try {
        const listings = await data_source_1.AppDataSource.getRepository(Listing_1.Listing).find({
            order: { timestamp: 'DESC' },
        });
        const reviews = await data_source_1.AppDataSource.getRepository(Review_1.Review).find();
        const inquiries = await data_source_1.AppDataSource.getRepository(Review_1.Inquiry).find();
        const messages = await data_source_1.AppDataSource.getRepository(Review_1.ChatMessage).find();
        res.json({
            listings: listings.map(listing_mapper_1.listingToJson),
            reviews: reviews.map((r) => ({
                ...r,
                timestamp: r.timestamp.toISOString(),
            })),
            inquiries: inquiries.map((i) => ({
                ...i,
                timestamp: i.timestamp.toISOString(),
            })),
            chatMessages: messages.map((m) => ({
                ...m,
                timestamp: m.timestamp.toISOString(),
            })),
        });
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});

"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.listingsRouter = void 0;
const express_1 = require("express");
const uuid_1 = require("uuid");
const data_source_1 = require("../data-source");
const Listing_1 = require("../entities/Listing");
const listing_mapper_1 = require("../mappers/listing.mapper");
exports.listingsRouter = (0, express_1.Router)();
const repo = () => data_source_1.AppDataSource.getRepository(Listing_1.Listing);
function paramId(req) {
    const id = req.params.id;
    return Array.isArray(id) ? id[0] : id;
}
exports.listingsRouter.get('/', async (_req, res) => {
    try {
        const listings = await repo().find({ order: { timestamp: 'DESC' } });
        res.json({ data: listings.map(listing_mapper_1.listingToJson) });
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.listingsRouter.get('/:id', async (req, res) => {
    try {
        const listing = await repo().findOneBy({ id: paramId(req) });
        if (!listing)
            return res.status(404).json({ error: 'Not found' });
        res.json((0, listing_mapper_1.listingToJson)(listing));
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.listingsRouter.post('/', async (req, res) => {
    try {
        const data = (0, listing_mapper_1.listingFromBody)(req.body);
        const listing = repo().create({
            ...data,
            id: data.id || (0, uuid_1.v4)(),
            timestamp: data.timestamp ?? new Date(),
        });
        await repo().save(listing);
        res.status(201).json((0, listing_mapper_1.listingToJson)(listing));
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.listingsRouter.put('/:id', async (req, res) => {
    try {
        const id = paramId(req);
        const existing = await repo().findOneBy({ id });
        if (!existing)
            return res.status(404).json({ error: 'Not found' });
        const data = (0, listing_mapper_1.listingFromBody)(req.body);
        await repo().save({ ...existing, ...data, id });
        const updated = await repo().findOneBy({ id });
        res.json((0, listing_mapper_1.listingToJson)(updated));
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});
exports.listingsRouter.delete('/:id', async (req, res) => {
    try {
        const result = await repo().delete({ id: paramId(req) });
        if (!result.affected)
            return res.status(404).json({ error: 'Not found' });
        res.status(204).send();
    }
    catch (err) {
        res.status(500).json({ error: String(err) });
    }
});

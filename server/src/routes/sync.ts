import { Router, Request, Response } from 'express';
import { AppDataSource } from '../data-source';
import { Review, Inquiry, ChatMessage } from '../entities/Review';
import { listingToJson } from '../mappers/listing.mapper';
import { Listing } from '../entities/Listing';

export const syncRouter = Router();

syncRouter.get('/health', (_req: Request, res: Response) => {
  res.json({ status: 'ok', database: AppDataSource.isInitialized });
});

syncRouter.get('/pull', async (_req: Request, res: Response) => {
  try {
    const listings = await AppDataSource.getRepository(Listing).find({
      order: { timestamp: 'DESC' },
    });
    const reviews = await AppDataSource.getRepository(Review).find();
    const inquiries = await AppDataSource.getRepository(Inquiry).find();
    const messages = await AppDataSource.getRepository(ChatMessage).find();

    res.json({
      listings: listings.map(listingToJson),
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
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

syncRouter.post('/inquiries', async (req: Request, res: Response) => {
  try {
    const body = req.body ?? {};
    const repo = AppDataSource.getRepository(Inquiry);
    const inquiry = repo.create({
      id: body.id,
      tenantId: body.tenantId,
      listingId: body.listingId,
      listingTitle: body.listingTitle ?? '',
      agentName: body.agentName ?? '',
      agentEmail: body.agentEmail ?? '',
      message: body.message ?? '',
      timestamp: body.timestamp ? new Date(body.timestamp) : new Date(),
    });
    await repo.save(inquiry);
    res.status(201).json({
      ...inquiry,
      timestamp: inquiry.timestamp.toISOString(),
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

syncRouter.post('/chat-messages', async (req: Request, res: Response) => {
  try {
    const body = req.body ?? {};
    const repo = AppDataSource.getRepository(ChatMessage);
    const message = repo.create({
      id: body.id,
      listingId: body.listingId,
      senderId: body.senderId,
      senderName: body.senderName ?? '',
      message: body.message ?? '',
      isFromOwner: Boolean(body.isFromOwner),
      timestamp: body.timestamp ? new Date(body.timestamp) : new Date(),
    });
    await repo.save(message);
    res.status(201).json({
      ...message,
      timestamp: message.timestamp.toISOString(),
    });
  } catch (err) {
    res.status(500).json({ error: String(err) });
  }
});

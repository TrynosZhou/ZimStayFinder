/**
 * Seed an admin user for the Phase 1 admin dashboard.
 * Usage: npx ts-node src/seed-admin.ts
 */
import 'reflect-metadata';
import dotenv from 'dotenv';
import { v4 as uuidv4 } from 'uuid';
import { AppDataSource } from './data-source';
import { User } from './entities/User';
import { hashPassword } from './utils/auth';

dotenv.config();

async function main() {
  await AppDataSource.initialize();
  const repo = AppDataSource.getRepository(User);
  const email = (process.env.ADMIN_EMAIL || 'admin@zimstay.local').toLowerCase();
  const password = process.env.ADMIN_PASSWORD || 'admin123';
  const existing = await repo.findOneBy({ email });
  if (existing) {
    existing.role = 'admin';
    existing.passwordHash = hashPassword(password);
    await repo.save(existing);
    console.log(`Updated existing user to admin: ${email}`);
  } else {
    await repo.save(
      repo.create({
        id: uuidv4(),
        name: 'ZimStay Admin',
        email,
        role: 'admin',
        phone: '',
        location: 'Harare, Zimbabwe',
        passwordHash: hashPassword(password),
        token: '',
      }),
    );
    console.log(`Created admin: ${email}`);
  }
  console.log(`Password: ${password}`);
  await AppDataSource.destroy();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});

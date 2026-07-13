import 'reflect-metadata';
import { Client } from 'pg';
import dotenv from 'dotenv';
import { AppDataSource } from './data-source';

dotenv.config();

const DB_HOST = process.env.DB_HOST || 'localhost';
const DB_PORT = parseInt(process.env.DB_PORT || '5432', 10);
const DB_USER = process.env.DB_USER || 'postgres';
const DB_PASSWORD = process.env.DB_PASSWORD || 'admin';
const DB_NAME = process.env.DB_NAME || 'zim_db';

async function ensureDatabaseExists(): Promise<void> {
  const client = new Client({
    host: DB_HOST,
    port: DB_PORT,
    user: DB_USER,
    password: DB_PASSWORD,
    database: 'postgres',
  });

  await client.connect();
  const result = await client.query(
    'SELECT 1 FROM pg_database WHERE datname = $1',
    [DB_NAME],
  );

  if (result.rowCount === 0) {
    await client.query(`CREATE DATABASE ${DB_NAME}`);
    console.log(`Created database: ${DB_NAME}`);
  } else {
    console.log(`Database already exists: ${DB_NAME}`);
  }

  await client.end();
}

async function createTables(): Promise<void> {
  await AppDataSource.initialize();
  console.log('TypeORM connected — all tables synchronized:');
  console.log('  users, listings, reviews, saved_filters, inquiries,');
  console.log('  chat_messages, notifications, favorites');
  await AppDataSource.destroy();
}

async function main() {
  console.log(`Connecting as ${DB_USER}@${DB_HOST}:${DB_PORT} → ${DB_NAME}`);
  await ensureDatabaseExists();
  await createTables();
  console.log('Done.');
  process.exit(0);
}

main().catch((err) => {
  console.error('Database init failed:', err.message);
  process.exit(1);
});

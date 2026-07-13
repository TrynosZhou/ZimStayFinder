"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
require("reflect-metadata");
const pg_1 = require("pg");
const dotenv_1 = __importDefault(require("dotenv"));
const data_source_1 = require("./data-source");
dotenv_1.default.config();
const DB_HOST = process.env.DB_HOST || 'localhost';
const DB_PORT = parseInt(process.env.DB_PORT || '5432', 10);
const DB_USER = process.env.DB_USER || 'postgres';
const DB_PASSWORD = process.env.DB_PASSWORD || 'admin';
const DB_NAME = process.env.DB_NAME || 'zim_db';
async function ensureDatabaseExists() {
    const client = new pg_1.Client({
        host: DB_HOST,
        port: DB_PORT,
        user: DB_USER,
        password: DB_PASSWORD,
        database: 'postgres',
    });
    await client.connect();
    const result = await client.query('SELECT 1 FROM pg_database WHERE datname = $1', [DB_NAME]);
    if (result.rowCount === 0) {
        await client.query(`CREATE DATABASE ${DB_NAME}`);
        console.log(`Created database: ${DB_NAME}`);
    }
    else {
        console.log(`Database already exists: ${DB_NAME}`);
    }
    await client.end();
}
async function createTables() {
    await data_source_1.AppDataSource.initialize();
    console.log('TypeORM connected — all tables synchronized:');
    console.log('  users, listings, reviews, saved_filters, inquiries,');
    console.log('  chat_messages, notifications, favorites');
    await data_source_1.AppDataSource.destroy();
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

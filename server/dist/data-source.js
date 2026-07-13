"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.AppDataSource = void 0;
require("reflect-metadata");
const typeorm_1 = require("typeorm");
const User_1 = require("./entities/User");
const Listing_1 = require("./entities/Listing");
const Review_1 = require("./entities/Review");
exports.AppDataSource = new typeorm_1.DataSource({
    type: 'postgres',
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '5432', 10),
    username: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || 'admin',
    database: process.env.DB_NAME || 'zim_db',
    synchronize: true,
    logging: process.env.NODE_ENV === 'development',
    entities: [
        User_1.User,
        Listing_1.Listing,
        Review_1.Review,
        Review_1.SavedFilter,
        Review_1.Inquiry,
        Review_1.ChatMessage,
        Review_1.PropertyNotification,
        Review_1.Favorite,
    ],
});

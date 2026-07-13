"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.userToJson = userToJson;
function userToJson(user) {
    return {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        phone: user.phone ?? '',
        location: user.location ?? 'Harare, Zimbabwe',
    };
}

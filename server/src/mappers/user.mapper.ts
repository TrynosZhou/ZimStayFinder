import { User } from '../entities/User';

export function userToJson(user: User) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    phone: user.phone ?? '',
    location: user.location ?? 'Harare, Zimbabwe',
  };
}

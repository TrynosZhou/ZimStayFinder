const API_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:3000/api';
const API_KEY = process.env.NEXT_PUBLIC_API_KEY || 'zimstay_dev_api_key';

export type AdminSession = { token: string; email: string; name: string };

const TOKEN_KEY = 'zimstay_admin_token';
const USER_KEY = 'zimstay_admin_user';

export function getToken(): string | null {
  if (typeof window === 'undefined') return null;
  return localStorage.getItem(TOKEN_KEY);
}

export function saveSession(token: string, user: { email: string; name: string }) {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
}

export function getSavedUser(): { email: string; name: string } | null {
  if (typeof window === 'undefined') return null;
  const raw = localStorage.getItem(USER_KEY);
  if (!raw) return null;
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

async function api<T>(
  path: string,
  opts: RequestInit & { token?: string | null } = {},
): Promise<T> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    apikey: API_KEY,
    ...(opts.headers as Record<string, string>),
  };
  const token = opts.token ?? getToken();
  if (token) headers.Authorization = `Bearer ${token}`;

  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, { ...opts, headers });
  } catch {
    throw new Error(
      `Cannot reach API at ${API_URL}. Is the server running, and is NEXT_PUBLIC_API_URL set to your PC's LAN IP (not localhost)?`,
    );
  }
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.error || `HTTP ${res.status}`);
  }
  if (res.status === 204) return undefined as T;
  return res.json() as Promise<T>;
}

export async function adminLogin(email: string, password: string) {
  const data = await api<{
    token: string;
    user: { email: string; name: string; role: string };
  }>('/auth/login', {
    method: 'POST',
    body: JSON.stringify({ email, password, role: 'admin' }),
    token: null,
  });
  if (data.user.role !== 'admin') {
    throw new Error('Account is not an admin');
  }
  saveSession(data.token, { email: data.user.email, name: data.user.name });
  return data;
}

export const fetchOverview = () => api<Record<string, number>>('/admin/overview');
export const fetchFeatured = (status = 'all') =>
  api<{ listings: any[]; payments: any[] }>(`/admin/featured?status=${status}`);
export const patchFeatured = (listingId: string, body: Record<string, unknown>) =>
  api(`/admin/featured/${listingId}`, { method: 'PATCH', body: JSON.stringify(body) });

export const fetchSubscriptions = () =>
  api<{ data: any[]; stats: any }>('/admin/subscriptions');
export const patchSubscription = (userId: string, body: Record<string, unknown>) =>
  api(`/admin/subscriptions/${userId}`, {
    method: 'PATCH',
    body: JSON.stringify(body),
  });

export const fetchTransactions = (query = '') =>
  api<{ data: any[]; report: any }>(
    `/admin/transactions${query ? `?${query}` : ''}`,
  );
export const patchTransaction = (id: string, body: Record<string, unknown>) =>
  api(`/admin/transactions/${id}`, {
    method: 'PATCH',
    body: JSON.stringify(body),
  });

export async function exportTransactionsCsv(query = '') {
  const token = getToken();
  const headers: Record<string, string> = { apikey: API_KEY };
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(
    `${API_URL}/admin/transactions/export.csv${query ? `?${query}` : ''}`,
    { headers },
  );
  if (!res.ok) throw new Error(`Export failed (${res.status})`);
  const blob = await res.blob();
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = 'zimstay-transactions.csv';
  a.click();
  URL.revokeObjectURL(url);
}
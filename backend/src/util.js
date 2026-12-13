import crypto from 'node:crypto';

export const clamp = (n, min, max) => Math.min(max, Math.max(min, n));
export const round = (n, dp = 2) => {
  const f = 10 ** dp;
  return Math.round((Number(n) + Number.EPSILON) * f) / f;
};
export const toNum = (v, fallback = 0) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
};
export const str = (v, max = 500) => String(v ?? '').trim().slice(0, max);

export function sha256(value) {
  return crypto.createHash('sha256').update(String(value)).digest('hex');
}

export function imageHash(image) {
  if (!image || typeof image !== 'string') return null;
  const compact = image.replace(/\s/g, '');
  return sha256(compact);
}

export function parseDataUrl(image) {
  if (!image || typeof image !== 'string') return null;
  const match = image.match(/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$/);
  if (!match) return null;
  return { mimeType: match[1], data: match[2] };
}

const buckets = new Map();
export function rateLimit(key, limit, windowMs) {
  const now = Date.now();
  const entry = buckets.get(key);
  if (!entry || entry.resetAt < now) {
    buckets.set(key, { count: 1, resetAt: now + windowMs });
    return { ok: true, remaining: limit - 1 };
  }
  if (entry.count >= limit) {
    return { ok: false, remaining: 0, retryAfterMs: entry.resetAt - now };
  }
  entry.count += 1;
  return { ok: true, remaining: limit - entry.count };
}

export function dayKey(date = new Date()) {
  return date.toISOString().slice(0, 10);
}

export function lastNDays(n) {
  const out = [];
  for (let i = n - 1; i >= 0; i -= 1) {
    const d = new Date(Date.now() - i * 86400000);
    out.push(d.toISOString().slice(0, 10));
  }
  return out;
}

export function pick(obj, keys) {
  const out = {};
  for (const k of keys) if (obj[k] !== undefined) out[k] = obj[k];
  return out;
}

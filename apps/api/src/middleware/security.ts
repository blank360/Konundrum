import type { Context, Next } from 'hono';
import type { Env } from '../types';

export async function sha256Hex(value: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export async function getDeviceHash(c: Context<{ Bindings: Env }>): Promise<string> {
  const deviceId = c.req.header('X-Device-Id') || 'unknown-device';
  const ip = c.req.header('CF-Connecting-IP') || c.req.header('X-Forwarded-For') || '127.0.0.1';
  return sha256Hex(`${deviceId}:${ip}`);
}

async function verifyFirebaseUserJwt(token: string, projectId: string): Promise<boolean> {
  const parts = token.split('.');
  if (parts.length !== 3) return false;
  try {
    const header = decodeJwtPart<{ kid?: string }>(parts[0]);
    const payload = decodeJwtPart<{ aud: string; iss: string; exp: number }>(parts[1]);
    const now = Math.floor(Date.now() / 1000);
    if (payload.exp <= now) return false;
    if (payload.aud !== projectId) return false;
    if (payload.iss !== `https://securetoken.google.com/${projectId}`) return false;

    const keys = await fetchFirebaseJwks();
    const jwk = keys.find((k) => k.kid === header.kid);
    if (!jwk) return false;

    const cryptoKey = await crypto.subtle.importKey(
      'jwk',
      jwk,
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false,
      ['verify'],
    );

    return crypto.subtle.verify(
      'RSASSA-PKCS1-v1_5',
      cryptoKey,
      decodeBase64UrlToUint8Array(parts[2]),
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
    );
  } catch {
    return false;
  }
}

export async function verifyTurnstile(
  c: Context<{ Bindings: Env }>,
  tokenFromBody?: string,
): Promise<{ ok: true } | { ok: false; message: string }> {
  const env = c.env;
  if (env.ENVIRONMENT !== 'production' && env.TURNSTILE_BYPASS_IN_DEV === 'true') {
    return { ok: true };
  }

  // Native Flutter Android app authenticates via Firebase Anonymous Auth (+ Play Integrity App Check)
  const authHeader = c.req.header('Authorization') || '';
  const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : '';
  if (bearer && (await verifyFirebaseUserJwt(bearer, env.FIREBASE_PROJECT_ID))) {
    return { ok: true };
  }

  const secret = env.TURNSTILE_SECRET_KEY;
  if (!secret) {
    return { ok: false, message: 'Turnstile verification is not configured on the server.' };
  }

  const token =
    tokenFromBody ||
    c.req.header('X-Turnstile-Token') ||
    c.req.header('cf-turnstile-response') ||
    '';

  if (!token) {
    return { ok: false, message: 'Missing Cloudflare Turnstile verification token.' };
  }

  const formData = new URLSearchParams();
  formData.set('secret', secret);
  formData.set('response', token);
  const ip = c.req.header('CF-Connecting-IP');
  if (ip) formData.set('remoteip', ip);

  const verifyRes = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
    method: 'POST',
    body: formData,
  });

  if (!verifyRes.ok) {
    return { ok: false, message: 'Turnstile verification request failed.' };
  }

  const result = (await verifyRes.json()) as { success: boolean; 'error-codes'?: string[] };
  if (!result.success) {
    return {
      ok: false,
      message: `Turnstile rejected request (${(result['error-codes'] ?? []).join(', ') || 'invalid_token'}).`,
    };
  }
  return { ok: true };
}

/**
 * KV-backed per-device + per-IP cooldown and sliding-window rate limiter.
 */
export async function enforceRateLimit(
  c: Context<{ Bindings: Env }>,
  bucket: string,
  cooldownSeconds: number,
  maxPerHour: number,
): Promise<{ ok: true } | { ok: false; retryAfter: number; message: string }> {
  const deviceHash = await getDeviceHash(c);
  const cooldownKey = `rl:cd:${bucket}:${deviceHash}`;
  const hourlyKey = `rl:hr:${bucket}:${deviceHash}:${Math.floor(Date.now() / 3_600_000)}`;

  const existingCooldown = await c.env.META_KV.get(cooldownKey);
  if (existingCooldown) {
    const remaining = Math.max(1, Math.ceil((Number(existingCooldown) - Date.now()) / 1000));
    return {
      ok: false,
      retryAfter: remaining,
      message: `Cooldown active. Please wait ${remaining}s before posting again.`,
    };
  }

  const hourlyRaw = await c.env.META_KV.get(hourlyKey);
  const currentCount = hourlyRaw ? Number.parseInt(hourlyRaw, 10) : 0;
  if (currentCount >= maxPerHour) {
    return {
      ok: false,
      retryAfter: 300,
      message: `Hourly posting limit (${maxPerHour}) reached for this device.`,
    };
  }

  const expiresAt = Date.now() + cooldownSeconds * 1000;
  await Promise.all([
    c.env.META_KV.put(cooldownKey, String(expiresAt), {
      expirationTtl: Math.max(60, cooldownSeconds),
    }),
    c.env.META_KV.put(hourlyKey, String(currentCount + 1), {
      expirationTtl: 3600,
    }),
  ]);

  return { ok: true };
}

/**
 * Idempotency-Key deduplication stored in KV for 15 minutes.
 */
export async function checkIdempotency(
  env: Env,
  scope: string,
  key: string | undefined,
): Promise<string | null> {
  if (!key) return null;
  return env.META_KV.get(`idem:${scope}:${key}`);
}

export async function saveIdempotency(
  env: Env,
  scope: string,
  key: string | undefined,
  responseJson: string,
): Promise<void> {
  if (!key) return;
  await env.META_KV.put(`idem:${scope}:${key}`, responseJson, { expirationTtl: 900 });
}

// ============================================================================
// Firebase Admin ID Token Verification (RS256 via Google Public JWKS)
// ============================================================================

interface JwkKey {
  kid: string;
  kty: string;
  alg: string;
  n: string;
  e: string;
}

function decodeBase64UrlToUint8Array(input: string): Uint8Array {
  const padded = input.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((input.length + 3) % 4);
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

function decodeJwtPart<T>(part: string): T {
  const bytes = decodeBase64UrlToUint8Array(part);
  return JSON.parse(new TextDecoder().decode(bytes)) as T;
}

async function fetchFirebaseJwks(): Promise<JwkKey[]> {
  const res = await fetch(
    'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com',
  );
  if (!res.ok) throw new Error('Failed to fetch Firebase JWKS');
  const data = (await res.json()) as { keys: JwkKey[] };
  return data.keys;
}

export async function requireAdminAuth(c: Context<{ Bindings: Env }>, next: Next) {
  const authHeader = c.req.header('Authorization') || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : '';

  // Local development bypass ONLY when explicitly enabled in non-production
  if (
    c.env.ENVIRONMENT !== 'production' &&
    c.env.DEV_ADMIN_BYPASS === 'true' &&
    token === 'dev-admin-token'
  ) {
    await next();
    return;
  }

  if (!token) {
    return c.json({ error: 'Missing Authorization Bearer token' }, 401);
  }

  const parts = token.split('.');
  if (parts.length !== 3) {
    return c.json({ error: 'Malformed JWT' }, 401);
  }

  try {
    const header = decodeJwtPart<{ kid?: string; alg?: string }>(parts[0]);
    const payload = decodeJwtPart<{
      aud: string;
      iss: string;
      sub: string;
      exp: number;
      email?: string;
      admin?: boolean;
      firebase?: { sign_in_provider?: string };
    }>(parts[1]);

    const now = Math.floor(Date.now() / 1000);
    if (payload.exp <= now) {
      return c.json({ error: 'Token expired' }, 401);
    }
    if (payload.aud !== c.env.FIREBASE_PROJECT_ID) {
      return c.json({ error: 'Invalid token audience' }, 403);
    }
    if (payload.iss !== `https://securetoken.google.com/${c.env.FIREBASE_PROJECT_ID}`) {
      return c.json({ error: 'Invalid token issuer' }, 403);
    }
    if (payload.firebase?.sign_in_provider === 'anonymous') {
      return c.json({ error: 'Anonymous users cannot access admin endpoints' }, 403);
    }

    const keys = await fetchFirebaseJwks();
    const jwk = keys.find((k) => k.kid === header.kid);
    if (!jwk) {
      return c.json({ error: 'Unknown JWT signing key' }, 401);
    }

    const cryptoKey = await crypto.subtle.importKey(
      'jwk',
      jwk,
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false,
      ['verify'],
    );

    const verified = await crypto.subtle.verify(
      'RSASSA-PKCS1-v1_5',
      cryptoKey,
      decodeBase64UrlToUint8Array(parts[2]),
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
    );
    if (!verified) {
      return c.json({ error: 'Invalid JWT signature' }, 401);
    }

    const allowedEmails = c.env.ADMIN_EMAILS.split(',')
      .map((e) => e.trim().toLowerCase())
      .filter(Boolean);
    const isAdmin =
      payload.admin === true ||
      (payload.email && allowedEmails.includes(payload.email.toLowerCase()));

    if (!isAdmin) {
      return c.json({ error: 'Admin privileges required' }, 403);
    }

    await next();
  } catch (err) {
    return c.json(
      { error: 'Unauthorized', detail: err instanceof Error ? err.message : 'Verification failed' },
      401,
    );
  }
}

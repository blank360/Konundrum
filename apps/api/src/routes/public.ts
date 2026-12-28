import { Hono, type Context } from 'hono';
import { SEED_META_VERSION } from '../seed';
import {
  checkIdempotency,
  enforceRateLimit,
  getDeviceHash,
  saveIdempotency,
  verifyTurnstile,
} from '../middleware/security';
import {
  CreateTeaPostSchema,
  CreateUserItemSchema,
  ReactTeaSchema,
  ReportSchema,
  checkContentSafety,
  isUserWritableItemModule,
} from '../schemas';
import { createDataStore } from '../services/firestore';
import {
  getCurrentMetaVersion,
  readOrBuildSnapshot,
  rebuildAndPublishSnapshot,
} from '../services/snapshot';
import type { Env, ModuleItem, TeaPost } from '../types';

export const publicRoutes = new Hono<{ Bindings: Env }>();

/**
 * GET /v1/sync?since={localVersion}
 * Zero Firestore reads when upToDate === true or served from Edge Cache / R2.
 */
publicRoutes.get('/sync', async (c) => {
  const sinceRaw = c.req.query('since') ?? '0';
  const since = Number.parseInt(sinceRaw, 10);
  const localVersion = Number.isFinite(since) && since >= 0 ? since : 0;

  const serverVersion = await getCurrentMetaVersion(c.env);
  if (serverVersion >= SEED_META_VERSION && localVersion >= serverVersion) {
    const etag = `"v${serverVersion}"`;
    c.header('ETag', etag);
    c.header('X-Meta-Version', String(serverVersion));
    c.header('Cache-Control', 'no-cache');

    if (c.req.header('If-None-Match') === etag) {
      return c.body(null, 304);
    }
    return c.json({ upToDate: true, version: serverVersion });
  }

  const store = createDataStore(c.env);
  const snapshot = await readOrBuildSnapshot(c.env, store);
  const etag = `"v${snapshot.version}"`;

  if (localVersion >= snapshot.version) {
    c.header('ETag', etag);
    c.header('X-Meta-Version', String(snapshot.version));
    return c.json({ upToDate: true, version: snapshot.version });
  }

  c.header('ETag', etag);
  c.header('X-Meta-Version', String(snapshot.version));
  c.header('Cache-Control', 'public, max-age=15');
  return c.json({ upToDate: false, snapshot });
});

/**
 * POST /v1/media/upload
 * Proxies sell_stuff item images directly to Cloudflare R2.
 */
publicRoutes.post('/media/upload', async (c) => {
  const turnstile = await verifyTurnstile(c);
  if (!turnstile.ok) return c.json({ error: turnstile.message }, 403);

  const rl = await enforceRateLimit(c, 'media_upload', 10, 20);
  if (!rl.ok) {
    c.header('Retry-After', String(rl.retryAfter));
    return c.json({ error: rl.message }, 429);
  }

  const formData = await c.req.formData().catch(() => null);
  if (!formData) {
    return c.json({ error: 'Expected multipart/form-data with "file" field.' }, 400);
  }

  const file = formData.get('file') as unknown;
  if (!file || typeof file === 'string' || typeof (file as File).arrayBuffer !== 'function') {
    return c.json({ error: 'Missing image file.' }, 400);
  }
  const uploadFile = file as File;

  const allowedTypes: Record<string, string> = {
    'image/jpeg': 'jpg',
    'image/jpg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };
  const ext = allowedTypes[uploadFile.type];
  if (!ext) {
    return c.json({ error: 'Unsupported image type. Use JPEG, PNG, or WebP.' }, 415);
  }

  const maxBytes = 2 * 1024 * 1024;
  if (uploadFile.size > maxBytes) {
    return c.json({ error: 'Image exceeds 2MB maximum size.' }, 413);
  }

  const key = `uploads/${crypto.randomUUID()}.${ext}`;
  const buffer = await uploadFile.arrayBuffer();
  await c.env.SNAPSHOT_BUCKET.put(key, buffer, {
    httpMetadata: {
      contentType: uploadFile.type,
      cacheControl: 'public, max-age=31536000, immutable',
    },
  });

  return c.json({ imageUrl: `/v1/media/${key}` }, 201);
});

/**
 * GET /v1/media/*
 * Serves uploaded images from Cloudflare R2.
 */
publicRoutes.get('/media/*', async (c) => {
  const key = c.req.path.replace(/^\/v1\/media\//, '');
  if (!key || key.includes('..')) {
    return c.json({ error: 'Invalid media key' }, 400);
  }

  const obj = await c.env.SNAPSHOT_BUCKET.get(key);
  if (!obj) {
    return c.json({ error: 'Media not found' }, 404);
  }

  const headers = new Headers();
  obj.writeHttpMetadata(headers);
  headers.set('Cache-Control', 'public, max-age=31536000, immutable');
  return new Response(obj.body, { headers });
});

/**
 * POST /v1/items
 * Student write endpoint strictly restricted to `cab_share` and `sell_stuff`.
 */
publicRoutes.post('/items', async (c) => {
  const rawBody = await c.req.json<Record<string, unknown>>().catch(() => null);
  if (!rawBody) {
    return c.json({ error: 'Invalid JSON payload.' }, 400);
  }

  // Enforce strict module permission upfront with explicit 403
  if (typeof rawBody.moduleId === 'string' && !isUserWritableItemModule(rawBody.moduleId)) {
    return c.json(
      {
        error: `Module "${rawBody.moduleId}" is Admin-Curated Read-Only. Only cab_share and sell_stuff accept student item submissions.`,
      },
      403,
    );
  }

  const parsed = CreateUserItemSchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: 'Validation failed', details: parsed.error.flatten() }, 400);
  }

  const idemKey = c.req.header('Idempotency-Key');
  const cachedIdem = await checkIdempotency(c.env, 'create_item', idemKey);
  if (cachedIdem) {
    return c.json(JSON.parse(cachedIdem), 200);
  }

  const turnstile = await verifyTurnstile(c, parsed.data.turnstileToken);
  if (!turnstile.ok) return c.json({ error: turnstile.message }, 403);

  const rl = await enforceRateLimit(c, 'user_item', 30, 15);
  if (!rl.ok) {
    c.header('Retry-After', String(rl.retryAfter));
    return c.json({ error: rl.message }, 429);
  }

  const textToScan = [
    parsed.data.title,
    parsed.data.description,
    parsed.data.subtitle ?? '',
    parsed.data.location ?? '',
    parsed.data.contactInfo ?? '',
  ].join(' ');
  const safety = checkContentSafety(textToScan);
  if (!safety.ok) {
    return c.json({ error: safety.reason }, 422);
  }

  const store = createDataStore(c.env);
  const mod = await store.getModule(parsed.data.moduleId);
  if (!mod || mod.isHidden || !mod.allowUserPosts) {
    return c.json({ error: 'This module does not currently allow user submissions.' }, 403);
  }

  const now = new Date().toISOString();
  const item: ModuleItem = {
    id: `item_${crypto.randomUUID().slice(0, 12)}`,
    moduleId: parsed.data.moduleId,
    title: parsed.data.title,
    description: parsed.data.description,
    subtitle: parsed.data.subtitle,
    location: parsed.data.location,
    priceLabel: parsed.data.priceLabel,
    contactInfo: parsed.data.contactInfo,
    imageUrl: parsed.data.imageUrl,
    tags: parsed.data.tags,
    metadata: parsed.data.metadata,
    isPinned: false,
    isCurated: false,
    authorAlias: parsed.data.authorAlias ?? 'Verified Student',
    status: 'active',
    reportCount: 0,
    createdAt: now,
    updatedAt: now,
  };

  await store.upsertItem(item);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);

  const responsePayload = { item, version: snapshot.version };
  await saveIdempotency(c.env, 'create_item', idemKey, JSON.stringify(responsePayload));
  return c.json(responsePayload, 201);
});

/**
 * POST /v1/tea
 * Anonymous Tea submission (zero PII stored; enforces Turnstile, rate limit, safety filter).
 */
publicRoutes.post('/tea', async (c) => {
  const rawBody = await c.req.json<Record<string, unknown>>().catch(() => null);
  if (!rawBody) return c.json({ error: 'Invalid JSON payload.' }, 400);

  const parsed = CreateTeaPostSchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: 'Validation failed', details: parsed.error.flatten() }, 400);
  }

  const idemKey = c.req.header('Idempotency-Key');
  const cachedIdem = await checkIdempotency(c.env, 'create_tea', idemKey);
  if (cachedIdem) {
    return c.json(JSON.parse(cachedIdem), 200);
  }

  const turnstile = await verifyTurnstile(c, parsed.data.turnstileToken);
  if (!turnstile.ok) return c.json({ error: turnstile.message }, 403);

  const rl = await enforceRateLimit(c, 'anon_tea', 20, 20);
  if (!rl.ok) {
    c.header('Retry-After', String(rl.retryAfter));
    return c.json({ error: rl.message }, 429);
  }

  const safety = checkContentSafety(`${parsed.data.content} ${parsed.data.tag}`);
  if (!safety.ok) {
    return c.json({ error: safety.reason }, 422);
  }

  const store = createDataStore(c.env);
  const now = new Date().toISOString();
  const post: TeaPost = {
    id: `tea_${crypto.randomUUID().slice(0, 12)}`,
    alias: parsed.data.alias,
    content: parsed.data.content,
    tag: parsed.data.tag,
    reactions: { spill: 0, real: 0, cap: 0 },
    hotScore: 0,
    status: 'active',
    reportCount: 0,
    createdAt: now,
    updatedAt: now,
  };

  await store.upsertTeaPost(post);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);

  const responsePayload = { post, version: snapshot.version };
  await saveIdempotency(c.env, 'create_tea', idemKey, JSON.stringify(responsePayload));
  return c.json(responsePayload, 201);
});

/**
 * POST /v1/tea/:id/react
 * Reaction pills (spill | real | cap) deduplicated per device.
 */
publicRoutes.post('/tea/:id/react', async (c) => {
  const id = c.req.param('id');
  const rawBody = await c.req.json().catch(() => null);
  const parsed = ReactTeaSchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: 'Invalid reaction type' }, 400);
  }

  const deviceHash = await getDeviceHash(c);
  const dedupKey = `tea_react:${id}:${parsed.data.reaction}:${deviceHash}`;
  const alreadyReacted = await c.env.META_KV.get(dedupKey);
  if (alreadyReacted) {
    return c.json({ error: 'You already reacted with this pill.' }, 409);
  }

  const store = createDataStore(c.env);
  const post = await store.getTeaPost(id);
  if (!post || post.status !== 'active') {
    return c.json({ error: 'Tea post not found' }, 404);
  }

  const nextReactions = { ...post.reactions };
  nextReactions[parsed.data.reaction] += 1;
  const hotScore = nextReactions.spill + nextReactions.real * 1.5 + nextReactions.cap * 0.5;

  const updated: TeaPost = {
    ...post,
    reactions: nextReactions,
    hotScore,
    updatedAt: new Date().toISOString(),
  };

  await c.env.META_KV.put(dedupKey, '1', { expirationTtl: 60 * 60 * 24 * 30 });
  await store.upsertTeaPost(updated);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);

  return c.json({ post: updated, version: snapshot.version });
});

async function handleReport(
  c: Context<{ Bindings: Env }>,
  targetType: 'tea' | 'item',
) {
  const targetId = c.req.param('id');
  if (!targetId) {
    return c.json({ error: 'Missing target id.' }, 400);
  }
  const rawBody = await c.req.json<Record<string, unknown>>().catch(() => null);
  const parsed = ReportSchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: 'Please provide a valid report reason.' }, 400);
  }

  const turnstile = await verifyTurnstile(c, parsed.data.turnstileToken);
  if (!turnstile.ok) return c.json({ error: turnstile.message }, 403);

  const rl = await enforceRateLimit(c, 'report', 5, 30);
  if (!rl.ok) {
    c.header('Retry-After', String(rl.retryAfter));
    return c.json({ error: rl.message }, 429);
  }

  const store = createDataStore(c.env);
  const deviceHash = await getDeviceHash(c);
  const duplicate = await store.hasUniqueReport(targetId, deviceHash);
  if (duplicate) {
    return c.json({ error: 'You have already reported this content.' }, 409);
  }

  const threshold = Math.max(
    1,
    Number.parseInt(c.env.REPORT_AUTO_HIDE_THRESHOLD || '3', 10) || 3,
  );
  const now = new Date().toISOString();

  if (targetType === 'tea') {
    const post = await store.getTeaPost(targetId);
    if (!post || post.status === 'deleted') {
      return c.json({ error: 'Tea post not found.' }, 404);
    }

    const nextCount = post.reportCount + 1;
    const autoHidden = nextCount >= threshold;
    await store.upsertTeaPost({
      ...post,
      reportCount: nextCount,
      status: autoHidden ? 'hidden_pending_review' : post.status,
      updatedAt: now,
    });
    await store.createReport({
      id: `rep_${crypto.randomUUID().slice(0, 12)}`,
      targetType: 'tea',
      targetId,
      moduleId: 'anon_tea',
      reason: parsed.data.reason,
      deviceHash,
      status: 'open',
      createdAt: now,
    });

    const snapshot = await rebuildAndPublishSnapshot(c.env, store);
    return c.json({
      reported: true,
      autoHidden,
      reportCount: nextCount,
      version: snapshot.version,
    });
  } else {
    const item = await store.getItem(targetId);
    if (!item || item.status === 'deleted') {
      return c.json({ error: 'Item not found.' }, 404);
    }

    const nextCount = item.reportCount + 1;
    const autoHidden = nextCount >= threshold;
    await store.upsertItem({
      ...item,
      reportCount: nextCount,
      status: autoHidden ? 'hidden_pending_review' : item.status,
      updatedAt: now,
    });
    await store.createReport({
      id: `rep_${crypto.randomUUID().slice(0, 12)}`,
      targetType: 'item',
      targetId,
      moduleId: item.moduleId,
      reason: parsed.data.reason,
      deviceHash,
      status: 'open',
      createdAt: now,
    });

    const snapshot = await rebuildAndPublishSnapshot(c.env, store);
    return c.json({
      reported: true,
      autoHidden,
      reportCount: nextCount,
      version: snapshot.version,
    });
  }
}

publicRoutes.post('/tea/:id/report', (c) => handleReport(c, 'tea'));
publicRoutes.post('/items/:id/report', (c) => handleReport(c, 'item'));

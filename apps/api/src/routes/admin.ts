import { Hono } from 'hono';
import { z } from 'zod';
import { requireAdminAuth } from '../middleware/security';
import {
  AdminItemPatchSchema,
  AdminItemSchema,
  AdminModulePatchSchema,
  AdminModuleSchema,
  WaiverUpdateSchema,
} from '../schemas';
import { createDataStore } from '../services/firestore';
import { getCurrentMetaVersion, rebuildAndPublishSnapshot } from '../services/snapshot';
import type { CampusModule, Env, ModuleItem } from '../types';

export const adminRoutes = new Hono<{ Bindings: Env }>();

adminRoutes.use('/*', requireAdminAuth);

/**
 * GET /v1/admin/bootstrap
 * Loads full admin state: all modules, all non-deleted items, tea posts, moderation queue, waiver, and meta_version.
 */
adminRoutes.get('/bootstrap', async (c) => {
  const store = createDataStore(c.env);
  const [modules, items, teaPosts, reports, waiver, metaVersion] = await Promise.all([
    store.listModules(true),
    store.listItems(true),
    store.listTeaPosts(true),
    store.listReports(),
    store.getWaiver(),
    getCurrentMetaVersion(c.env),
  ]);

  const moderationQueue = [
    ...teaPosts
      .filter((p) => p.status === 'hidden_pending_review' || p.reportCount > 0)
      .map((p) => ({
        targetType: 'tea' as const,
        targetId: p.id,
        moduleId: 'anon_tea',
        title: p.alias,
        body: p.content,
        status: p.status,
        reportCount: p.reportCount,
        createdAt: p.createdAt,
        reports: reports.filter((r) => r.targetId === p.id && r.status === 'open'),
      })),
    ...items
      .filter((i) => i.status === 'hidden_pending_review' || i.reportCount > 0)
      .map((i) => ({
        targetType: 'item' as const,
        targetId: i.id,
        moduleId: i.moduleId,
        title: i.title,
        body: i.description,
        status: i.status,
        reportCount: i.reportCount,
        createdAt: i.createdAt,
        reports: reports.filter((r) => r.targetId === i.id && r.status === 'open'),
      })),
  ].sort((a, b) => b.reportCount - a.reportCount);

  return c.json({
    metaVersion,
    modules,
    items,
    teaPosts,
    moderationQueue,
    waiver,
  });
});

// ============================================================================
// No-Code Module Builder
// ============================================================================

adminRoutes.post('/modules', async (c) => {
  const raw = await c.req.json().catch(() => null);
  const parsed = AdminModuleSchema.safeParse(raw);
  if (!parsed.success) {
    return c.json({ error: 'Invalid module payload', details: parsed.error.flatten() }, 400);
  }

  const store = createDataStore(c.env);
  const existing = await store.getModule(parsed.data.id);
  if (existing) {
    return c.json({ error: `Module "${parsed.data.id}" already exists.` }, 409);
  }

  const now = new Date().toISOString();
  const mod: CampusModule = { ...parsed.data, createdAt: now, updatedAt: now };
  await store.upsertModule(mod);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ module: mod, version: snapshot.version }, 201);
});

adminRoutes.patch('/modules/:id', async (c) => {
  const id = c.req.param('id');
  const raw = await c.req.json().catch(() => null);
  const parsed = AdminModulePatchSchema.safeParse(raw);
  if (!parsed.success) {
    return c.json({ error: 'Invalid update payload', details: parsed.error.flatten() }, 400);
  }

  const store = createDataStore(c.env);
  const existing = await store.getModule(id);
  if (!existing) {
    return c.json({ error: 'Module not found' }, 404);
  }

  const updated: CampusModule = {
    ...existing,
    ...parsed.data,
    updatedAt: new Date().toISOString(),
  };
  await store.upsertModule(updated);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ module: updated, version: snapshot.version });
});

adminRoutes.post('/modules/reorder', async (c) => {
  const schema = z.object({ orderedIds: z.array(z.string().min(1)).min(1) });
  const raw = await c.req.json().catch(() => null);
  const parsed = schema.safeParse(raw);
  if (!parsed.success) return c.json({ error: 'Invalid orderedIds payload' }, 400);

  const store = createDataStore(c.env);
  const all = await store.listModules(true);
  const map = new Map(all.map((m) => [m.id, m]));
  const now = new Date().toISOString();

  await Promise.all(
    parsed.data.orderedIds.map((id, index) => {
      const mod = map.get(id);
      if (!mod) return Promise.resolve();
      return store.upsertModule({ ...mod, order: index + 1, updatedAt: now });
    }),
  );

  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ version: snapshot.version });
});

adminRoutes.delete('/modules/:id', async (c) => {
  const id = c.req.param('id');
  const store = createDataStore(c.env);
  await store.deleteModule(id);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ deleted: true, version: snapshot.version });
});

// ============================================================================
// Content & Listings Manager
// ============================================================================

adminRoutes.post('/items', async (c) => {
  const raw = await c.req.json().catch(() => null);
  const parsed = AdminItemSchema.safeParse(raw);
  if (!parsed.success) {
    return c.json({ error: 'Invalid item payload', details: parsed.error.flatten() }, 400);
  }

  const store = createDataStore(c.env);
  const mod = await store.getModule(parsed.data.moduleId);
  if (!mod) return c.json({ error: 'Target module not found' }, 404);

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
    isPinned: parsed.data.isPinned,
    isCurated: true,
    status: 'active',
    reportCount: 0,
    createdAt: now,
    updatedAt: now,
  };

  await store.upsertItem(item);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ item, version: snapshot.version }, 201);
});

adminRoutes.patch('/items/:id', async (c) => {
  const id = c.req.param('id');
  const raw = await c.req.json().catch(() => null);
  const parsed = AdminItemPatchSchema.safeParse(raw);
  if (!parsed.success) {
    return c.json({ error: 'Invalid item update', details: parsed.error.flatten() }, 400);
  }

  const store = createDataStore(c.env);
  const existing = await store.getItem(id);
  if (!existing) return c.json({ error: 'Item not found' }, 404);

  const updated: ModuleItem = {
    ...existing,
    ...parsed.data,
    updatedAt: new Date().toISOString(),
  };
  await store.upsertItem(updated);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ item: updated, version: snapshot.version });
});

adminRoutes.delete('/items/:id', async (c) => {
  const id = c.req.param('id');
  const store = createDataStore(c.env);
  await store.deleteItem(id);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ deleted: true, version: snapshot.version });
});

// ============================================================================
// UGC Moderation Queue
// ============================================================================

adminRoutes.post('/moderation/:targetType/:id/approve', async (c) => {
  const targetType = c.req.param('targetType');
  const id = c.req.param('id');
  const store = createDataStore(c.env);
  const now = new Date().toISOString();

  if (targetType === 'tea') {
    const post = await store.getTeaPost(id);
    if (!post) return c.json({ error: 'Tea post not found' }, 404);
    await store.upsertTeaPost({ ...post, status: 'active', reportCount: 0, updatedAt: now });
  } else if (targetType === 'item') {
    const item = await store.getItem(id);
    if (!item) return c.json({ error: 'Item not found' }, 404);
    await store.upsertItem({ ...item, status: 'active', reportCount: 0, updatedAt: now });
  } else {
    return c.json({ error: 'Invalid targetType' }, 400);
  }

  await store.resolveReportsForTarget(id, 'approved');
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ approved: true, version: snapshot.version });
});

adminRoutes.post('/moderation/:targetType/:id/delete', async (c) => {
  const targetType = c.req.param('targetType');
  const id = c.req.param('id');
  const store = createDataStore(c.env);

  if (targetType === 'tea') {
    await store.deleteTeaPost(id);
  } else if (targetType === 'item') {
    await store.deleteItem(id);
  } else {
    return c.json({ error: 'Invalid targetType' }, 400);
  }

  await store.resolveReportsForTarget(id, 'deleted');
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ deleted: true, version: snapshot.version });
});

// ============================================================================
// Waiver Editor & Manual Snapshot Rebuild
// ============================================================================

adminRoutes.put('/config/waiver', async (c) => {
  const raw = await c.req.json().catch(() => null);
  const parsed = WaiverUpdateSchema.safeParse(raw);
  if (!parsed.success) {
    return c.json({ error: 'Invalid waiver payload', details: parsed.error.flatten() }, 400);
  }

  const store = createDataStore(c.env);
  const current = await store.getWaiver();
  const updated = await store.saveWaiver({
    id: 'waiver',
    ...parsed.data,
    version: current.version + 1,
    updatedAt: new Date().toISOString(),
  });

  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ waiver: updated, version: snapshot.version });
});

adminRoutes.post('/snapshot/rebuild', async (c) => {
  const store = createDataStore(c.env);
  const snapshot = await rebuildAndPublishSnapshot(c.env, store);
  return c.json({ version: snapshot.version, generatedAt: snapshot.generatedAt });
});

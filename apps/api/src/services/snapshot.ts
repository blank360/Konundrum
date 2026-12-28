import { DEFAULT_WAIVER, SEED_ITEMS, SEED_META_VERSION, SEED_MODULES, SEED_TEA_POSTS } from '../seed';
import type { DataStore } from './firestore';
import type { Env, ModuleItem, SnapshotPayload } from '../types';

const META_VERSION_KEY = 'meta_version';

export async function getCurrentMetaVersion(env: Env): Promise<number> {
  const raw = await env.META_KV.get(META_VERSION_KEY);
  const parsed = raw ? Number.parseInt(raw, 10) : 0;
  return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
}

export function snapshotR2Key(version: number): string {
  return `snapshots/v${version}.json`;
}

function edgeCacheUrl(version: number): string {
  return `https://cache.unipulse.internal/v1/snapshots/v${version}.json`;
}

export async function rebuildAndPublishSnapshot(env: Env, store: DataStore): Promise<SnapshotPayload> {
  const currentVersion = await getCurrentMetaVersion(env);
  const nextVersion = Math.max(currentVersion + 1, SEED_META_VERSION);

  let [modules, items, teaPosts, waiver] = await Promise.all([
    store.listModules(false),
    store.listItems(false),
    store.listTeaPosts(false),
    store.getWaiver(),
  ]);

  // First-time cold Firestore bootstrap: populate initial modules, items, tea & waiver
  if (modules.length === 0) {
    await Promise.all([
      ...SEED_MODULES.map((m) => store.upsertModule(m)),
      ...SEED_ITEMS.map((i) => store.upsertItem(i)),
      ...SEED_TEA_POSTS.map((t) => store.upsertTeaPost(t)),
      store.saveWaiver(DEFAULT_WAIVER),
    ]);
    [modules, items, teaPosts, waiver] = await Promise.all([
      store.listModules(false),
      store.listItems(false),
      store.listTeaPosts(false),
      store.getWaiver(),
    ]);
  }

  const itemsByModule: Record<string, ModuleItem[]> = {};
  for (const mod of modules) {
    itemsByModule[mod.id] = [];
  }
  for (const item of items) {
    if (!itemsByModule[item.moduleId]) {
      itemsByModule[item.moduleId] = [];
    }
    itemsByModule[item.moduleId].push(item);
  }

  const payload: SnapshotPayload = {
    version: nextVersion,
    generatedAt: new Date().toISOString(),
    modules,
    itemsByModule,
    teaPosts,
    waiver,
  };

  const serialized = JSON.stringify(payload);

  // 1. Write versioned immutable snapshot to Cloudflare R2
  await env.SNAPSHOT_BUCKET.put(snapshotR2Key(nextVersion), serialized, {
    httpMetadata: {
      contentType: 'application/json; charset=utf-8',
      cacheControl: 'public, max-age=31536000, immutable',
    },
  });

  // 2. Atomically bump meta_version in KV
  await env.META_KV.put(META_VERSION_KEY, String(nextVersion));

  // 3. Invalidate previous Cache API entry & warm new version in edge cache
  try {
    const cache = (caches as unknown as { default: Cache }).default;
    if (currentVersion > 0) {
      await cache.delete(edgeCacheUrl(currentVersion));
    }
    await cache.put(
      edgeCacheUrl(nextVersion),
      new Response(serialized, {
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'public, max-age=31536000, immutable',
          ETag: `"v${nextVersion}"`,
        },
      }),
    );
  } catch {
    // Cache API may be a no-op in Vitest/non-CF test environments
  }

  return payload;
}

export async function readOrBuildSnapshot(env: Env, store: DataStore): Promise<SnapshotPayload> {
  const version = await getCurrentMetaVersion(env);
  if (version < SEED_META_VERSION) {
    return rebuildAndPublishSnapshot(env, store);
  }

  // 1. Try Workers Cache API first (0ms edge hit)
  try {
    const cache = (caches as unknown as { default: Cache }).default;
    const cached = await cache.match(edgeCacheUrl(version));
    if (cached) {
      return (await cached.json()) as SnapshotPayload;
    }
  } catch {
    // Ignore when Cache API is unavailable in test runtime
  }

  // 2. Fallback to Cloudflare R2 (zero Firestore reads)
  const r2Object = await env.SNAPSHOT_BUCKET.get(snapshotR2Key(version));
  if (r2Object) {
    const body = await r2Object.text();
    try {
      const cache = (caches as unknown as { default: Cache }).default;
      await cache.put(
        edgeCacheUrl(version),
        new Response(body, {
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'Cache-Control': 'public, max-age=31536000, immutable',
            ETag: `"v${version}"`,
          },
        }),
      );
    } catch {
      // Ignore
    }
    return JSON.parse(body) as SnapshotPayload;
  }

  // 3. Cold bootstrap: build from Firestore/store & persist to R2 + KV
  return rebuildAndPublishSnapshot(env, store);
}

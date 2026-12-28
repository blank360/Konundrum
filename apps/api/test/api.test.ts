import { describe, expect, it } from 'vitest';
import app from '../src/index';
import type { Env } from '../src/types';

class MockKV {
  private map = new Map<string, string>();
  async get(key: string) {
    return this.map.get(key) ?? null;
  }
  async put(key: string, value: string) {
    this.map.set(key, value);
  }
  async delete(key: string) {
    this.map.delete(key);
  }
}

class MockR2 {
  private map = new Map<string, { body: string | ArrayBuffer; contentType?: string }>();
  async put(
    key: string,
    value: string | ArrayBuffer,
    opts?: { httpMetadata?: { contentType?: string } },
  ) {
    this.map.set(key, { body: value, contentType: opts?.httpMetadata?.contentType });
  }
  async get(key: string) {
    const entry = this.map.get(key);
    if (!entry) return null;
    return {
      body: entry.body,
      text: async () =>
        typeof entry.body === 'string'
          ? entry.body
          : new TextDecoder().decode(new Uint8Array(entry.body)),
      writeHttpMetadata: (headers: Headers) => {
        if (entry.contentType) headers.set('Content-Type', entry.contentType);
      },
    };
  }
}

function createTestEnv(): Env {
  return {
    SNAPSHOT_BUCKET: new MockR2() as unknown as R2Bucket,
    META_KV: new MockKV() as unknown as KVNamespace,
    ENVIRONMENT: 'development',
    ALLOWED_ORIGINS: '*',
    REPORT_AUTO_HIDE_THRESHOLD: '3',
    TURNSTILE_BYPASS_IN_DEV: 'true',
    DEV_ADMIN_BYPASS: 'true',
    FIREBASE_PROJECT_ID: 'test-project',
    ADMIN_EMAILS: 'admin@unipulse.edu',
  };
}

describe('UniPulse Edge API', () => {
  it('serves R2 snapshot on cold sync and 304/upToDate on subsequent syncs', async () => {
    const env = createTestEnv();

    const first = await app.request('/v1/sync?since=0', {}, env);
    expect(first.status).toBe(200);
    const body1 = (await first.json()) as {
      upToDate: boolean;
      snapshot: { version: number; modules: Array<{ id: string; mode: string; allowUserPosts: boolean }> };
    };
    expect(body1.upToDate).toBe(false);
    expect(body1.snapshot.version).toBeGreaterThanOrEqual(4);
    expect(body1.snapshot.modules.length).toBeGreaterThanOrEqual(19);
    expect(body1.snapshot.modules.some((m) => m.id === 'gym_nutrition')).toBe(true);

    const nightMods = body1.snapshot.modules.filter((m) => m.mode === 'night');
    expect(nightMods.length).toBe(4);
    expect(nightMods.every((m) => m.allowUserPosts === false)).toBe(true);

    const ver = body1.snapshot.version;
    const second = await app.request(`/v1/sync?since=${ver}`, {}, env);
    expect(second.status).toBe(200);
    const body2 = (await second.json()) as { upToDate: boolean; version: number };
    expect(body2.upToDate).toBe(true);
    expect(body2.version).toBe(ver);

    const notMod = await app.request(
      `/v1/sync?since=${ver}`,
      { headers: { 'If-None-Match': `"v${ver}"` } },
      env,
    );
    expect(notMod.status).toBe(304);
  });

  it('blocks student writes to read-only curated modules and allows cab_share with idempotency', async () => {
    const env = createTestEnv();

    const blocked = await app.request(
      '/v1/items',
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-Device-Id': 'dev-1' },
        body: JSON.stringify({
          moduleId: 'medical_shops',
          title: 'Fake Pharmacy',
          description: 'Trying to bypass curated module lock',
        }),
      },
      env,
    );
    expect(blocked.status).toBe(403);

    const allowed = await app.request(
      '/v1/items',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Device-Id': 'dev-1',
          'Idempotency-Key': 'idem-cab-1',
        },
        body: JSON.stringify({
          moduleId: 'cab_share',
          title: 'Gate 2 to Railway Station 6 PM',
          description: 'Looking for 2 co-passengers to share cab fare.',
          priceLabel: '₹150/seat',
          contactInfo: 'TG: @campus_dev',
        }),
      },
      env,
    );
    expect(allowed.status).toBe(201);
    const created = (await allowed.json()) as { version: number; item: { id: string } };
    expect(created.version).toBeGreaterThanOrEqual(1);

    // Same Idempotency-Key returns cached result cleanly without tripping cooldown
    const replay = await app.request(
      '/v1/items',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Device-Id': 'dev-1',
          'Idempotency-Key': 'idem-cab-1',
        },
        body: JSON.stringify({
          moduleId: 'cab_share',
          title: 'Gate 2 to Railway Station 6 PM',
          description: 'Looking for 2 co-passengers to share cab fare.',
        }),
      },
      env,
    );
    expect(replay.status).toBe(200);
    const replayed = (await replay.json()) as { item: { id: string } };
    expect(replayed.item.id).toBe(created.item.id);
  });

  it('rejects phishing links and auto-hides tea posts after 3 unique reports until admin approval', async () => {
    const env = createTestEnv();

    const phish = await app.request(
      '/v1/tea',
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-Device-Id': 'dev-2' },
        body: JSON.stringify({
          alias: 'Silent Fox #303',
          content: 'Claim free prize at http://bit.ly/free-campus-cash right now!',
          tag: 'Campus',
        }),
      },
      env,
    );
    expect(phish.status).toBe(422);

    const validTea = await app.request(
      '/v1/tea',
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-Device-Id': 'dev-3' },
        body: JSON.stringify({
          alias: 'Cosmic Badger #512',
          content: 'The new espresso machine in the night canteen actually slaps.',
          tag: 'Canteen',
        }),
      },
      env,
    );
    expect(validTea.status).toBe(201);
    const { post } = (await validTea.json()) as { post: { id: string } };

    // 3 unique devices report the post
    for (const dev of ['rep-1', 'rep-2', 'rep-3']) {
      const rep = await app.request(
        `/v1/tea/${post.id}/report`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'X-Device-Id': dev },
          body: JSON.stringify({ reason: 'Spam test report' }),
        },
        env,
      );
      expect(rep.status).toBe(200);
    }

    // Verify post is hidden from public snapshot
    const syncAfterHide = await app.request('/v1/sync?since=0', {}, env);
    const syncData = (await syncAfterHide.json()) as {
      snapshot: { teaPosts: Array<{ id: string }> };
    };
    expect(syncData.snapshot.teaPosts.some((p) => p.id === post.id)).toBe(false);

    // Verify admin bootstrap shows it in moderationQueue and approve restores it
    const adminRes = await app.request(
      '/v1/admin/bootstrap',
      { headers: { Authorization: 'Bearer dev-admin-token' } },
      env,
    );
    expect(adminRes.status).toBe(200);
    const adminData = (await adminRes.json()) as {
      moderationQueue: Array<{ targetId: string }>;
    };
    expect(adminData.moderationQueue.some((q) => q.targetId === post.id)).toBe(true);

    const approve = await app.request(
      `/v1/admin/moderation/tea/${post.id}/approve`,
      { method: 'POST', headers: { Authorization: 'Bearer dev-admin-token' } },
      env,
    );
    expect(approve.status).toBe(200);

    const syncAfterApprove = await app.request('/v1/sync?since=0', {}, env);
    const approvedData = (await syncAfterApprove.json()) as {
      snapshot: { teaPosts: Array<{ id: string }> };
    };
    expect(approvedData.snapshot.teaPosts.some((p) => p.id === post.id)).toBe(true);
  });
});

import {
  DEFAULT_WAIVER,
  SEED_ITEMS,
  SEED_META_VERSION,
  SEED_MODULES,
  SEED_TEA_POSTS,
} from '../seed';
import type {
  CampusModule,
  Env,
  ModuleItem,
  ReportRecord,
  TeaPost,
  WaiverConfig,
} from '../types';

export interface DataStore {
  listModules(includeHidden?: boolean): Promise<CampusModule[]>;
  getModule(id: string): Promise<CampusModule | null>;
  upsertModule(mod: CampusModule): Promise<CampusModule>;
  deleteModule(id: string): Promise<void>;

  listItems(includeHidden?: boolean): Promise<ModuleItem[]>;
  getItem(id: string): Promise<ModuleItem | null>;
  upsertItem(item: ModuleItem): Promise<ModuleItem>;
  deleteItem(id: string): Promise<void>;

  listTeaPosts(includeHidden?: boolean): Promise<TeaPost[]>;
  getTeaPost(id: string): Promise<TeaPost | null>;
  upsertTeaPost(post: TeaPost): Promise<TeaPost>;
  deleteTeaPost(id: string): Promise<void>;

  listReports(): Promise<ReportRecord[]>;
  hasUniqueReport(targetId: string, deviceHash: string): Promise<boolean>;
  createReport(report: ReportRecord): Promise<ReportRecord>;
  resolveReportsForTarget(targetId: string, status: 'approved' | 'deleted'): Promise<void>;

  getWaiver(): Promise<WaiverConfig>;
  saveWaiver(waiver: WaiverConfig): Promise<WaiverConfig>;
}

interface LocalDbState {
  seedVersion?: number;
  modules: Record<string, CampusModule>;
  items: Record<string, ModuleItem>;
  tea_posts: Record<string, TeaPost>;
  reports: Record<string, ReportRecord>;
  waiver: WaiverConfig;
}

const LOCAL_DB_KEY = '__unipulse_dev_db_v1';

class KvLocalDataStore implements DataStore {
  constructor(private kv: KVNamespace) {}

  private async load(): Promise<LocalDbState> {
    const raw = await this.kv.get(LOCAL_DB_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as LocalDbState;
      if ((parsed.seedVersion ?? 1) < SEED_META_VERSION) {
        const retiredIds = new Set(['late_food', 'night_medical', 'safe_return', 'chill_spots']);
        for (const id of retiredIds) {
          delete parsed.modules[id];
        }
        for (const itemId of Object.keys(parsed.items)) {
          if (retiredIds.has(parsed.items[itemId].moduleId)) {
            delete parsed.items[itemId];
          }
        }
        for (const mod of SEED_MODULES) {
          if (!parsed.modules[mod.id]) parsed.modules[mod.id] = mod;
        }
        for (const item of SEED_ITEMS) {
          if (!parsed.items[item.id]) parsed.items[item.id] = item;
        }
        parsed.seedVersion = SEED_META_VERSION;
        await this.kv.put(LOCAL_DB_KEY, JSON.stringify(parsed));
      }
      return parsed;
    }
    const seeded: LocalDbState = {
      seedVersion: SEED_META_VERSION,
      modules: Object.fromEntries(SEED_MODULES.map((m) => [m.id, m])),
      items: Object.fromEntries(SEED_ITEMS.map((i) => [i.id, i])),
      tea_posts: Object.fromEntries(SEED_TEA_POSTS.map((t) => [t.id, t])),
      reports: {},
      waiver: DEFAULT_WAIVER,
    };
    await this.kv.put(LOCAL_DB_KEY, JSON.stringify(seeded));
    return seeded;
  }

  private async save(state: LocalDbState): Promise<void> {
    await this.kv.put(LOCAL_DB_KEY, JSON.stringify(state));
  }

  async listModules(includeHidden = false): Promise<CampusModule[]> {
    const db = await this.load();
    return Object.values(db.modules)
      .filter((m) => includeHidden || !m.isHidden)
      .sort((a, b) => a.order - b.order);
  }

  async getModule(id: string): Promise<CampusModule | null> {
    const db = await this.load();
    return db.modules[id] ?? null;
  }

  async upsertModule(mod: CampusModule): Promise<CampusModule> {
    const db = await this.load();
    db.modules[mod.id] = mod;
    await this.save(db);
    return mod;
  }

  async deleteModule(id: string): Promise<void> {
    const db = await this.load();
    delete db.modules[id];
    await this.save(db);
  }

  async listItems(includeHidden = false): Promise<ModuleItem[]> {
    const db = await this.load();
    return Object.values(db.items)
      .filter((i) => (includeHidden ? i.status !== 'deleted' : i.status === 'active'))
      .sort((a, b) => {
        if (a.isPinned !== b.isPinned) return a.isPinned ? -1 : 1;
        return b.createdAt.localeCompare(a.createdAt);
      });
  }

  async getItem(id: string): Promise<ModuleItem | null> {
    const db = await this.load();
    return db.items[id] ?? null;
  }

  async upsertItem(item: ModuleItem): Promise<ModuleItem> {
    const db = await this.load();
    db.items[item.id] = item;
    await this.save(db);
    return item;
  }

  async deleteItem(id: string): Promise<void> {
    const db = await this.load();
    if (db.items[id]) {
      db.items[id] = { ...db.items[id], status: 'deleted', updatedAt: new Date().toISOString() };
      await this.save(db);
    }
  }

  async listTeaPosts(includeHidden = false): Promise<TeaPost[]> {
    const db = await this.load();
    return Object.values(db.tea_posts)
      .filter((p) => (includeHidden ? p.status !== 'deleted' : p.status === 'active'))
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async getTeaPost(id: string): Promise<TeaPost | null> {
    const db = await this.load();
    return db.tea_posts[id] ?? null;
  }

  async upsertTeaPost(post: TeaPost): Promise<TeaPost> {
    const db = await this.load();
    db.tea_posts[post.id] = post;
    await this.save(db);
    return post;
  }

  async deleteTeaPost(id: string): Promise<void> {
    const db = await this.load();
    if (db.tea_posts[id]) {
      db.tea_posts[id] = { ...db.tea_posts[id], status: 'deleted', updatedAt: new Date().toISOString() };
      await this.save(db);
    }
  }

  async listReports(): Promise<ReportRecord[]> {
    const db = await this.load();
    return Object.values(db.reports).sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async hasUniqueReport(targetId: string, deviceHash: string): Promise<boolean> {
    const db = await this.load();
    return Object.values(db.reports).some(
      (r) => r.targetId === targetId && r.deviceHash === deviceHash && r.status === 'open',
    );
  }

  async createReport(report: ReportRecord): Promise<ReportRecord> {
    const db = await this.load();
    db.reports[report.id] = report;
    await this.save(db);
    return report;
  }

  async resolveReportsForTarget(targetId: string, status: 'approved' | 'deleted'): Promise<void> {
    const db = await this.load();
    for (const key of Object.keys(db.reports)) {
      if (db.reports[key].targetId === targetId) {
        db.reports[key].status = status;
      }
    }
    await this.save(db);
  }

  async getWaiver(): Promise<WaiverConfig> {
    const db = await this.load();
    return db.waiver;
  }

  async saveWaiver(waiver: WaiverConfig): Promise<WaiverConfig> {
    const db = await this.load();
    db.waiver = waiver;
    await this.save(db);
    return waiver;
  }
}

// ============================================================================
// Production Firestore REST Client using Web Crypto RS256 Service Account JWT
// ============================================================================

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

type FirestoreValue =
  | { stringValue: string }
  | { integerValue: string }
  | { doubleValue: number }
  | { booleanValue: boolean }
  | { nullValue: null }
  | { arrayValue: { values?: FirestoreValue[] } }
  | { mapValue: { fields?: Record<string, FirestoreValue> } };

function toBase64Url(input: ArrayBuffer | Uint8Array | string): string {
  const bytes =
    typeof input === 'string'
      ? new TextEncoder().encode(input)
      : input instanceof Uint8Array
        ? input
        : new Uint8Array(input);
  let binary = '';
  for (let i = 0; i < bytes.byteLength; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s+/g, '');
  const binary = atob(body);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

function encodeFsValue(val: unknown): FirestoreValue {
  if (val === null || val === undefined) return { nullValue: null };
  if (typeof val === 'string') return { stringValue: val };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    return Number.isInteger(val) ? { integerValue: String(val) } : { doubleValue: val };
  }
  if (Array.isArray(val)) {
    return { arrayValue: { values: val.map((v) => encodeFsValue(v)) } };
  }
  if (typeof val === 'object') {
    const fields: Record<string, FirestoreValue> = {};
    for (const [k, v] of Object.entries(val as Record<string, unknown>)) {
      if (v !== undefined) fields[k] = encodeFsValue(v);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(val) };
}

function decodeFsValue(val: FirestoreValue): unknown {
  if ('stringValue' in val) return val.stringValue;
  if ('integerValue' in val) return Number(val.integerValue);
  if ('doubleValue' in val) return val.doubleValue;
  if ('booleanValue' in val) return val.booleanValue;
  if ('nullValue' in val) return null;
  if ('arrayValue' in val) return (val.arrayValue.values ?? []).map(decodeFsValue);
  if ('mapValue' in val) {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(val.mapValue.fields ?? {})) {
      out[k] = decodeFsValue(v);
    }
    return out;
  }
  return null;
}

function decodeDocument<T>(doc: { name: string; fields?: Record<string, FirestoreValue> }): T {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(doc.fields ?? {})) {
    out[k] = decodeFsValue(v);
  }
  if (!out.id) {
    const parts = doc.name.split('/');
    out.id = parts[parts.length - 1];
  }
  return out as T;
}

class FirestoreRestDataStore implements DataStore {
  private sa: ServiceAccount;
  private cachedToken: { token: string; expiresAt: number } | null = null;

  constructor(saJson: string) {
    this.sa = JSON.parse(saJson) as ServiceAccount;
  }

  private get baseUrl(): string {
    return `https://firestore.googleapis.com/v1/projects/${this.sa.project_id}/databases/(default)/documents`;
  }

  private async getAccessToken(): Promise<string> {
    const now = Math.floor(Date.now() / 1000);
    if (this.cachedToken && this.cachedToken.expiresAt > now + 60) {
      return this.cachedToken.token;
    }

    const header = toBase64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
    const payload = toBase64Url(
      JSON.stringify({
        iss: this.sa.client_email,
        scope: 'https://www.googleapis.com/auth/datastore',
        aud: 'https://oauth2.googleapis.com/token',
        iat: now,
        exp: now + 3600,
      }),
    );

    const key = await crypto.subtle.importKey(
      'pkcs8',
      pemToArrayBuffer(this.sa.private_key),
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false,
      ['sign'],
    );
    const sig = await crypto.subtle.sign(
      'RSASSA-PKCS1-v1_5',
      key,
      new TextEncoder().encode(`${header}.${payload}`),
    );
    const jwt = `${header}.${payload}.${toBase64Url(sig)}`;

    const res = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion: jwt,
      }),
    });
    if (!res.ok) {
      throw new Error(`OAuth token exchange failed: ${res.status} ${await res.text()}`);
    }
    const json = (await res.json()) as { access_token: string; expires_in: number };
    this.cachedToken = { token: json.access_token, expiresAt: now + json.expires_in };
    return json.access_token;
  }

  private async request<T>(path: string, init?: RequestInit): Promise<T> {
    const token = await this.getAccessToken();
    const res = await fetch(`${this.baseUrl}${path}`, {
      ...init,
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
        ...(init?.headers ?? {}),
      },
    });
    if (!res.ok) {
      throw new Error(`Firestore API error ${res.status}: ${await res.text()}`);
    }
    return (await res.json()) as T;
  }

  private async listCollection<T>(collection: string): Promise<T[]> {
    const out: T[] = [];
    let pageToken: string | undefined;
    do {
      const qs = new URLSearchParams({ pageSize: '300' });
      if (pageToken) qs.set('pageToken', pageToken);
      const res = await this.request<{
        documents?: Array<{ name: string; fields?: Record<string, FirestoreValue> }>;
        nextPageToken?: string;
      }>(`/${collection}?${qs.toString()}`);
      for (const doc of res.documents ?? []) {
        out.push(decodeDocument<T>(doc));
      }
      pageToken = res.nextPageToken;
    } while (pageToken);
    return out;
  }

  private async getDoc<T>(collection: string, id: string): Promise<T | null> {
    const token = await this.getAccessToken();
    const res = await fetch(`${this.baseUrl}/${collection}/${encodeURIComponent(id)}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    if (res.status === 404) return null;
    if (!res.ok) throw new Error(`Firestore getDoc error ${res.status}`);
    const doc = (await res.json()) as { name: string; fields?: Record<string, FirestoreValue> };
    return decodeDocument<T>(doc);
  }

  private async setDoc<T extends { id: string }>(collection: string, data: T): Promise<T> {
    const fields: Record<string, FirestoreValue> = {};
    for (const [k, v] of Object.entries(data as unknown as Record<string, unknown>)) {
      if (v !== undefined) fields[k] = encodeFsValue(v);
    }
    await this.request(`/${collection}/${encodeURIComponent(data.id)}`, {
      method: 'PATCH',
      body: JSON.stringify({ fields }),
    });
    return data;
  }

  private async removeDoc(collection: string, id: string): Promise<void> {
    await this.request(`/${collection}/${encodeURIComponent(id)}`, { method: 'DELETE' });
  }

  async listModules(includeHidden = false): Promise<CampusModule[]> {
    const docs = await this.listCollection<CampusModule>('modules');
    return docs
      .filter((m) => includeHidden || !m.isHidden)
      .sort((a, b) => a.order - b.order);
  }

  getModule(id: string): Promise<CampusModule | null> {
    return this.getDoc<CampusModule>('modules', id);
  }

  upsertModule(mod: CampusModule): Promise<CampusModule> {
    return this.setDoc('modules', mod);
  }

  deleteModule(id: string): Promise<void> {
    return this.removeDoc('modules', id);
  }

  async listItems(includeHidden = false): Promise<ModuleItem[]> {
    const docs = await this.listCollection<ModuleItem>('items');
    return docs
      .filter((i) => (includeHidden ? i.status !== 'deleted' : i.status === 'active'))
      .sort((a, b) => {
        if (a.isPinned !== b.isPinned) return a.isPinned ? -1 : 1;
        return b.createdAt.localeCompare(a.createdAt);
      });
  }

  getItem(id: string): Promise<ModuleItem | null> {
    return this.getDoc<ModuleItem>('items', id);
  }

  upsertItem(item: ModuleItem): Promise<ModuleItem> {
    return this.setDoc('items', item);
  }

  async deleteItem(id: string): Promise<void> {
    const existing = await this.getItem(id);
    if (existing) {
      await this.upsertItem({ ...existing, status: 'deleted', updatedAt: new Date().toISOString() });
    }
  }

  async listTeaPosts(includeHidden = false): Promise<TeaPost[]> {
    const docs = await this.listCollection<TeaPost>('tea_posts');
    return docs
      .filter((p) => (includeHidden ? p.status !== 'deleted' : p.status === 'active'))
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  getTeaPost(id: string): Promise<TeaPost | null> {
    return this.getDoc<TeaPost>('tea_posts', id);
  }

  upsertTeaPost(post: TeaPost): Promise<TeaPost> {
    return this.setDoc('tea_posts', post);
  }

  async deleteTeaPost(id: string): Promise<void> {
    const existing = await this.getTeaPost(id);
    if (existing) {
      await this.upsertTeaPost({ ...existing, status: 'deleted', updatedAt: new Date().toISOString() });
    }
  }

  async listReports(): Promise<ReportRecord[]> {
    const docs = await this.listCollection<ReportRecord>('reports');
    return docs.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async hasUniqueReport(targetId: string, deviceHash: string): Promise<boolean> {
    const reports = await this.listReports();
    return reports.some((r) => r.targetId === targetId && r.deviceHash === deviceHash && r.status === 'open');
  }

  createReport(report: ReportRecord): Promise<ReportRecord> {
    return this.setDoc('reports', report);
  }

  async resolveReportsForTarget(targetId: string, status: 'approved' | 'deleted'): Promise<void> {
    const reports = await this.listReports();
    const matching = reports.filter((r) => r.targetId === targetId && r.status === 'open');
    await Promise.all(matching.map((r) => this.setDoc('reports', { ...r, status })));
  }

  async getWaiver(): Promise<WaiverConfig> {
    const existing = await this.getDoc<WaiverConfig>('config', 'waiver');
    return existing ?? DEFAULT_WAIVER;
  }

  saveWaiver(waiver: WaiverConfig): Promise<WaiverConfig> {
    return this.setDoc('config', waiver);
  }
}

export function createDataStore(env: Env): DataStore {
  if (env.FIREBASE_SERVICE_ACCOUNT_JSON && env.FIREBASE_SERVICE_ACCOUNT_JSON.trim().startsWith('{')) {
    return new FirestoreRestDataStore(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  }
  return new KvLocalDataStore(env.META_KV);
}

export type AppMode = 'day' | 'night';
export type ContentStatus = 'active' | 'hidden_pending_review' | 'deleted';

export interface CampusModule {
  id: string;
  title: string;
  subtitle: string;
  mode: AppMode;
  iconKey: string;
  accentColor: string;
  allowUserPosts: boolean;
  isHidden: boolean;
  order: number;
  createdAt: string;
  updatedAt: string;
}

export interface ModuleItem {
  id: string;
  moduleId: string;
  title: string;
  description: string;
  subtitle?: string;
  location?: string;
  priceLabel?: string;
  contactInfo?: string;
  imageUrl?: string;
  tags: string[];
  metadata: Record<string, string | number | boolean>;
  isPinned: boolean;
  isCurated: boolean;
  authorAlias?: string;
  status: ContentStatus;
  reportCount: number;
  createdAt: string;
  updatedAt: string;
}

export interface TeaReactions {
  spill: number;
  real: number;
  cap: number;
}

export interface TeaPost {
  id: string;
  alias: string;
  content: string;
  tag: string;
  reactions: TeaReactions;
  hotScore: number;
  status: ContentStatus;
  reportCount: number;
  createdAt: string;
  updatedAt: string;
}

export interface ReportRecord {
  id: string;
  targetType: 'tea' | 'item';
  targetId: string;
  moduleId: string;
  reason: string;
  deviceHash: string;
  status: 'open' | 'approved' | 'deleted';
  createdAt: string;
}

export interface WaiverConfig {
  id: 'waiver';
  title: string;
  subtitle: string;
  body: string;
  acceptButtonLabel: string;
  version: number;
  updatedAt: string;
}

export interface SnapshotPayload {
  version: number;
  generatedAt: string;
  modules: CampusModule[];
  itemsByModule: Record<string, ModuleItem[]>;
  teaPosts: TeaPost[];
  waiver: WaiverConfig;
}

export interface Env {
  SNAPSHOT_BUCKET: R2Bucket;
  META_KV: KVNamespace;
  ENVIRONMENT: string;
  ALLOWED_ORIGINS: string;
  REPORT_AUTO_HIDE_THRESHOLD: string;
  TURNSTILE_BYPASS_IN_DEV: string;
  DEV_ADMIN_BYPASS?: string;
  FIREBASE_PROJECT_ID: string;
  ADMIN_EMAILS: string;
  TURNSTILE_SECRET_KEY?: string;
  FIREBASE_SERVICE_ACCOUNT_JSON?: string;
}

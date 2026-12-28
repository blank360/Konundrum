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
  isPinned: boolean;
  isCurated: boolean;
  authorAlias?: string;
  status: ContentStatus;
  reportCount: number;
  createdAt: string;
}

export interface ModerationQueueItem {
  targetType: 'tea' | 'item';
  targetId: string;
  moduleId: string;
  title: string;
  body: string;
  status: ContentStatus;
  reportCount: number;
  createdAt: string;
  reports: Array<{
    id: string;
    reason: string;
    createdAt: string;
  }>;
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

export interface AdminBootstrapPayload {
  metaVersion: number;
  modules: CampusModule[];
  items: ModuleItem[];
  moderationQueue: ModerationQueueItem[];
  waiver: WaiverConfig;
}

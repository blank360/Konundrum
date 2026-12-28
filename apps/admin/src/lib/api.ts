import type { AdminBootstrapPayload, CampusModule, ModuleItem, WaiverConfig } from '../types';

const API_BASE = (import.meta.env.VITE_API_BASE_URL || 'http://localhost:8787').replace(/\/$/, '');

export class AdminApiClient {
  constructor(private getToken: () => Promise<string>) {}

  private async request<T>(path: string, init?: RequestInit): Promise<T> {
    const token = await this.getToken();
    const res = await fetch(`${API_BASE}${path}`, {
      ...init,
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
        ...(init?.headers ?? {}),
      },
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) {
      throw new Error((data as { error?: string }).error || `Request failed (${res.status})`);
    }
    return data as T;
  }

  getBootstrap(): Promise<AdminBootstrapPayload> {
    return this.request<AdminBootstrapPayload>('/v1/admin/bootstrap');
  }

  createModule(payload: Omit<CampusModule, 'createdAt' | 'updatedAt'>) {
    return this.request<{ module: CampusModule; version: number }>('/v1/admin/modules', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  }

  updateModule(id: string, payload: Partial<CampusModule>) {
    return this.request<{ module: CampusModule; version: number }>(`/v1/admin/modules/${id}`, {
      method: 'PATCH',
      body: JSON.stringify(payload),
    });
  }

  reorderModules(orderedIds: string[]) {
    return this.request<{ version: number }>('/v1/admin/modules/reorder', {
      method: 'POST',
      body: JSON.stringify({ orderedIds }),
    });
  }

  deleteModule(id: string) {
    return this.request<{ deleted: boolean; version: number }>(`/v1/admin/modules/${id}`, {
      method: 'DELETE',
    });
  }

  createItem(payload: {
    moduleId: string;
    title: string;
    description: string;
    subtitle?: string;
    location?: string;
    priceLabel?: string;
    contactInfo?: string;
    tags: string[];
    isPinned: boolean;
  }) {
    return this.request<{ item: ModuleItem; version: number }>('/v1/admin/items', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  }

  updateItem(id: string, payload: Partial<ModuleItem>) {
    return this.request<{ item: ModuleItem; version: number }>(`/v1/admin/items/${id}`, {
      method: 'PATCH',
      body: JSON.stringify(payload),
    });
  }

  deleteItem(id: string) {
    return this.request<{ deleted: boolean; version: number }>(`/v1/admin/items/${id}`, {
      method: 'DELETE',
    });
  }

  approveModeration(targetType: 'tea' | 'item', id: string) {
    return this.request<{ approved: boolean; version: number }>(
      `/v1/admin/moderation/${targetType}/${id}/approve`,
      { method: 'POST' },
    );
  }

  deleteModeration(targetType: 'tea' | 'item', id: string) {
    return this.request<{ deleted: boolean; version: number }>(
      `/v1/admin/moderation/${targetType}/${id}/delete`,
      { method: 'POST' },
    );
  }

  updateWaiver(payload: Pick<WaiverConfig, 'title' | 'subtitle' | 'body' | 'acceptButtonLabel'>) {
    return this.request<{ waiver: WaiverConfig; version: number }>('/v1/admin/config/waiver', {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
  }

  rebuildSnapshot() {
    return this.request<{ version: number; generatedAt: string }>('/v1/admin/snapshot/rebuild', {
      method: 'POST',
    });
  }
}

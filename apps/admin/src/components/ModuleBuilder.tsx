import React, { useState } from 'react';
import { ArrowDown, ArrowUp, Eye, EyeOff, Lock, Plus, ShieldCheck, Trash2, Unlock } from 'lucide-react';
import type { AdminApiClient } from '../lib/api';
import type { AppMode, CampusModule } from '../types';

const ICON_KEYS = [
  'car',
  'shopping_bag',
  'flame',
  'pill',
  'compass',
  'utensils',
  'key',
  'graduation_cap',
  'phone',
  'book_open',
  'search',
  'home',
  'soup',
  'trophy',
  'sparkles',
  'music',
  'shield',
  'zap',
];

interface Props {
  api: AdminApiClient;
  modules: CampusModule[];
  onRefresh: () => Promise<void>;
  onNotify: (msg: string) => void;
}

export const ModuleBuilder: React.FC<Props> = ({ api, modules, onRefresh, onNotify }) => {
  const [id, setId] = useState('');
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [mode, setMode] = useState<AppMode>('day');
  const [iconKey, setIconKey] = useState('sparkles');
  const [accentColor, setAccentColor] = useState('#2563EB');
  const [allowUserPosts, setAllowUserPosts] = useState(false);
  const [busy, setBusy] = useState(false);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    try {
      const res = await api.createModule({
        id: id.trim().toLowerCase().replace(/[^a-z0-9_]/g, '_'),
        title: title.trim(),
        subtitle: subtitle.trim(),
        mode,
        iconKey,
        accentColor,
        allowUserPosts,
        isHidden: false,
        order: modules.length + 1,
      });
      setId('');
      setTitle('');
      setSubtitle('');
      onNotify(`Module created — R2 snapshot bumped to v${res.version}`);
      await onRefresh();
    } catch (err) {
      onNotify(err instanceof Error ? err.message : 'Failed to create module');
    } finally {
      setBusy(false);
    }
  };

  const toggleHide = async (mod: CampusModule) => {
    setBusy(true);
    try {
      const res = await api.updateModule(mod.id, { isHidden: !mod.isHidden });
      onNotify(`${mod.title} ${!mod.isHidden ? 'hidden' : 'published'} (v${res.version})`);
      await onRefresh();
    } finally {
      setBusy(false);
    }
  };

  const toggleMode = async (mod: CampusModule) => {
    setBusy(true);
    try {
      const nextMode: AppMode = mod.mode === 'day' ? 'night' : 'day';
      const res = await api.updateModule(mod.id, { mode: nextMode });
      onNotify(`${mod.title} switched to ${nextMode.toUpperCase()} mode (v${res.version})`);
      await onRefresh();
    } finally {
      setBusy(false);
    }
  };

  const moveOrder = async (index: number, delta: -1 | 1) => {
    const target = index + delta;
    if (target < 0 || target >= modules.length) return;
    const copy = [...modules];
    const [moved] = copy.splice(index, 1);
    copy.splice(target, 0, moved);
    setBusy(true);
    try {
      const res = await api.reorderModules(copy.map((m) => m.id));
      onNotify(`Module order updated (v${res.version})`);
      await onRefresh();
    } finally {
      setBusy(false);
    }
  };

  const handleDelete = async (mod: CampusModule) => {
    if (!confirm(`Delete module "${mod.title}"?`)) return;
    setBusy(true);
    try {
      const res = await api.deleteModule(mod.id);
      onNotify(`Deleted "${mod.title}" (v${res.version})`);
      await onRefresh();
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="space-y-6">
      <form
        onSubmit={handleCreate}
        className="rounded-2xl border border-zinc-800 bg-zinc-900/70 p-5 space-y-4"
      >
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-lg font-semibold text-white">No-Code Module Builder</h2>
            <p className="text-xs text-zinc-400">
              Publish or reorder campus modules instantly without releasing a mobile update.
            </p>
          </div>
          <span className="rounded-full bg-emerald-500/10 px-3 py-1 text-xs font-medium text-emerald-400 border border-emerald-500/20">
            Auto-publishes to Cloudflare R2
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
          <input
            required
            placeholder="Module ID (e.g. shuttle_tracker)"
            value={id}
            onChange={(e) => setId(e.target.value)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white focus:border-indigo-500 focus:outline-none"
          />
          <input
            required
            placeholder="Display Title (e.g. Campus Shuttle)"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white focus:border-indigo-500 focus:outline-none"
          />
          <input
            required
            placeholder="Short Subtitle"
            value={subtitle}
            onChange={(e) => setSubtitle(e.target.value)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white focus:border-indigo-500 focus:outline-none"
          />
        </div>

        <div className="flex flex-wrap items-center gap-3">
          <select
            value={mode}
            onChange={(e) => setMode(e.target.value as AppMode)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
          >
            <option value="day">Standard Day Mode</option>
            <option value="night">Incognito Night Mode</option>
          </select>

          <select
            value={iconKey}
            onChange={(e) => setIconKey(e.target.value)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
          >
            {ICON_KEYS.map((k) => (
              <option key={k} value={k}>
                icon: {k}
              </option>
            ))}
          </select>

          <label className="flex items-center gap-2 rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-1.5 text-sm">
            <span className="text-zinc-400">Accent</span>
            <input
              type="color"
              value={accentColor}
              onChange={(e) => setAccentColor(e.target.value)}
              className="h-6 w-8 cursor-pointer bg-transparent border-0"
            />
          </label>

          <label className="flex items-center gap-2 rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm cursor-pointer">
            <input
              type="checkbox"
              checked={allowUserPosts}
              onChange={(e) => setAllowUserPosts(e.target.checked)}
              className="accent-indigo-500"
            />
            <span className="text-zinc-200">Allow User Posts</span>
          </label>

          <button
            type="submit"
            disabled={busy}
            className="ml-auto inline-flex items-center gap-2 rounded-xl bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-500 disabled:opacity-50"
          >
            <Plus className="h-4 w-4" /> Create Module
          </button>
        </div>
      </form>

      <div className="rounded-2xl border border-zinc-800 bg-zinc-900/50 overflow-hidden">
        <div className="px-5 py-3 border-b border-zinc-800 flex items-center justify-between">
          <span className="text-sm font-medium text-zinc-200">
            Active & Hidden Modules ({modules.length})
          </span>
          <span className="text-xs text-zinc-500">
            Only cab_share, sell_stuff, and anon_tea accept student writes at edge
          </span>
        </div>
        <div className="divide-y divide-zinc-800/80">
          {modules.map((mod, idx) => (
            <div
              key={mod.id}
              className={`flex flex-wrap items-center gap-3 px-5 py-3.5 ${
                mod.isHidden ? 'opacity-55 bg-zinc-950/60' : ''
              }`}
            >
              <div
                className="h-9 w-9 rounded-xl flex items-center justify-center text-xs font-bold border border-white/10"
                style={{ backgroundColor: `${mod.accentColor}22`, color: mod.accentColor }}
              >
                {mod.order}
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex items-center gap-2 flex-wrap">
                  <span className="font-medium text-white">{mod.title}</span>
                  <code className="text-[11px] rounded bg-zinc-800 px-1.5 py-0.5 text-zinc-300">
                    {mod.id}
                  </code>
                  <button
                    onClick={() => toggleMode(mod)}
                    className={`rounded-full px-2 py-0.5 text-[11px] font-medium border ${
                      mod.mode === 'night'
                        ? 'bg-fuchsia-500/15 text-fuchsia-300 border-fuchsia-500/30'
                        : 'bg-sky-500/15 text-sky-300 border-sky-500/30'
                    }`}
                  >
                    {mod.mode === 'night' ? '🌙 Night' : '☀️ Day'}
                  </button>
                  {mod.allowUserPosts ? (
                    <span className="inline-flex items-center gap-1 rounded-full bg-amber-500/10 px-2 py-0.5 text-[11px] text-amber-300 border border-amber-500/20">
                      <Unlock className="h-3 w-3" /> Student Writable
                    </span>
                  ) : (
                    <span className="inline-flex items-center gap-1 rounded-full bg-emerald-500/10 px-2 py-0.5 text-[11px] text-emerald-300 border border-emerald-500/20">
                      <ShieldCheck className="h-3 w-3" /> Verified Curated
                    </span>
                  )}
                </div>
                <p className="text-xs text-zinc-400 truncate">{mod.subtitle}</p>
              </div>

              <div className="flex items-center gap-1.5">
                <button
                  disabled={busy || idx === 0}
                  onClick={() => moveOrder(idx, -1)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-zinc-300 hover:bg-zinc-800 disabled:opacity-30"
                  title="Move Up"
                >
                  <ArrowUp className="h-4 w-4" />
                </button>
                <button
                  disabled={busy || idx === modules.length - 1}
                  onClick={() => moveOrder(idx, 1)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-zinc-300 hover:bg-zinc-800 disabled:opacity-30"
                  title="Move Down"
                >
                  <ArrowDown className="h-4 w-4" />
                </button>
                <button
                  disabled={busy}
                  onClick={() => toggleHide(mod)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-zinc-300 hover:bg-zinc-800"
                  title={mod.isHidden ? 'Show Module' : 'Hide Module'}
                >
                  {mod.isHidden ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
                <button
                  disabled={busy || ['cab_share', 'sell_stuff', 'anon_tea'].includes(mod.id)}
                  onClick={() => handleDelete(mod)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-rose-400 hover:bg-rose-950/50 disabled:opacity-30"
                  title="Delete Module"
                >
                  {['cab_share', 'sell_stuff', 'anon_tea'].includes(mod.id) ? (
                    <Lock className="h-4 w-4" />
                  ) : (
                    <Trash2 className="h-4 w-4" />
                  )}
                </button>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};

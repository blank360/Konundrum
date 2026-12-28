import React, { useMemo, useState } from 'react';
import { Pin, PinOff, Plus, Trash2 } from 'lucide-react';
import type { AdminApiClient } from '../lib/api';
import type { CampusModule, ModuleItem } from '../types';

interface Props {
  api: AdminApiClient;
  modules: CampusModule[];
  items: ModuleItem[];
  onRefresh: () => Promise<void>;
  onNotify: (msg: string) => void;
}

export const ListingsManager: React.FC<Props> = ({
  api,
  modules,
  items,
  onRefresh,
  onNotify,
}) => {
  const [selectedModule, setSelectedModule] = useState<string>(modules[0]?.id || 'medical_shops');
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [location, setLocation] = useState('');
  const [priceLabel, setPriceLabel] = useState('');
  const [contactInfo, setContactInfo] = useState('');
  const [tagsRaw, setTagsRaw] = useState('');
  const [isPinned, setIsPinned] = useState(false);
  const [busy, setBusy] = useState(false);

  const filteredItems = useMemo(
    () => items.filter((i) => selectedModule === 'ALL' || i.moduleId === selectedModule),
    [items, selectedModule],
  );

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (selectedModule === 'ALL') return;
    setBusy(true);
    try {
      const res = await api.createItem({
        moduleId: selectedModule,
        title: title.trim(),
        description: description.trim(),
        subtitle: subtitle.trim() || undefined,
        location: location.trim() || undefined,
        priceLabel: priceLabel.trim() || undefined,
        contactInfo: contactInfo.trim() || undefined,
        tags: tagsRaw
          .split(',')
          .map((t) => t.trim())
          .filter(Boolean),
        isPinned,
      });
      setTitle('');
      setDescription('');
      setSubtitle('');
      setLocation('');
      setPriceLabel('');
      setContactInfo('');
      setTagsRaw('');
      setIsPinned(false);
      onNotify(`Curated listing added — snapshot v${res.version}`);
      await onRefresh();
    } catch (err) {
      onNotify(err instanceof Error ? err.message : 'Failed to create listing');
    } finally {
      setBusy(false);
    }
  };

  const togglePin = async (item: ModuleItem) => {
    setBusy(true);
    try {
      const res = await api.updateItem(item.id, { isPinned: !item.isPinned });
      onNotify(`${!item.isPinned ? 'Pinned' : 'Unpinned'} "${item.title}" (v${res.version})`);
      await onRefresh();
    } finally {
      setBusy(false);
    }
  };

  const handleDelete = async (item: ModuleItem) => {
    setBusy(true);
    try {
      const res = await api.deleteItem(item.id);
      onNotify(`Removed "${item.title}" (v${res.version})`);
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
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h2 className="text-lg font-semibold text-white">Content & Listings Manager</h2>
            <p className="text-xs text-zinc-400">
              Add verified listings to any Day or Night module; triggers instant R2 snapshot rebuild.
            </p>
          </div>
          <select
            value={selectedModule}
            onChange={(e) => setSelectedModule(e.target.value)}
            className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
          >
            <option value="ALL">All Modules (Filter Only)</option>
            {modules
              .filter((m) => m.id !== 'anon_tea')
              .map((m) => (
                <option key={m.id} value={m.id}>
                  {m.mode === 'night' ? '🌙 ' : '☀️ '}
                  {m.title}
                </option>
              ))}
          </select>
        </div>

        {selectedModule !== 'ALL' && (
          <>
            <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
              <input
                required
                placeholder="Listing Title"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
              <input
                placeholder="Subtitle / Timing (e.g. Open 24x7)"
                value={subtitle}
                onChange={(e) => setSubtitle(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
            </div>

            <textarea
              required
              rows={2}
              placeholder="Detailed description..."
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
            />

            <div className="grid grid-cols-1 md:grid-cols-4 gap-3">
              <input
                placeholder="Location"
                value={location}
                onChange={(e) => setLocation(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
              <input
                placeholder="Badge / Price (e.g. ₹200 / Free)"
                value={priceLabel}
                onChange={(e) => setPriceLabel(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
              <input
                placeholder="Contact (Phone / TG)"
                value={contactInfo}
                onChange={(e) => setContactInfo(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
              <input
                placeholder="Tags (comma-separated)"
                value={tagsRaw}
                onChange={(e) => setTagsRaw(e.target.value)}
                className="rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
              />
            </div>

            <div className="flex items-center justify-between">
              <label className="flex items-center gap-2 text-sm text-zinc-300 cursor-pointer">
                <input
                  type="checkbox"
                  checked={isPinned}
                  onChange={(e) => setIsPinned(e.target.checked)}
                  className="accent-indigo-500"
                />
                Pin to top of module feed
              </label>

              <button
                type="submit"
                disabled={busy}
                className="inline-flex items-center gap-2 rounded-xl bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-500 disabled:opacity-50"
              >
                <Plus className="h-4 w-4" /> Publish Curated Entry
              </button>
            </div>
          </>
        )}
      </form>

      <div className="rounded-2xl border border-zinc-800 bg-zinc-900/50 divide-y divide-zinc-800">
        {filteredItems.length === 0 ? (
          <div className="p-8 text-center text-sm text-zinc-500">No entries in this module yet.</div>
        ) : (
          filteredItems.map((item) => (
            <div key={item.id} className="p-4 flex items-start justify-between gap-4">
              <div className="space-y-1">
                <div className="flex items-center gap-2 flex-wrap">
                  <span className="font-medium text-white">{item.title}</span>
                  <code className="text-[11px] rounded bg-zinc-800 px-1.5 py-0.5 text-zinc-400">
                    {item.moduleId}
                  </code>
                  {item.isPinned && (
                    <span className="rounded-full bg-indigo-500/15 border border-indigo-500/30 px-2 py-0.5 text-[11px] text-indigo-300">
                      Pinned
                    </span>
                  )}
                  {item.isCurated ? (
                    <span className="rounded-full bg-emerald-500/10 px-2 py-0.5 text-[11px] text-emerald-300">
                      Curated
                    </span>
                  ) : (
                    <span className="rounded-full bg-amber-500/10 px-2 py-0.5 text-[11px] text-amber-300">
                      Student Post
                    </span>
                  )}
                </div>
                <p className="text-xs text-zinc-400">{item.description}</p>
                <div className="flex flex-wrap gap-2 text-[11px] text-zinc-500">
                  {item.location && <span>📍 {item.location}</span>}
                  {item.priceLabel && <span>🏷️ {item.priceLabel}</span>}
                  {item.contactInfo && <span>📞 {item.contactInfo}</span>}
                </div>
              </div>

              <div className="flex items-center gap-1.5 shrink-0">
                <button
                  disabled={busy}
                  onClick={() => togglePin(item)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-zinc-300 hover:bg-zinc-800"
                  title={item.isPinned ? 'Unpin' : 'Pin'}
                >
                  {item.isPinned ? <PinOff className="h-4 w-4" /> : <Pin className="h-4 w-4" />}
                </button>
                <button
                  disabled={busy}
                  onClick={() => handleDelete(item)}
                  className="rounded-lg border border-zinc-700 p-1.5 text-rose-400 hover:bg-rose-950/50"
                  title="Delete Entry"
                >
                  <Trash2 className="h-4 w-4" />
                </button>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};

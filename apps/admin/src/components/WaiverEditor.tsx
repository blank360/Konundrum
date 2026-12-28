import React, { useState } from 'react';
import { Save, ShieldAlert } from 'lucide-react';
import type { AdminApiClient } from '../lib/api';
import type { WaiverConfig } from '../types';

interface Props {
  api: AdminApiClient;
  waiver: WaiverConfig;
  onRefresh: () => Promise<void>;
  onNotify: (msg: string) => void;
}

export const WaiverEditor: React.FC<Props> = ({ api, waiver, onRefresh, onNotify }) => {
  const [title, setTitle] = useState(waiver.title);
  const [subtitle, setSubtitle] = useState(waiver.subtitle);
  const [body, setBody] = useState(waiver.body);
  const [acceptButtonLabel, setAcceptButtonLabel] = useState(waiver.acceptButtonLabel);
  const [busy, setBusy] = useState(false);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    try {
      const res = await api.updateWaiver({ title, subtitle, body, acceptButtonLabel });
      onNotify(`Night Mode waiver updated (waiver v${res.waiver.version}, snapshot v${res.version})`);
      await onRefresh();
    } catch (err) {
      onNotify(err instanceof Error ? err.message : 'Failed to update waiver');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
      <form
        onSubmit={handleSave}
        className="rounded-2xl border border-zinc-800 bg-zinc-900/70 p-5 space-y-4"
      >
        <div>
          <h2 className="text-lg font-semibold text-white">Night Mode Legal Waiver Editor</h2>
          <p className="text-xs text-zinc-400">
            Live-updates the mandatory Self-Risk & Zero-Liability modal synced via R2 snapshot.
          </p>
        </div>

        <div className="space-y-3">
          <div>
            <label className="block text-xs font-medium text-zinc-400 mb-1">Modal Title</label>
            <input
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-zinc-400 mb-1">Subtitle</label>
            <input
              required
              value={subtitle}
              onChange={(e) => setSubtitle(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-zinc-400 mb-1">
              Terms & Zero-Liability Clauses
            </label>
            <textarea
              required
              rows={11}
              value={body}
              onChange={(e) => setBody(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-zinc-100 leading-relaxed"
            />
          </div>

          <div>
            <label className="block text-xs font-medium text-zinc-400 mb-1">Accept CTA Label</label>
            <input
              required
              value={acceptButtonLabel}
              onChange={(e) => setAcceptButtonLabel(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3 py-2 text-sm text-white"
            />
          </div>
        </div>

        <button
          type="submit"
          disabled={busy}
          className="inline-flex items-center gap-2 rounded-xl bg-fuchsia-600 px-4 py-2 text-sm font-medium text-white hover:bg-fuchsia-500 disabled:opacity-50"
        >
          <Save className="h-4 w-4" /> Save & Publish Waiver
        </button>
      </form>

      <div className="rounded-2xl border border-fuchsia-500/30 bg-[#09090B] p-6 space-y-4 self-start">
        <div className="flex items-center gap-2 text-fuchsia-400 text-xs font-semibold uppercase tracking-wider">
          <ShieldAlert className="h-4 w-4" /> Mobile Night-Lock Preview (v{waiver.version})
        </div>
        <h3 className="text-lg font-bold text-white">{title}</h3>
        <p className="text-xs text-zinc-400">{subtitle}</p>
        <div className="rounded-xl border border-zinc-800 bg-zinc-900/70 p-4 text-xs text-zinc-300 whitespace-pre-wrap leading-relaxed max-h-80 overflow-y-auto">
          {body}
        </div>
        <div className="pt-2 flex gap-3">
          <div className="flex-1 rounded-xl border border-zinc-700 py-2.5 text-center text-xs text-zinc-400">
            Stay in Day Mode
          </div>
          <div className="flex-1 rounded-xl bg-fuchsia-600 py-2.5 text-center text-xs font-semibold text-white">
            {acceptButtonLabel}
          </div>
        </div>
      </div>
    </div>
  );
};

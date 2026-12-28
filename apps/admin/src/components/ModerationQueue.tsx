import React, { useState } from 'react';
import { AlertTriangle, CheckCircle2, ShieldAlert, Trash2 } from 'lucide-react';
import type { AdminApiClient } from '../lib/api';
import type { ModerationQueueItem } from '../types';

interface Props {
  api: AdminApiClient;
  queue: ModerationQueueItem[];
  onRefresh: () => Promise<void>;
  onNotify: (msg: string) => void;
}

export const ModerationQueue: React.FC<Props> = ({ api, queue, onRefresh, onNotify }) => {
  const [busyId, setBusyId] = useState<string | null>(null);

  const handleApprove = async (item: ModerationQueueItem) => {
    setBusyId(item.targetId);
    try {
      const res = await api.approveModeration(item.targetType, item.targetId);
      onNotify(`Approved & restored "${item.title}" to public R2 snapshot v${res.version}`);
      await onRefresh();
    } finally {
      setBusyId(null);
    }
  };

  const handleDelete = async (item: ModerationQueueItem) => {
    setBusyId(item.targetId);
    try {
      const res = await api.deleteModeration(item.targetType, item.targetId);
      onNotify(`Deleted flagged post "${item.title}" — snapshot v${res.version}`);
      await onRefresh();
    } finally {
      setBusyId(null);
    }
  };

  return (
    <div className="space-y-4">
      <div className="rounded-2xl border border-zinc-800 bg-zinc-900/70 p-5 flex items-center justify-between">
        <div>
          <h2 className="text-lg font-semibold text-white">UGC Moderation Queue (Play Store 24h SLA)</h2>
          <p className="text-xs text-zinc-400">
            Posts reaching 3 unique reports are auto-hidden at the Cloudflare edge and queued here.
          </p>
        </div>
        <span className="rounded-full bg-rose-500/10 border border-rose-500/20 px-3 py-1 text-xs font-medium text-rose-300">
          {queue.length} Flagged Item{queue.length === 1 ? '' : 's'}
        </span>
      </div>

      {queue.length === 0 ? (
        <div className="rounded-2xl border border-zinc-800 bg-zinc-900/40 p-12 text-center space-y-2">
          <CheckCircle2 className="h-8 w-8 text-emerald-400 mx-auto" />
          <p className="text-sm font-medium text-zinc-200">Moderation Queue Clear</p>
          <p className="text-xs text-zinc-500">
            No pending reports from Anonymous Tea, Cab Share, or Marketplace.
          </p>
        </div>
      ) : (
        <div className="space-y-3">
          {queue.map((q) => (
            <div
              key={q.targetId}
              className="rounded-2xl border border-zinc-800 bg-zinc-900/70 p-5 space-y-3"
            >
              <div className="flex items-start justify-between gap-4">
                <div className="space-y-1">
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className="inline-flex items-center gap-1 rounded-full bg-rose-500/15 px-2.5 py-0.5 text-xs font-medium text-rose-300 border border-rose-500/30">
                      <AlertTriangle className="h-3.5 w-3.5" /> {q.reportCount} Reports
                    </span>
                    <span className="rounded-full bg-zinc-800 px-2.5 py-0.5 text-xs text-zinc-300">
                      {q.moduleId}
                    </span>
                    {q.status === 'hidden_pending_review' && (
                      <span className="inline-flex items-center gap-1 rounded-full bg-amber-500/15 px-2.5 py-0.5 text-xs text-amber-300 border border-amber-500/30">
                        <ShieldAlert className="h-3.5 w-3.5" /> Auto-Hidden from Public Feed
                      </span>
                    )}
                  </div>
                  <h3 className="text-sm font-semibold text-white pt-1">{q.title}</h3>
                  <p className="text-sm text-zinc-300">{q.body}</p>
                </div>

                <div className="flex items-center gap-2 shrink-0">
                  <button
                    disabled={busyId === q.targetId}
                    onClick={() => handleApprove(q)}
                    className="inline-flex items-center gap-1.5 rounded-xl bg-emerald-600 px-3 py-2 text-xs font-medium text-white hover:bg-emerald-500 disabled:opacity-50"
                  >
                    <CheckCircle2 className="h-4 w-4" /> Approve
                  </button>
                  <button
                    disabled={busyId === q.targetId}
                    onClick={() => handleDelete(q)}
                    className="inline-flex items-center gap-1.5 rounded-xl bg-rose-600 px-3 py-2 text-xs font-medium text-white hover:bg-rose-500 disabled:opacity-50"
                  >
                    <Trash2 className="h-4 w-4" /> Delete
                  </button>
                </div>
              </div>

              {q.reports.length > 0 && (
                <div className="rounded-xl bg-zinc-950/70 border border-zinc-800 p-3 space-y-1">
                  <span className="text-[11px] uppercase tracking-wider text-zinc-500">
                    Reporter Reasons
                  </span>
                  <ul className="list-disc list-inside text-xs text-zinc-300 space-y-0.5">
                    {q.reports.map((r) => (
                      <li key={r.id}>{r.reason}</li>
                    ))}
                  </ul>
                </div>
              )}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

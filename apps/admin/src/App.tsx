import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { onAuthStateChanged, signInWithEmailAndPassword, signOut, type User } from 'firebase/auth';
import {
  FileText,
  Layers,
  ListChecks,
  LogOut,
  RefreshCw,
  ShieldAlert,
  Sparkles,
} from 'lucide-react';
import { ListingsManager } from './components/ListingsManager';
import { ModerationQueue } from './components/ModerationQueue';
import { ModuleBuilder } from './components/ModuleBuilder';
import { WaiverEditor } from './components/WaiverEditor';
import { AdminApiClient } from './lib/api';
import { auth, isFirebaseConfigured } from './lib/firebase';
import type { AdminBootstrapPayload } from './types';

type Tab = 'modules' | 'listings' | 'moderation' | 'waiver';

export function App() {
  const [user, setUser] = useState<User | null>(null);
  const [devSession, setDevSession] = useState(false);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authError, setAuthError] = useState('');

  const [tab, setTab] = useState<Tab>('modules');
  const [data, setData] = useState<AdminBootstrapPayload | null>(null);
  const [loading, setLoading] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  useEffect(() => {
    if (!auth) return;
    return onAuthStateChanged(auth, (u) => setUser(u));
  }, []);

  const api = useMemo(
    () =>
      new AdminApiClient(async () => {
        if (devSession) return 'dev-admin-token';
        if (user) return user.getIdToken();
        throw new Error('Not authenticated');
      }),
    [devSession, user],
  );

  const notify = useCallback((msg: string) => {
    setToast(msg);
    setTimeout(() => setToast(null), 4000);
  }, []);

  const refresh = useCallback(async () => {
    if (!user && !devSession) return;
    setLoading(true);
    try {
      const payload = await api.getBootstrap();
      setData(payload);
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Failed to load admin data');
    } finally {
      setLoading(false);
    }
  }, [api, devSession, notify, user]);

  useEffect(() => {
    if (user || devSession) {
      void refresh();
    }
  }, [user, devSession, refresh]);

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    setAuthError('');
    if (!auth) {
      setAuthError('Firebase env vars are not configured. Use Local Dev Bypass below.');
      return;
    }
    try {
      await signInWithEmailAndPassword(auth, email.trim(), password);
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : 'Sign-in failed');
    }
  };

  const handleLogout = async () => {
    if (auth && user) await signOut(auth);
    setDevSession(false);
    setData(null);
  };

  const handleManualRebuild = async () => {
    const res = await api.rebuildSnapshot();
    notify(`R2 Snapshot rebuilt manually: v${res.version}`);
    await refresh();
  };

  if (!user && !devSession) {
    return (
      <div className="min-h-screen bg-[#09090B] flex items-center justify-center p-4">
        <div className="w-full max-w-md rounded-2xl border border-zinc-800 bg-zinc-900/80 p-7 space-y-6">
          <div className="space-y-1">
            <div className="inline-flex items-center gap-2 rounded-full bg-indigo-500/10 border border-indigo-500/20 px-3 py-1 text-xs font-medium text-indigo-300">
              <Sparkles className="h-3.5 w-3.5" /> Konundrum Edge CMS
            </div>
            <h1 className="text-2xl font-bold text-white pt-2">Admin Portal Sign In</h1>
            <p className="text-xs text-zinc-400">
              Firebase Email/Password Auth + Cloudflare Worker Admin JWT verification.
            </p>
          </div>

          <form onSubmit={handleLogin} className="space-y-3">
            <input
              type="email"
              required
              placeholder="admin@unipulse.edu"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3.5 py-2.5 text-sm text-white"
            />
            <input
              type="password"
              required
              placeholder="Password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full rounded-xl border border-zinc-700 bg-zinc-950 px-3.5 py-2.5 text-sm text-white"
            />
            {authError && <p className="text-xs text-rose-400">{authError}</p>}
            <button
              type="submit"
              disabled={!isFirebaseConfigured}
              className="w-full rounded-xl bg-indigo-600 py-2.5 text-sm font-semibold text-white hover:bg-indigo-500 disabled:opacity-40"
            >
              Sign In with Firebase
            </button>
          </form>

          {import.meta.env.VITE_ENABLE_DEV_LOGIN !== 'false' && (
            <div className="pt-3 border-t border-zinc-800 space-y-2">
              <button
                type="button"
                onClick={() => setDevSession(true)}
                className="w-full rounded-xl border border-zinc-700 bg-zinc-950 py-2.5 text-xs font-medium text-zinc-300 hover:bg-zinc-800"
              >
                Enter Local Dev Admin Mode (wrangler dev)
              </button>
            </div>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-[#09090B] text-zinc-100 flex flex-col md:flex-row">
      <aside className="w-full md:w-64 border-b md:border-b-0 md:border-r border-zinc-800 bg-zinc-950 p-4 flex flex-col justify-between">
        <div className="space-y-6">
          <div className="px-2">
            <div className="text-lg font-bold tracking-tight text-white">Konundrum CMS</div>
            <div className="text-xs text-zinc-500">Cloudflare R2 + Firestore Control</div>
          </div>

          <nav className="space-y-1">
            {(
              [
                ['modules', 'Module Builder', Layers],
                ['listings', 'Listings Manager', ListChecks],
                ['moderation', 'Moderation Queue', ShieldAlert],
                ['waiver', 'Night Waiver', FileText],
              ] as const
            ).map(([key, label, Icon]) => (
              <button
                key={key}
                onClick={() => setTab(key)}
                className={`w-full flex items-center justify-between rounded-xl px-3 py-2.5 text-sm font-medium transition ${
                  tab === key
                    ? 'bg-indigo-600 text-white'
                    : 'text-zinc-400 hover:bg-zinc-900 hover:text-zinc-200'
                }`}
              >
                <span className="flex items-center gap-2.5">
                  <Icon className="h-4 w-4" />
                  {label}
                </span>
                {key === 'moderation' && (data?.moderationQueue.length ?? 0) > 0 && (
                  <span className="rounded-full bg-rose-500 px-2 py-0.5 text-[10px] font-bold text-white">
                    {data?.moderationQueue.length}
                  </span>
                )}
              </button>
            ))}
          </nav>
        </div>

        <button
          onClick={handleLogout}
          className="mt-6 flex items-center gap-2 rounded-xl border border-zinc-800 px-3 py-2 text-xs text-zinc-400 hover:bg-zinc-900 hover:text-white"
        >
          <LogOut className="h-4 w-4" /> Sign Out
        </button>
      </aside>

      <main className="flex-1 p-5 md:p-8 max-w-6xl w-full mx-auto space-y-6">
        <header className="flex flex-wrap items-center justify-between gap-3 border-b border-zinc-800 pb-4">
          <div>
            <h1 className="text-xl font-bold text-white capitalize">
              {tab === 'modules' && 'No-Code Module Builder'}
              {tab === 'listings' && 'Content & Listings Manager'}
              {tab === 'moderation' && 'UGC Moderation Queue'}
              {tab === 'waiver' && 'Night Mode Waiver Config'}
            </h1>
            <p className="text-xs text-zinc-400">
              Live Edge Snapshot Version:{' '}
              <span className="font-mono text-emerald-400">v{data?.metaVersion ?? 0}</span>
            </p>
          </div>

          <div className="flex items-center gap-2">
            <button
              onClick={() => void refresh()}
              disabled={loading}
              className="inline-flex items-center gap-1.5 rounded-xl border border-zinc-700 px-3 py-2 text-xs text-zinc-300 hover:bg-zinc-900"
            >
              <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} /> Refresh
            </button>
            <button
              onClick={() => void handleManualRebuild()}
              className="inline-flex items-center gap-1.5 rounded-xl bg-zinc-800 px-3 py-2 text-xs font-medium text-white hover:bg-zinc-700"
            >
              Rebuild R2 Snapshot
            </button>
          </div>
        </header>

        {toast && (
          <div className="rounded-xl border border-emerald-500/30 bg-emerald-500/10 px-4 py-2.5 text-xs text-emerald-300">
            {toast}
          </div>
        )}

        {!data ? (
          <div className="py-16 text-center text-sm text-zinc-500">
            Connecting to Cloudflare Worker API...
          </div>
        ) : (
          <>
            {tab === 'modules' && (
              <ModuleBuilder
                api={api}
                modules={data.modules}
                onRefresh={refresh}
                onNotify={notify}
              />
            )}
            {tab === 'listings' && (
              <ListingsManager
                api={api}
                modules={data.modules}
                items={data.items}
                onRefresh={refresh}
                onNotify={notify}
              />
            )}
            {tab === 'moderation' && (
              <ModerationQueue
                api={api}
                queue={data.moderationQueue}
                onRefresh={refresh}
                onNotify={notify}
              />
            )}
            {tab === 'waiver' && (
              <WaiverEditor
                api={api}
                waiver={data.waiver}
                onRefresh={refresh}
                onNotify={notify}
              />
            )}
          </>
        )}
      </main>
    </div>
  );
}

export default App;

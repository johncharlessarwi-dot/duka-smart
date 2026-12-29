'use client';

import { useEffect, useState } from 'react';
import { Download, ListChecks, Printer, Search, X } from 'lucide-react';

const tasks = [
  'Thibitisha taarifa za akaunti',
  'Andaa jina la biashara',
  'Panga bidhaa za kuanza nazo',
  'Weka mawasiliano ya wateja',
  'Kagua taarifa za usalama'
];

export function DashboardWorkspaceTools({ query, setQuery }: { query: string; setQuery: (value: string) => void }) {
  const [done, setDone] = useState<string[]>([]);
  const [compact, setCompact] = useState(false);
  const [showChecklist, setShowChecklist] = useState(true);

  useEffect(() => {
    try {
      const saved = window.localStorage.getItem('duka-smart-setup-checklist');
      if (saved) { const parsed: unknown = JSON.parse(saved); if (Array.isArray(parsed) && parsed.every((item) => typeof item === 'string')) setDone(parsed); }
      setCompact(window.localStorage.getItem('duka-smart-compact') === 'true');
    } catch { /* Keep the workspace usable when storage is blocked. */ }
  }, []);

  function toggleTask(task: string) {
    setDone((previous) => {
      const next = previous.includes(task) ? previous.filter((item) => item !== task) : [...previous, task];
      try { window.localStorage.setItem('duka-smart-setup-checklist', JSON.stringify(next)); } catch { /* Optional preference. */ }
      return next;
    });
  }

  function toggleCompact() {
    setCompact((value) => {
      try { window.localStorage.setItem('duka-smart-compact', String(!value)); } catch { /* Optional preference. */ }
      return !value;
    });
  }

  function exportSetup() {
    const payload = { product: 'DukaSmart', exportedAt: new Date().toISOString(), completedSetupTasks: done, pendingSetupTasks: tasks.filter((task) => !done.includes(task)) };
    const url = URL.createObjectURL(new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' }));
    const anchor = document.createElement('a');
    anchor.href = url;
    anchor.download = 'duka-smart-setup-progress.json';
    anchor.click();
    URL.revokeObjectURL(url);
  }

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === '/' && !['INPUT', 'TEXTAREA'].includes((event.target as HTMLElement | null)?.tagName ?? '')) {
        event.preventDefault();
        document.getElementById('duka-module-search')?.focus();
      }
      if (event.key === 'Escape') setQuery('');
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [setQuery]);

  return <section className="mt-5 grid gap-3 lg:grid-cols-[1.4fr_1fr]">
    <article className="rounded-2xl border border-emerald-100 bg-white p-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><p className="text-xs font-black uppercase tracking-wider text-emerald-700">Maandalizi ya biashara</p><h2 className="mt-1 text-lg font-black">Checklist ya kuanza</h2></div>
        <button type="button" onClick={() => setShowChecklist((value) => !value)} className="min-h-10 rounded-lg border border-slate-200 px-3 text-sm font-bold">{showChecklist ? 'Ficha' : 'Onyesha'}</button>
      </div>
      <div className="mt-3 h-2 overflow-hidden rounded-full bg-slate-100" role="progressbar" aria-valuemin={0} aria-valuemax={tasks.length} aria-valuenow={done.length} aria-label="Setup progress"><div className="h-full rounded-full bg-emerald-600 transition-all" style={{ width: (done.length / tasks.length * 100) + '%' }}/></div>
      <p className="mt-2 text-xs text-slate-500">{done.length} kati ya {tasks.length} hatua zimekamilika</p>
      {showChecklist && <ul className={compact ? "mt-3 grid gap-1" : "mt-3 grid gap-2 sm:grid-cols-2"}>{tasks.map((task) => <li key={task}><label className="flex min-h-10 cursor-pointer items-center gap-2 rounded-lg bg-slate-50 px-3 text-sm"><input type="checkbox" checked={done.includes(task)} onChange={() => toggleTask(task)} className="size-4 accent-emerald-700"/><span className={done.includes(task) ? 'text-slate-400 line-through' : 'text-slate-700'}>{task}</span></label></li>)}</ul>}
    </article>
    <article className="rounded-2xl border border-slate-200 bg-white p-5">
      <p className="text-xs font-black uppercase tracking-wider text-emerald-700">Njia za mkato</p><h2 className="mt-1 text-lg font-black">Zana za dashboard</h2>
      <div className="mt-3 grid gap-2">
        <button type="button" onClick={() => document.getElementById('duka-module-search')?.focus()} className="flex min-h-10 items-center gap-2 rounded-lg border border-slate-200 px-3 text-left text-sm font-semibold"><Search size={16}/> Tafuta moduli <kbd className="ml-auto rounded bg-slate-100 px-2 py-1 text-xs">/</kbd></button>
        <button type="button" onClick={() => setQuery('')} className="flex min-h-10 items-center gap-2 rounded-lg border border-slate-200 px-3 text-left text-sm font-semibold"><X size={16}/> Ondoa utafutaji</button>
        <button type="button" onClick={toggleCompact} className="flex min-h-10 items-center gap-2 rounded-lg border border-slate-200 px-3 text-left text-sm font-semibold"><ListChecks size={16}/> {compact ? 'Rudisha mwonekano wa kawaida' : 'Tumia mwonekano mfupi'}</button>
        <button type="button" onClick={exportSetup} className="flex min-h-10 items-center gap-2 rounded-lg border border-slate-200 px-3 text-left text-sm font-semibold"><Download size={16}/> Pakua maendeleo ya maandalizi</button>
        <button type="button" onClick={() => window.print()} className="flex min-h-10 items-center gap-2 rounded-lg border border-slate-200 px-3 text-left text-sm font-semibold"><Printer size={16}/> Chapisha dashboard</button>
      </div>
      <p className="mt-3 text-xs leading-5 text-slate-500">Maendeleo ya checklist na mwonekano huhifadhiwa kwenye kifaa hiki pekee. Hakuna taarifa za biashara zinazotumwa kwenye seva.</p>
    </article>
    <style jsx>{`.duka-compact{} `}</style>
  </section>;
}

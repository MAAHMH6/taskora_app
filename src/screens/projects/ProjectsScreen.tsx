import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { PlusIcon, SearchIcon } from '../../components/Icons';
import { BottomSheet, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

const PROJECT_COLORS = ['#C5F45B', '#fb923c', '#38bdf8', '#a78bfa', '#4ade80', '#fb7185'];

export const ProjectsScreen: React.FC = () => {
  const { projects, tasks, createProject } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'active' | 'all' | 'archived'>('active');
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [newOpen, setNewOpen] = useState(false);
  const [name, setName] = useState('');
  const [desc, setDesc] = useState('');
  const [targetDate, setTargetDate] = useState('');
  const [color, setColor] = useState('#C5F45B');

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return projects.filter((p) => {
      if (tab === 'active' && p.status !== 'active') return false;
      if (tab === 'archived' && p.status !== 'archived') return false;
      if (q && !p.name.toLowerCase().includes(q)) return false;
      return true;
    });
  }, [projects, tab, query]);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    try {
      await createProject({ name: name.trim(), description: desc.trim(), color, target_date: targetDate || null });
      setName('');
      setDesc('');
      setTargetDate('');
      setNewOpen(false);
      showToast('Project created', 'ok');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to create project', 'er');
    }
  };

  const now = new Date();

  return (
    <AppShell tab="more">
      <div className="top">
        <h1>Projects</h1>
        <button type="button" className="ib" aria-label="Search" onClick={() => setSearchOpen((v) => !v)}>
          <SearchIcon />
        </button>
      </div>

      <div className="bd pb">
        {searchOpen && (
          <div className="inp" style={{ minHeight: 46 }}>
            <SearchIcon className="ic sm mu" />
            <input placeholder="Search projects…" value={query} onChange={(e) => setQuery(e.target.value)} autoFocus />
          </div>
        )}

        <div className="seg">
          <button type="button" className={tab === 'active' ? 'on' : ''} onClick={() => setTab('active')}>Active</button>
          <button type="button" className={tab === 'all' ? 'on' : ''} onClick={() => setTab('all')}>All</button>
          <button type="button" className={tab === 'archived' ? 'on' : ''} onClick={() => setTab('archived')}>Archived</button>
        </div>

        {filtered.length === 0 ? (
          <EmptyState
            title="No projects here"
            subtitle="Create a project to organize tasks, timelines, notes and files."
            action={<button type="button" className="btn s" onClick={() => setNewOpen(true)}>New project</button>}
          />
        ) : (
          filtered.map((p) => {
            const pTasks = tasks.filter((t) => t.project_id === p.id);
            const doneCount = pTasks.filter((t) => t.is_completed).length;
            const overdueCount = pTasks.filter((t) => !t.is_completed && t.due_date && new Date(t.due_date) < now).length;
            const pct = pTasks.length === 0 ? 0 : Math.round((doneCount / pTasks.length) * 100);
            return (
              <Link key={p.id} className="card" to={`/projects/${p.id}`}>
                <div className="row">
                  <div className="ico" style={{ background: `color-mix(in srgb, ${p.color} 15%, transparent)` }}>
                    <i className="dot" style={{ width: 14, height: 14, background: p.color }} />
                  </div>
                  <div className="sp">
                    <div className="h2 ell">{p.name}</div>
                    <div className="sm mu">
                      {pTasks.length} tasks{overdueCount > 0 ? ` · ${overdueCount} overdue` : ''}
                      {p.status === 'archived' ? ' · Archived' : ''}
                    </div>
                  </div>
                  {overdueCount > 0 && <span className="tag wn">Due soon</span>}
                </div>
                <div className="row" style={{ marginTop: 14 }}>
                  <div className="bar sp">
                    <i style={{ width: `${pct}%`, background: p.color }} />
                  </div>
                  <span className="sm b">{pct}%</span>
                </div>
              </Link>
            );
          })
        )}
      </div>

      <button type="button" className="fab" aria-label="New project" onClick={() => setNewOpen(true)}>
        <PlusIcon className="ic lg" />
      </button>

      <BottomSheet open={newOpen} onClose={() => setNewOpen(false)} title="New project">
        <form className="col" style={{ gap: 12 }} onSubmit={handleCreate}>
          <div>
            <label className="fl">Project name</label>
            <div className="inp"><input placeholder="e.g. LevelHubAI" value={name} onChange={(e) => setName(e.target.value)} required /></div>
          </div>
          <div>
            <label className="fl">Description</label>
            <div className="inp"><input placeholder="What is this project about?" value={desc} onChange={(e) => setDesc(e.target.value)} /></div>
          </div>
          <div>
            <label className="fl">Target date</label>
            <div className="inp"><input type="date" value={targetDate} onChange={(e) => setTargetDate(e.target.value)} /></div>
          </div>
          <div>
            <label className="fl">Color</label>
            <div className="row" style={{ gap: 10 }}>
              {PROJECT_COLORS.map((c) => (
                <button
                  key={c}
                  type="button"
                  onClick={() => setColor(c)}
                  style={{
                    width: 34,
                    height: 34,
                    borderRadius: '50%',
                    background: c,
                    border: color === c ? '3px solid var(--tx)' : '2px solid transparent',
                    cursor: 'pointer',
                  }}
                />
              ))}
            </div>
          </div>
          <button type="submit" className="btn">Create project</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

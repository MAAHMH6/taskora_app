import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { FilterIcon, PlusIcon, SearchIcon } from '../../components/Icons';
import { BottomSheet, Checkbox, EmptyState, formatShortDate, priorityTagClass } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { Task } from '../../types/taskora';

type FilterTab = 'all' | 'today' | 'upcoming' | 'overdue' | 'completed' | 'priorities';

export const MyTasksScreen: React.FC = () => {
  const navigate = useNavigate();
  const { tasks, projects, toggleTaskComplete } = useWorkspace();
  const { showToast } = useToast();

  const [activeTab, setActiveTab] = useState<FilterTab>('all');
  const [searchOpen, setSearchOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState('');
  const [filterOpen, setFilterOpen] = useState(false);
  const [projectFilter, setProjectFilter] = useState<string>('all');
  const [priorityFilter, setPriorityFilter] = useState<string>('all');
  const [sortBy, setSortBy] = useState<'due' | 'priority' | 'newest'>('due');
  const [recentlyDoneId, setRecentlyDoneId] = useState<string | null>(null);

  const projectMap = useMemo(() => new Map(projects.map((p) => [p.id, p])), [projects]);
  const now = new Date();
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59);
  const endOfTomorrow = new Date(endOfToday.getTime() + 86400000);

  const filtered = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    const prioWeight: Record<string, number> = { urgent: 0, high: 1, medium: 2, low: 3 };

    return tasks
      .filter((t) => {
        if (q && !t.title.toLowerCase().includes(q) && !t.description.toLowerCase().includes(q)) return false;
        if (projectFilter !== 'all' && t.project_id !== projectFilter) return false;
        if (priorityFilter !== 'all' && t.priority !== priorityFilter) return false;

        if (activeTab === 'completed') return t.is_completed;
        if (activeTab === 'overdue') return !t.is_completed && !!t.due_date && new Date(t.due_date) < startOfToday;
        if (activeTab === 'today') {
          if (!t.due_date) return !t.is_completed;
          const d = new Date(t.due_date);
          return d >= startOfToday && d <= endOfToday;
        }
        if (activeTab === 'upcoming') {
          return !t.is_completed && !!t.due_date && new Date(t.due_date) > endOfToday;
        }
        if (activeTab === 'priorities') {
          return !t.is_completed && (t.priority === 'urgent' || t.priority === 'high');
        }
        return true;
      })
      .sort((a, b) => {
        if (sortBy === 'priority') return (prioWeight[a.priority] ?? 2) - (prioWeight[b.priority] ?? 2);
        if (sortBy === 'newest') return b.created_at.localeCompare(a.created_at);
        return (a.due_date || '9999').localeCompare(b.due_date || '9999');
      });
  }, [tasks, searchQuery, projectFilter, priorityFilter, activeTab, sortBy, startOfToday, endOfToday]);

  const groups = useMemo(() => {
    const overdue: Task[] = [];
    const today: Task[] = [];
    const tomorrow: Task[] = [];
    const upcoming: Task[] = [];
    const completed: Task[] = [];

    for (const t of filtered) {
      if (t.is_completed) {
        completed.push(t);
        continue;
      }
      if (!t.due_date) {
        today.push(t);
        continue;
      }
      const d = new Date(t.due_date);
      if (d < startOfToday) overdue.push(t);
      else if (d <= endOfToday) today.push(t);
      else if (d <= endOfTomorrow) tomorrow.push(t);
      else upcoming.push(t);
    }
    return [
      { key: 'overdue', label: `Overdue · ${overdue.length}`, tone: 'er', items: overdue },
      { key: 'today', label: `Today · ${today.length}`, tone: '', items: today },
      { key: 'tomorrow', label: `Tomorrow · ${tomorrow.length}`, tone: '', items: tomorrow },
      { key: 'upcoming', label: `Upcoming · ${upcoming.length}`, tone: '', items: upcoming },
      { key: 'completed', label: `Completed · ${completed.length}`, tone: '', items: completed },
    ].filter((g) => g.items.length > 0);
  }, [filtered, startOfToday, endOfToday, endOfTomorrow]);

  const handleToggle = async (t: Task) => {
    try {
      if (!t.is_completed) {
        setRecentlyDoneId(t.id);
        window.setTimeout(() => setRecentlyDoneId((cur) => (cur === t.id ? null : cur)), 650);
      }
      await toggleTaskComplete(t);
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to update task', 'er');
    }
  };

  return (
    <AppShell tab="tasks">
      <div className="top">
        <h1>My Tasks</h1>
        <button type="button" className="ib" aria-label="Search" onClick={() => setSearchOpen((v) => !v)}>
          <SearchIcon />
        </button>
        <button type="button" className="ib" aria-label="Filter" onClick={() => setFilterOpen(true)}>
          <FilterIcon />
        </button>
      </div>

      <div className="bd pb" style={{ gap: 14 }}>
        {searchOpen && (
          <div className="inp" style={{ minHeight: 46 }}>
            <SearchIcon className="ic sm mu" />
            <input
              type="text"
              placeholder="Search tasks…"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              autoFocus
            />
          </div>
        )}

        <div className="chips">
          {(
            [
              ['all', 'All'],
              ['today', 'Today'],
              ['upcoming', 'Upcoming'],
              ['overdue', 'Overdue'],
              ['completed', 'Completed'],
              ['priorities', 'Priorities'],
            ] as Array<[FilterTab, string]>
          ).map(([id, label]) => (
            <button
              key={id}
              type="button"
              className={`chip ${activeTab === id ? 'on' : ''}`}
              onClick={() => setActiveTab(id)}
            >
              {label}
            </button>
          ))}
          <Link className="chip" to="/tasks/recurring">
            Recurring
          </Link>
          <Link className="chip" to="/tasks/recurring?tab=templates">
            Templates
          </Link>
        </div>

        <div className="seg">
          <Link className="on" to="/tasks">List</Link>
          <Link to="/tasks/board">Board</Link>
          <Link to="/calendar">Calendar</Link>
          <Link to="/timeline">Timeline</Link>
        </div>

        {groups.length === 0 ? (
          <EmptyState
            title="No matching tasks"
            subtitle="Tap + to create a task or adjust your filters."
            action={
              <Link className="btn s" to="/tasks/new">
                New task
              </Link>
            }
          />
        ) : (
          groups.map((group) => (
            <React.Fragment key={group.key}>
              <div className={`lab ${group.tone}`}>{group.label}</div>
              {group.items.map((t) => {
                const proj = t.project_id ? projectMap.get(t.project_id) : null;
                const doneSubs = (t.subtasks ?? []).filter((s) => s.is_completed).length;
                const totalSubs = (t.subtasks ?? []).length;
                return (
                  <div
                    key={t.id}
                    className={`card ${recentlyDoneId === t.id ? 'task-done-flash' : ''}`}
                    style={{ padding: 14, cursor: 'pointer' }}
                    onClick={() => navigate(`/tasks/${t.id}`)}
                  >
                    <div className="row">
                      <Checkbox checked={t.is_completed} onToggle={() => handleToggle(t)} />
                      <div className="sp">
                        <div
                          className="b ell"
                          style={t.is_completed ? { color: 'var(--mu)', textDecoration: 'line-through' } : undefined}
                        >
                          {t.title}
                        </div>
                        {!t.is_completed && (
                          <div className="row sm mu" style={{ gap: 8, marginTop: 3, flexWrap: 'wrap' }}>
                            {proj && (
                              <>
                                <i className="dot" style={{ background: proj.color || 'var(--ac)' }} />
                                <span>{proj.name}</span>
                              </>
                            )}
                            {totalSubs > 0 && (
                              <span>
                                {doneSubs}/{totalSubs} subtasks
                              </span>
                            )}
                            {t.due_date && (
                              <span className={group.key === 'overdue' ? 'er b' : ''}>
                                {formatShortDate(t.due_date)}
                              </span>
                            )}
                            {t.estimated_minutes > 0 && <span>{t.estimated_minutes} min</span>}
                          </div>
                        )}
                      </div>
                      {!t.is_completed && (
                        <span className={priorityTagClass(t.priority)} style={{ textTransform: 'capitalize' }}>
                          {t.priority}
                        </span>
                      )}
                    </div>
                  </div>
                );
              })}
            </React.Fragment>
          ))
        )}
      </div>

      <Link className="fab" to="/tasks/new" aria-label="New task">
        <PlusIcon className="ic lg" />
      </Link>

      <BottomSheet open={filterOpen} onClose={() => setFilterOpen(false)} title="Filter & sort">
        <div>
          <div className="fl">Sort by</div>
          <div className="chips">
            {(
              [
                ['due', 'Deadline'],
                ['priority', 'Priority'],
                ['newest', 'Newest'],
              ] as const
            ).map(([k, l]) => (
              <button key={k} type="button" className={`chip ${sortBy === k ? 'on' : ''}`} onClick={() => setSortBy(k)}>
                {l}
              </button>
            ))}
          </div>
        </div>
        <div>
          <div className="fl">Priority</div>
          <div className="chips">
            {['all', 'urgent', 'high', 'medium', 'low'].map((p) => (
              <button
                key={p}
                type="button"
                className={`chip ${priorityFilter === p ? 'on' : ''}`}
                style={{ textTransform: 'capitalize' }}
                onClick={() => setPriorityFilter(p)}
              >
                {p}
              </button>
            ))}
          </div>
        </div>
        <div>
          <div className="fl">Project</div>
          <div className="chips">
            <button
              type="button"
              className={`chip ${projectFilter === 'all' ? 'on' : ''}`}
              onClick={() => setProjectFilter('all')}
            >
              All projects
            </button>
            {projects.map((p) => (
              <button
                key={p.id}
                type="button"
                className={`chip ${projectFilter === p.id ? 'on' : ''}`}
                onClick={() => setProjectFilter(p.id)}
              >
                {p.name}
              </button>
            ))}
          </div>
        </div>
        <button type="button" className="btn" onClick={() => setFilterOpen(false)}>
          Apply filters
        </button>
      </BottomSheet>
    </AppShell>
  );
};

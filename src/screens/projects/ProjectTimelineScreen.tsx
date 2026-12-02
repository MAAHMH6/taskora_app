import React, { useMemo, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { SearchIcon, SparkleIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useWorkspace } from '../../context/WorkspaceContext';
import { parseLocalDate } from '../../lib/date';

const BAR_COLORS = ['var(--ac)', 'var(--bl)', 'var(--or)', 'var(--pu)', 'var(--ok)'];

export const ProjectTimelineScreen: React.FC = () => {
  const { id } = useParams<{ id?: string }>();
  const { tasks } = useWorkspace();
  const [granularity, setGranularity] = useState<'day' | 'week' | 'month'>('week');
  const [zoomed, setZoomed] = useState(false);

  const now = useMemo(() => new Date(), []);

  const columns = useMemo(() => {
    if (granularity === 'day') {
      const currentHour = now.getHours();
      return [8, 10, 12, 14, 16, 18, 20].map((hr) => ({
        label: 'Today',
        sub: `${String(hr).padStart(2, '0')}:00`,
        isToday: Math.abs(currentHour - hr) <= 1,
        startMs: new Date(now.getFullYear(), now.getMonth(), now.getDate(), hr, 0, 0).getTime(),
        endMs: new Date(now.getFullYear(), now.getMonth(), now.getDate(), hr + 2, 0, 0).getTime(),
      }));
    }

    if (granularity === 'month') {
      const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
      return Array.from({ length: 4 }, (_, w) => {
        const s = new Date(monthStart);
        s.setDate(1 + w * 7);
        const e = new Date(monthStart);
        e.setDate(w === 3 ? new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate() : 1 + (w + 1) * 7 - 1);
        const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        return {
          label: `Week ${w + 1}`,
          sub: `${s.getDate()}–${e.getDate()}`,
          isToday: todayStart >= s.getTime() && todayStart <= e.getTime() + 86399999,
          startMs: s.getTime(),
          endMs: e.getTime() + 86399999,
        };
      });
    }

    const d = new Date(now);
    const day = d.getDay();
    const diff = day === 0 ? -6 : 1 - day;
    const monday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + diff);
    return Array.from({ length: 7 }, (_, i) => {
      const cur = new Date(monday);
      cur.setDate(monday.getDate() + i);
      return {
        label: cur.toLocaleDateString('en-US', { weekday: 'short' }),
        sub: String(cur.getDate()),
        isToday: cur.toDateString() === now.toDateString(),
        startMs: new Date(cur.getFullYear(), cur.getMonth(), cur.getDate(), 0, 0, 0).getTime(),
        endMs: new Date(cur.getFullYear(), cur.getMonth(), cur.getDate(), 23, 59, 59).getTime(),
      };
    });
  }, [granularity, now]);

  const timelineTasks = useMemo(() => {
    const list = id ? tasks.filter((t) => t.project_id === id) : tasks;
    return list.filter((t) => !t.is_completed).slice(0, 8);
  }, [tasks, id]);

  const todayIndex = Math.max(0, columns.findIndex((c) => c.isToday));
  const colCount = columns.length;

  const getTaskColumns = (t: (typeof timelineTasks)[0], idx: number) => {
    const dueMs = t.due_date ? parseLocalDate(t.due_date).getTime() : null;
    const startMs = t.start_date ? parseLocalDate(t.start_date).getTime() : null;

    if (granularity === 'day') {
      const startCol = (idx % (colCount - 1)) + 1;
      const span = Math.min(3, Math.max(1, Math.ceil((t.estimated_minutes || 60) / 90)));
      return { startCol, endCol: Math.min(colCount + 1, startCol + span) };
    }

    let endColIdx = dueMs
      ? columns.findIndex((c) => dueMs >= c.startMs && dueMs <= c.endMs)
      : -1;
    if (endColIdx === -1) {
      if (dueMs && dueMs < columns[0].startMs) endColIdx = 0;
      else if (dueMs && dueMs > columns[colCount - 1].endMs) endColIdx = colCount - 1;
      else endColIdx = Math.min(colCount - 1, (idx % colCount) + 1);
    }

    let startColIdx = startMs
      ? columns.findIndex((c) => startMs >= c.startMs && startMs <= c.endMs)
      : Math.max(0, endColIdx - (granularity === 'month' ? 0 : 1));
    if (startColIdx === -1) startColIdx = 0;
    if (startColIdx > endColIdx) startColIdx = endColIdx;

    return {
      startCol: startColIdx + 1,
      endCol: Math.min(colCount + 1, endColIdx + 2),
    };
  };

  return (
    <AppShell wideDesktop>
      <div className="top">
        <BackButton to={id ? `/projects/${id}` : '/tasks'} />
        <h2>Timeline</h2>
        <button type="button" className="ib" aria-label="Zoom" onClick={() => setZoomed((z) => !z)}>
          <SearchIcon />
        </button>
      </div>

      <div className="bd">
        <div className="seg">
          <button type="button" className={granularity === 'day' ? 'on' : ''} onClick={() => setGranularity('day')}>Day</button>
          <button type="button" className={granularity === 'week' ? 'on' : ''} onClick={() => setGranularity('week')}>Week</button>
          <button type="button" className={granularity === 'month' ? 'on' : ''} onClick={() => setGranularity('month')}>Month</button>
        </div>

        <div className="card" style={{ padding: '14px 14px 16px', overflowX: 'auto' }}>
          <div style={{ minWidth: zoomed ? 580 : undefined, position: 'relative' }}>
            <div style={{ display: 'grid', gridTemplateColumns: `repeat(${colCount}, minmax(0, 1fr))`, textAlign: 'center', fontSize: 11, color: 'var(--mu)', fontWeight: 700, marginBottom: 10 }}>
              {columns.map((d, idx) => (
                <span key={idx} style={d.isToday ? { color: 'var(--ac)' } : undefined}>
                  {d.label}
                  <br />
                  <b style={{ color: d.isToday ? 'var(--ac)' : 'var(--tx)', fontSize: 14 }}>{d.sub}</b>
                </span>
              ))}
            </div>

            <div
              style={{
                position: 'absolute',
                left: `${((todayIndex + 0.5) / colCount) * 100}%`,
                top: 44,
                bottom: 0,
                width: 2,
                background: 'var(--ac)',
                opacity: 0.6,
                pointerEvents: 'none',
              }}
            />

            <div className="col" style={{ gap: 10 }}>
              {timelineTasks.length === 0 ? (
                <div className="sm mu" style={{ padding: '18px 0', textAlign: 'center' }}>
                  No active tasks scheduled on this timeline.
                </div>
              ) : (
                timelineTasks.map((t, i) => {
                  const { startCol, endCol } = getTaskColumns(t, i);
                  return (
                    <div key={t.id} style={{ display: 'grid', gridTemplateColumns: `repeat(${colCount}, minmax(0, 1fr))` }}>
                      <Link
                        to={`/tasks/${t.id}`}
                        className="gt"
                        style={{
                          gridColumn: `${startCol} / ${endCol}`,
                          background: BAR_COLORS[i % BAR_COLORS.length],
                        }}
                      >
                        {t.title}
                      </Link>
                    </div>
                  );
                })
              )}
            </div>
          </div>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="row">
            <SparkleIcon className="ic ac" />
            <p className="sm" style={{ color: 'var(--tx)' }}>
              {timelineTasks.length > 0
                ? `Found ${timelineTasks.length} active tasks in this window. Ask AI Planner to optimize deadlines?`
                : 'Add tasks with due dates to see AI scheduling recommendations.'}
            </p>
          </div>
          <Link className="btn s" to="/planner" style={{ marginTop: 12 }}>
            Suggest new schedule
          </Link>
        </div>
      </div>
    </AppShell>
  );
};

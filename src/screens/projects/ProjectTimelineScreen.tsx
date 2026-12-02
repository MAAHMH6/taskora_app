import React, { useMemo, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { SearchIcon, SparkleIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useWorkspace } from '../../context/WorkspaceContext';

const BAR_COLORS = ['var(--ac)', 'var(--bl)', 'var(--or)', 'var(--pu)', 'var(--ok)'];

export const ProjectTimelineScreen: React.FC = () => {
  const { id } = useParams<{ id?: string }>();
  const { tasks } = useWorkspace();
  const [granularity, setGranularity] = useState<'day' | 'week' | 'month'>('week');
  const [zoomed, setZoomed] = useState(false);

  const now = new Date();
  const monday = useMemo(() => {
    const d = new Date(now);
    const day = d.getDay();
    const diff = day === 0 ? -6 : 1 - day;
    d.setDate(d.getDate() + diff);
    return d;
  }, []);

  const days = useMemo(() => {
    return Array.from({ length: 7 }, (_, i) => {
      const d = new Date(monday);
      d.setDate(monday.getDate() + i);
      return {
        label: d.toLocaleDateString('en-US', { weekday: 'short' }),
        num: d.getDate(),
        isToday: d.toDateString() === now.toDateString(),
      };
    });
  }, [monday]);

  const timelineTasks = useMemo(() => {
    const list = id ? tasks.filter((t) => t.project_id === id) : tasks;
    return list.filter((t) => !t.is_completed).slice(0, 6);
  }, [tasks, id]);

  const todayIndex = Math.max(0, days.findIndex((d) => d.isToday));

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

        <div className="card" style={{ padding: '14px 14px 16px', position: 'relative', overflowX: 'auto' }}>
          <div style={{ minWidth: zoomed ? 520 : undefined }}>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', textAlign: 'center', fontSize: 11, color: 'var(--mu)', fontWeight: 700, marginBottom: 10 }}>
              {days.map((d, idx) => (
                <span key={idx} style={d.isToday ? { color: 'var(--ac)' } : undefined}>
                  {d.label}
                  <br />
                  <b style={{ color: d.isToday ? 'var(--ac)' : 'var(--tx)', fontSize: 14 }}>{d.num}</b>
                </span>
              ))}
            </div>

            <div
              style={{
                position: 'absolute',
                left: `calc(14px + (100% - 28px) * ${(todayIndex + 0.5) / 7})`,
                top: 56,
                bottom: 12,
                width: 2,
                background: 'var(--ac)',
                opacity: 0.6,
              }}
            />

            <div className="col" style={{ gap: 10 }}>
              {timelineTasks.length === 0 ? (
                <div className="sm mu" style={{ padding: '18px 0', textAlign: 'center' }}>
                  No active tasks scheduled on this timeline.
                </div>
              ) : (
                timelineTasks.map((t, i) => {
                  const startCol = (i % 4) + 1;
                  const span = Math.min(4, Math.max(2, Math.ceil((t.estimated_minutes || 60) / 60)));
                  const endCol = Math.min(8, startCol + span);
                  return (
                    <div key={t.id} style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)' }}>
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

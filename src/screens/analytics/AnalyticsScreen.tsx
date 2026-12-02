import React, { useMemo, useState } from 'react';
import { AppShell } from '../../components/AppShell';
import { SparkleIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useWorkspace } from '../../context/WorkspaceContext';

export const AnalyticsScreen: React.FC = () => {
  const { tasks, projects, focusSessions } = useWorkspace();
  const [tab, setTab] = useState<'overview' | 'tasks' | 'projects' | 'time' | 'trends'>('overview');

  const completedTasks = tasks.filter((t) => t.is_completed);
  const completionRate = tasks.length === 0 ? 0 : Math.round((completedTasks.length / tasks.length) * 100);

  const now = new Date();
  const weekStart = new Date(now);
  const day = now.getDay();
  weekStart.setDate(now.getDate() - (day === 0 ? 6 : day - 1));
  weekStart.setHours(0, 0, 0, 0);

  const completedPerDay = useMemo(() => {
    const arr = [0, 0, 0, 0, 0, 0, 0];
    for (const t of completedTasks) {
      const ref = t.completed_at || t.updated_at;
      const d = new Date(ref);
      if (d >= weekStart) {
        arr[(d.getDay() + 6) % 7]++;
      }
    }
    return arr;
  }, [completedTasks, weekStart]);

  const maxDone = Math.max(...completedPerDay, 1);
  const todayIdx = (now.getDay() + 6) % 7;

  const totalFocusMins = focusSessions.reduce((acc, s) => acc + (s.actual_minutes || 0), 0);

  const priorityBreakdown = useMemo(() => {
    const counts = { urgent: 0, high: 0, medium: 0, low: 0 };
    for (const t of tasks) counts[t.priority] = (counts[t.priority] || 0) + 1;
    return counts;
  }, [tasks]);

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Analytics</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="chips">
          {(
            [
              ['overview', 'Overview'],
              ['tasks', 'Tasks'],
              ['projects', 'Projects'],
              ['time', 'Time'],
              ['trends', 'Trends'],
            ] as const
          ).map(([k, l]) => (
            <button key={k} type="button" className={`chip ${tab === k ? 'on' : ''}`} onClick={() => setTab(k)}>
              {l}
            </button>
          ))}
        </div>

        <div className="grid2">
          <div className="card" style={{ padding: 14 }}>
            <div className="lab">{tab === 'time' ? 'Focus time' : 'Completed'}</div>
            <div className="big" style={{ marginTop: 6 }}>
              {tab === 'time' ? `${Math.floor(totalFocusMins / 60)}h ${totalFocusMins % 60}m` : completedTasks.length}
            </div>
            <div className="sm ok b" style={{ marginTop: 4 }}>{tasks.length} total tasks</div>
          </div>
          <div className="card" style={{ padding: 14 }}>
            <div className="lab">Completion rate</div>
            <div className="big ac" style={{ marginTop: 6 }}>{completionRate}%</div>
            <div className="sm ok b" style={{ marginTop: 4 }}>{projects.length} projects</div>
          </div>
        </div>

        {(tab === 'overview' || tab === 'tasks' || tab === 'trends') && (
          <div className="card">
            <div className="sec">
              <span className="b">Tasks completed</span>
              <span className="sm mu">This week</span>
            </div>
            <div className="bars" style={{ marginTop: 14 }}>
              {completedPerDay.map((cnt, idx) => (
                <i
                  key={idx}
                  className={idx === todayIdx ? 'on' : ''}
                  style={{ height: `${Math.max(8, Math.round((cnt / maxDone) * 100))}%` }}
                  title={`${cnt} tasks`}
                />
              ))}
            </div>
            <div className="bl2">
              {['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((l, idx) => (
                <span key={idx} style={idx === todayIdx ? { color: 'var(--ac)' } : undefined}>{l}</span>
              ))}
            </div>
          </div>
        )}

        {(tab === 'overview' || tab === 'projects') && (
          <div className="card">
            <div className="sec"><span className="b">Project progress</span></div>
            <div className="col" style={{ gap: 12, marginTop: 12 }}>
              {projects.length === 0 ? (
                <div className="sm mu">No projects created yet.</div>
              ) : (
                projects.map((p) => {
                  const pTasks = tasks.filter((t) => t.project_id === p.id);
                  const pct = pTasks.length === 0 ? 0 : Math.round((pTasks.filter((t) => t.is_completed).length / pTasks.length) * 100);
                  return (
                    <div key={p.id}>
                      <div className="sec sm">
                        <span>{p.name}</span>
                        <b>{pct}%</b>
                      </div>
                      <div className="bar" style={{ marginTop: 6 }}>
                        <i style={{ width: `${pct}%`, background: p.color }} />
                      </div>
                    </div>
                  );
                })
              )}
            </div>
          </div>
        )}

        {(tab === 'tasks' || tab === 'time' || tab === 'trends') && (
          <div className="card">
            <div className="sec"><span className="b">Priority distribution</span></div>
            <div className="col" style={{ gap: 10, marginTop: 12 }}>
              {(['urgent', 'high', 'medium', 'low'] as const).map((prio) => {
                const count = priorityBreakdown[prio];
                const pct = tasks.length === 0 ? 0 : Math.round((count / tasks.length) * 100);
                return (
                  <div key={prio}>
                    <div className="sec sm">
                      <span style={{ textTransform: 'capitalize' }}>{prio}</span>
                      <b>{count}</b>
                    </div>
                    <div className="bar" style={{ marginTop: 6 }}>
                      <i style={{ width: `${pct}%`, background: prio === 'urgent' ? 'var(--er)' : prio === 'high' ? 'var(--wn)' : 'var(--ac)' }} />
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        )}

        <div className="card" style={{ padding: 14 }}>
          <div className="row">
            <SparkleIcon className="ic ac" />
            <p className="sm" style={{ color: 'var(--tx)' }}>
              {completedTasks.length > 0
                ? `You have completed ${completedTasks.length} of ${tasks.length} tasks (${completionRate}%). Keep scheduling focus blocks for high-priority work.`
                : 'Complete tasks and focus sessions to unlock personalized productivity insights.'}
            </p>
          </div>
        </div>
      </div>
    </AppShell>
  );
};

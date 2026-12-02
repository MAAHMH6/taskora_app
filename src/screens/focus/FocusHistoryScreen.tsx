import React, { useMemo, useState } from 'react';
import { AppShell } from '../../components/AppShell';
import { TargetIcon } from '../../components/Icons';
import { BackButton, EmptyState, formatShortDate } from '../../components/UI';
import { useWorkspace } from '../../context/WorkspaceContext';
import { getLocalDateKey, toLocalDateIso } from '../../lib/date';

export const FocusHistoryScreen: React.FC = () => {
  const { focusSessions, tasks } = useWorkspace();
  const [tab, setTab] = useState<'history' | 'tracking'>('tracking');

  const now = new Date();
  const weekStart = new Date(now);
  const day = now.getDay();
  weekStart.setDate(now.getDate() - (day === 0 ? 6 : day - 1));
  weekStart.setHours(0, 0, 0, 0);

  const weekSessions = focusSessions.filter((s) => new Date(s.started_at) >= weekStart);
  const totalMinutes = weekSessions.reduce((acc, s) => acc + (s.actual_minutes || 0), 0);
  const hours = Math.floor(totalMinutes / 60);
  const mins = totalMinutes % 60;

  const dailyMinutes = useMemo(() => {
    const arr = [0, 0, 0, 0, 0, 0, 0]; // Mon..Sun
    for (const s of weekSessions) {
      const idx = (new Date(s.started_at).getDay() + 6) % 7;
      arr[idx] += s.actual_minutes || 0;
    }
    return arr;
  }, [weekSessions]);

  const maxDayMins = Math.max(...dailyMinutes, 60);
  const todayIdx = (now.getDay() + 6) % 7;

  const streakDays = useMemo(() => {
    const daySet = new Set(focusSessions.map((s) => getLocalDateKey(s.started_at)));
    let streak = 0;
    const base = new Date();
    for (let i = 0; i < 30; i++) {
      const d = toLocalDateIso(new Date(base.getFullYear(), base.getMonth(), base.getDate() - i));
      if (daySet.has(d)) streak++;
      else if (i > 0) break;
    }
    return streak;
  }, [focusSessions]);

  const timeByTask = useMemo(() => {
    const map = new Map<string, number>();
    for (const s of focusSessions) {
      const key = s.task_title || 'Deep Focus';
      map.set(key, (map.get(key) ?? 0) + (s.actual_minutes || 0));
    }
    for (const t of tasks) {
      if (t.time_spent_minutes > 0 && !map.has(t.title)) {
        map.set(t.title, t.time_spent_minutes);
      }
    }
    return Array.from(map.entries()).sort((a, b) => b[1] - a[1]);
  }, [focusSessions, tasks]);

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/focus" />
        <h2>Focus history</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd">
        <div className="seg">
          <button type="button" className={tab === 'history' ? 'on' : ''} onClick={() => setTab('history')}>History</button>
          <button type="button" className={tab === 'tracking' ? 'on' : ''} onClick={() => setTab('tracking')}>Time tracking</button>
        </div>

        <div className="grid2">
          <div className="card" style={{ padding: 14 }}>
            <div className="lab">This week</div>
            <div className="big" style={{ marginTop: 6 }}>{hours}h {mins}m</div>
          </div>
          <div className="card" style={{ padding: 14 }}>
            <div className="lab">Streak</div>
            <div className="big ac" style={{ marginTop: 6 }}>{streakDays} {streakDays === 1 ? 'day' : 'days'}</div>
          </div>
        </div>

        <div className="card">
          <div className="sec">
            <span className="b">Focus per day</span>
            <span className="sm mu">minutes</span>
          </div>
          <div className="bars" style={{ marginTop: 14 }}>
            {dailyMinutes.map((m, idx) => (
              <i
                key={idx}
                className={idx === todayIdx ? 'on' : ''}
                style={{ height: `${Math.max(5, Math.round((m / maxDayMins) * 100))}%` }}
                title={`${m} min`}
              />
            ))}
          </div>
          <div className="bl2">
            {['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((l, idx) => (
              <span key={idx} style={idx === todayIdx ? { color: 'var(--ac)' } : undefined}>{l}</span>
            ))}
          </div>
        </div>

        <div className="lab">{tab === 'history' ? 'Recent sessions' : 'Time by task'}</div>

        {tab === 'history' ? (
          focusSessions.length === 0 ? (
            <EmptyState title="No focus sessions yet" subtitle="Complete a Pomodoro, Custom, or Stopwatch session to track your time." />
          ) : (
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                {focusSessions.slice(0, 12).map((s) => (
                  <div key={s.id} className="li">
                    <div className="ico"><TargetIcon /></div>
                    <div className="sp">
                      <div className="b ell">{s.task_title}</div>
                      <div className="sm mu">{formatShortDate(s.started_at)} · {s.mode}</div>
                    </div>
                    <span className="b">{s.actual_minutes}m</span>
                  </div>
                ))}
              </div>
            </div>
          )
        ) : timeByTask.length === 0 ? (
          <EmptyState title="No time tracked yet" subtitle="Time spent in Focus Mode automatically aggregates per task." />
        ) : (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {timeByTask.map(([title, m]) => (
                <div key={title} className="li">
                  <div className="ico"><TargetIcon /></div>
                  <div className="sp">
                    <div className="b ell">{title}</div>
                    <div className="sm mu">Tracked focus</div>
                  </div>
                  <span className="b">{m >= 60 ? `${Math.floor(m / 60)}h ${m % 60}m` : `${m}m`}</span>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </AppShell>
  );
};

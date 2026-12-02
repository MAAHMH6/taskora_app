import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { BellIcon, MicIcon, NoteIcon, PlusIcon, SparkleIcon } from '../../components/Icons';
import { Checkbox, EmptyState, formatShortDate, priorityTagClass, UserAvatar } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useTheme } from '../../context/ThemeContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const DashboardScreen: React.FC = () => {
  const navigate = useNavigate();
  const { profile } = useAuth();
  const { dashboardWidgets } = useTheme();
  const { tasks, projects, notifications, toggleTaskComplete } = useWorkspace();
  const { showToast } = useToast();

  const now = new Date();
  const hour = now.getHours();
  const greeting = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';
  const firstName = (profile?.full_name || 'there').split(' ')[0];
  const dateLabel = now.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'short' });
  const unreadCount = notifications.filter((n) => !n.is_read).length;

  const projectMap = new Map(projects.map((p) => [p.id, p]));

  const todayEnd = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59);
  const todayOrActiveTasks = tasks.filter((t) => {
    if (!t.due_date) return !t.is_completed;
    return new Date(t.due_date) <= todayEnd || t.is_completed;
  });

  const completedTodayCount = todayOrActiveTasks.filter((t) => t.is_completed).length;
  const focusScopeTotal = todayOrActiveTasks.length;
  const pct = focusScopeTotal === 0 ? 0 : Math.round((completedTodayCount / focusScopeTotal) * 100);
  const topFocusTask = tasks.find((t) => !t.is_completed && t.is_focus_featured) || tasks.find((t) => !t.is_completed);

  const upcomingTasks = tasks
    .filter((t) => !t.is_completed && t.due_date && new Date(t.due_date) > todayEnd)
    .sort((a, b) => (a.due_date || '').localeCompare(b.due_date || ''))
    .slice(0, 4);

  const visibleTasks = (todayOrActiveTasks.length > 0 ? todayOrActiveTasks : tasks).slice(0, 4);

  const [recentlyDoneId, setRecentlyDoneId] = useState<string | null>(null);

  const handleToggle = async (t: (typeof tasks)[0]) => {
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
    <AppShell tab="home">
      <div className="top">
        <Link to="/profile" aria-label="Profile">
          <UserAvatar name={profile?.full_name} avatarUrl={profile?.avatar_url} size={44} fontSize={15} />
        </Link>
        <div className="sp">
          <div className="sm mu b">{dateLabel}</div>
          <div className="h2">{greeting}, {firstName}</div>
        </div>
        <Link className={`ib ${unreadCount > 0 ? 'bell-ring' : ''}`} to="/notifications" aria-label="Notifications">
          <BellIcon />
          {unreadCount > 0 && <i className="pip" />}
        </Link>
      </div>

      <div className="bd pb" style={{ gap: 14 }}>
        {dashboardWidgets.includes('focus_ring') && (
          <div className="card hi" style={{ display: 'flex', gap: 16, alignItems: 'center', position: 'relative', overflow: 'hidden' }}>
            <div className="ambient-orb" style={{ top: -60, right: -60, opacity: 0.25 }} />
            <div className="ring" style={{ '--p': pct } as React.CSSProperties}>
              <i style={{ background: 'var(--highlight)', color: 'var(--onac)', fontSize: focusScopeTotal >= 10 ? 16 : 20 }}>
                {completedTodayCount}/{focusScopeTotal}
              </i>
            </div>
            <div className="sp">
              <div className="lab" style={{ color: 'var(--muted-on-hi)' }}>Today's focus</div>
              <div style={{ fontSize: 19, fontWeight: 800, lineHeight: 1.2, margin: '4px 0 8px' }}>
                {topFocusTask ? topFocusTask.title : 'Add your top priority task'}
              </div>
              <Link
                className="btn s"
                to={topFocusTask ? `/focus?taskId=${topFocusTask.id}` : '/focus'}
                style={{ background: 'var(--onac)', color: 'var(--ac)' }}
              >
                Start focus session
              </Link>
            </div>
          </div>
        )}

        {dashboardWidgets.includes('quick_actions') && (
          <div className="grid2" style={{ gridTemplateColumns: 'repeat(4, minmax(0, 1fr))', gap: 10 }}>
            <Link to="/tasks/new" className="col" style={{ alignItems: 'center', gap: 6 }}>
              <span className="ico" style={{ width: 52, height: 52, borderRadius: 16 }}>
                <PlusIcon className="ic lg" />
              </span>
              <span className="sm b">New task</span>
            </Link>
            <Link to="/inbox/text" className="col" style={{ alignItems: 'center', gap: 6 }}>
              <span className="ico" style={{ width: 52, height: 52, borderRadius: 16 }}>
                <MicIcon className="ic lg" />
              </span>
              <span className="sm b">Capture</span>
            </Link>
            <Link to="/planner" className="col" style={{ alignItems: 'center', gap: 6 }}>
              <span className="ico" style={{ width: 52, height: 52, borderRadius: 16 }}>
                <SparkleIcon className="ic lg" />
              </span>
              <span className="sm b">Plan day</span>
            </Link>
            <Link to="/notes/new" className="col" style={{ alignItems: 'center', gap: 6 }}>
              <span className="ico" style={{ width: 52, height: 52, borderRadius: 16 }}>
                <NoteIcon className="ic lg" />
              </span>
              <span className="sm b">New note</span>
            </Link>
          </div>
        )}

        {dashboardWidgets.includes('today_tasks') && (
          <>
            <div className="sec">
              <span className="h2">Today</span>
              <Link className="ac b sm" to="/tasks">
                See all
              </Link>
            </div>

            {visibleTasks.length === 0 ? (
              <EmptyState
                title="No tasks yet"
                subtitle="Create a task or capture notes in AI Inbox to get started."
                action={
                  <Link className="btn s" to="/tasks/new">
                    Create task
                  </Link>
                }
              />
            ) : (
              <div className="card" style={{ padding: '4px 16px' }}>
                <div className="list">
                  {visibleTasks.map((t) => {
                    const proj = t.project_id ? projectMap.get(t.project_id) : null;
                    const isOverdue = !t.is_completed && t.due_date && new Date(t.due_date) < now;
                    return (
                      <div
                        key={t.id}
                        className={`li ${recentlyDoneId === t.id ? 'task-done-flash' : ''}`}
                        style={{ cursor: 'pointer', borderRadius: 12 }}
                        onClick={() => navigate(`/tasks/${t.id}`)}
                      >
                        <Checkbox checked={t.is_completed} onToggle={() => handleToggle(t)} />
                        <div className="sp">
                          <div
                            className="b ell"
                            style={t.is_completed ? { textDecoration: 'line-through', color: 'var(--mu)' } : undefined}
                          >
                            {t.title}
                          </div>
                          {!t.is_completed && (t.due_date || t.estimated_minutes) && (
                            <div className="sm mu">
                              {t.due_date ? formatShortDate(t.due_date) : 'No due date'}
                              {t.estimated_minutes ? ` · ${t.estimated_minutes} min` : ''}
                            </div>
                          )}
                        </div>
                        {isOverdue ? (
                          <span className="tag er">Overdue</span>
                        ) : proj ? (
                          <span className="tag">{proj.name}</span>
                        ) : (
                          <span className={priorityTagClass(t.priority)} style={{ textTransform: 'capitalize' }}>
                            {t.priority}
                          </span>
                        )}
                      </div>
                    );
                  })}
                </div>
              </div>
            )}
          </>
        )}

        {dashboardWidgets.includes('upcoming_deadlines') && (
          <>
            <div className="sec">
              <span className="h2">Upcoming deadlines</span>
              <Link className="ac b sm" to="/calendar">Calendar</Link>
            </div>
            {upcomingTasks.length === 0 ? (
              <div className="card" style={{ padding: 14 }}>
                <div className="sm mu">No upcoming deadlines scheduled. Add a due date to any task to track it here.</div>
              </div>
            ) : (
              <div className="grid2">
                {upcomingTasks.slice(0, 2).map((t, idx) => {
                  const proj = t.project_id ? projectMap.get(t.project_id) : null;
                  return (
                    <Link key={t.id} to={`/tasks/${t.id}`} className="card" style={{ padding: 14 }}>
                      <span className={idx === 0 ? 'tag bl' : 'tag pu'}>{formatShortDate(t.due_date)}</span>
                      <div className="b ell" style={{ margin: '8px 0 4px' }}>{t.title}</div>
                      <div className="sm mu ell">{proj?.name || t.description || 'General'}</div>
                    </Link>
                  );
                })}
              </div>
            )}
          </>
        )}
      </div>
    </AppShell>
  );
};

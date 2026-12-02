import React from 'react';
import { Link, Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import { useWorkspace } from '../context/WorkspaceContext';
import {
  ActivityPulseIcon,
  CalendarIcon,
  ChartIcon,
  DashboardGridIcon,
  FileDocIcon,
  FolderIcon,
  InboxIcon,
  LogoChecksIcon,
  NoteIcon,
  PaletteIcon,
  PlugIcon,
  SparkleIcon,
  TargetIcon,
  TasksCircleIcon,
  UsersIcon,
} from './Icons';
import { TabBar, type TabKey } from './TabBar';

interface AppShellProps {
  children: React.ReactNode;
  tab?: TabKey;
  showSidebar?: boolean;
  wideDesktop?: boolean;
  phStyle?: React.CSSProperties;
}

const SIDEBAR_ITEMS = [
  { to: '/dashboard', label: 'Dashboard', icon: DashboardGridIcon },
  { to: '/inbox', label: 'AI Inbox', icon: InboxIcon },
  { to: '/tasks', label: 'My Tasks', icon: TasksCircleIcon },
  { to: '/projects', label: 'Projects', icon: FolderIcon },
  { to: '/calendar', label: 'Calendar', icon: CalendarIcon },
  { to: '/notes', label: 'Notes', icon: NoteIcon },
  { to: '/files', label: 'Files', icon: FileDocIcon },
  { to: '/assistant', label: 'AI Assistant', icon: SparkleIcon },
  { to: '/planner', label: 'AI Planner', icon: CalendarIcon },
  { to: '/focus', label: 'Focus Mode', icon: TargetIcon },
  { to: '/analytics', label: 'Analytics', icon: ChartIcon },
  { to: '/workspace', label: 'Shared Space', icon: UsersIcon },
  { to: '/activity', label: 'Activity Feed', icon: ActivityPulseIcon },
  { to: '/ai/connections', label: 'AI Connections', icon: PlugIcon },
  { to: '/appearance', label: 'Appearance', icon: PaletteIcon },
  { to: '/more', label: 'All Sections', icon: DashboardGridIcon },
];

export const AppShell: React.FC<AppShellProps> = ({
  children,
  tab,
  showSidebar = true,
  wideDesktop = false,
  phStyle,
}) => {
  const { pathname } = useLocation();
  const { profile } = useAuth();
  const { activeWorkspace, notifications = [] } = useWorkspace();
  const unreadCount = notifications.filter((n) => !n.is_read).length;

  const initials = (profile?.full_name || 'AM')
    .split(' ')
    .map((p) => p[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();

  return (
    <div className="app-viewport">
      {showSidebar && (
        <aside className="desktop-sidebar has-sidebar" aria-label="Workspace navigation">
          <Link to="/dashboard" className="row" style={{ padding: '4px 8px 18px', textDecoration: 'none' }}>
            <div
              style={{
                width: 36,
                height: 36,
                borderRadius: 11,
                background: 'var(--ac)',
                color: 'var(--onac)',
                display: 'grid',
                placeItems: 'center',
              }}
            >
              <LogoChecksIcon className="ic" />
            </div>
            <div className="sp">
              <div style={{ fontWeight: 800, letterSpacing: '0.04em', fontSize: 15 }}>TASKORA</div>
              <div className="sm mu ell">{activeWorkspace?.name || 'Workspace'}</div>
            </div>
          </Link>

          <div className="col" style={{ gap: 4, flex: 1 }}>
            {SIDEBAR_ITEMS.map((item) => {
              const Icon = item.icon;
              const isActive = pathname === item.to || (item.to !== '/dashboard' && pathname.startsWith(item.to + '/'));
              return (
                <Link
                  key={item.to}
                  to={item.to}
                  className="row"
                  style={{
                    padding: '9px 12px',
                    borderRadius: 12,
                    fontSize: 13,
                    fontWeight: 700,
                    background: isActive ? 'var(--s2)' : 'transparent',
                    color: isActive ? 'var(--ac)' : 'var(--mu)',
                    textDecoration: 'none',
                  }}
                >
                  <Icon className="ic sm" />
                  <span className="sp ell">{item.label}</span>
                </Link>
              );
            })}
          </div>

          <Link
            to="/settings"
            className="row"
            style={{
              marginTop: 12,
              padding: '10px 10px',
              borderRadius: 14,
              background: 'var(--s1)',
              border: '1px solid var(--line)',
              textDecoration: 'none',
              color: 'var(--tx)',
            }}
          >
            <span className="av" style={{ width: 32, height: 32, background: 'var(--ac)', color: 'var(--onac)', border: 0 }}>
              {initials}
            </span>
            <div className="sp">
              <div className="sm b ell">{profile?.full_name || 'Account'}</div>
              <div className="sm mu" style={{ fontSize: 11 }}>
                {unreadCount > 0 ? `${unreadCount} unread` : 'Settings'}
              </div>
            </div>
          </Link>
        </aside>
      )}

      <main className="app-main">
        <div className={`ph ${wideDesktop ? 'wide-desktop' : ''}`} style={phStyle}>
          {children}
          {tab && <TabBar active={tab} />}
        </div>
      </main>
    </div>
  );
};

export const ProtectedRoute: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { user, loading, configured } = useAuth();
  const location = useLocation();

  if (loading) {
    return (
      <div className="app-viewport">
        <div className="ph" style={{ justifyContent: 'center', alignItems: 'center', gap: 14 }}>
          <div
            style={{
              width: 52,
              height: 52,
              borderRadius: 16,
              background: 'var(--ac)',
              color: 'var(--onac)',
              display: 'grid',
              placeItems: 'center',
            }}
          >
            <LogoChecksIcon className="ic lg" />
          </div>
          <div className="sm mu b">Loading Taskora…</div>
        </div>
      </div>
    );
  }

  if (!configured || !user) {
    return <Navigate to="/welcome" state={{ from: location.pathname }} replace />;
  }

  return <>{children}</>;
};

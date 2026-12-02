import React from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import {
  ActivityPulseIcon,
  BellIcon,
  CalendarIcon,
  CardIcon,
  ChartIcon,
  DashboardGridIcon,
  FileDocIcon,
  FilterIcon,
  FolderIcon,
  InboxIcon,
  LinkIcon,
  NoteIcon,
  PaletteIcon,
  PlugIcon,
  RepeatIcon,
  ShieldIcon,
  SparkleIcon,
  TargetIcon,
  TasksCircleIcon,
  UploadIcon,
  UsersIcon,
} from '../../components/Icons';
import { getInitials } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const MenuScreen: React.FC = () => {
  const { profile } = useAuth();
  const { aiCaptures } = useWorkspace();
  const reviewCount = aiCaptures.filter((c) => c.status === 'ready_to_review').length;

  return (
    <AppShell tab="more">
      <div className="top">
        <h1>More</h1>
        <Link
          to="/profile"
          className="av"
          style={{ width: 44, height: 44, background: 'var(--ac)', color: 'var(--onac)', fontSize: 15 }}
          aria-label="Profile"
        >
          {getInitials(profile?.full_name)}
        </Link>
      </div>

      <div className="bd pb" style={{ gap: 10 }}>
        <div className="lab">Workspace</div>
        <div className="grid2" style={{ gap: 10 }}>
          <Link className="card" to="/dashboard" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <DashboardGridIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Dashboard</span>
          </Link>
          <Link className="card" to="/inbox" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <InboxIcon className="ic ac" />
            <span className="b sm sp" style={{ fontSize: 13 }}>AI Inbox</span>
            {reviewCount > 0 && <span className="tag ac">{reviewCount}</span>}
          </Link>
          <Link className="card" to="/tasks" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <TasksCircleIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>My Tasks</span>
          </Link>
          <Link className="card" to="/projects" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <FolderIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Projects</span>
          </Link>
          <Link className="card" to="/calendar" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <CalendarIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Calendar</span>
          </Link>
          <Link className="card" to="/notes" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <NoteIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Notes</span>
          </Link>
          <Link className="card" to="/files" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <UploadIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Files</span>
          </Link>
          <Link className="card" to="/tasks/recurring" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <RepeatIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Recurring</span>
          </Link>
        </div>

        <div className="lab" style={{ marginTop: 6 }}>AI &amp; productivity</div>
        <div className="grid2" style={{ gap: 10 }}>
          <Link className="card" to="/assistant" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <SparkleIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>AI Assistant</span>
          </Link>
          <Link className="card" to="/planner" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <CalendarIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Daily Planner</span>
          </Link>
          <Link className="card" to="/focus" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <TargetIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Focus Mode</span>
          </Link>
          <Link className="card" to="/analytics" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <ChartIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Analytics</span>
          </Link>
        </div>

        <div className="lab" style={{ marginTop: 6 }}>Collaboration</div>
        <div className="grid2" style={{ gap: 10 }}>
          <Link className="card" to="/workspace" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <UsersIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Shared space</span>
          </Link>
          <Link className="card" to="/activity" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <ActivityPulseIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Activity feed</span>
          </Link>
          <Link className="card" to="/notifications" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <BellIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Notifications</span>
          </Link>
          <Link className="card" to="/timeline" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <FileDocIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Timeline</span>
          </Link>
        </div>

        <div className="lab" style={{ marginTop: 6 }}>Settings &amp; integrations</div>
        <div className="grid2" style={{ gap: 10 }}>
          <Link className="card" to="/ai/connections" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <PlugIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>AI Connections</span>
          </Link>
          <Link className="card" to="/integrations" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <LinkIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Integrations</span>
          </Link>
          <Link className="card" to="/appearance" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <PaletteIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Appearance</span>
          </Link>
          <Link className="card" to="/settings" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <FilterIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Settings</span>
          </Link>
          <Link className="card" to="/privacy" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <ShieldIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Privacy &amp; data</span>
          </Link>
          <Link className="card" to="/subscription" style={{ padding: 12, display: 'flex', alignItems: 'center', gap: 10 }}>
            <CardIcon className="ic ac" />
            <span className="b sm" style={{ fontSize: 13 }}>Subscription</span>
          </Link>
        </div>
      </div>
    </AppShell>
  );
};

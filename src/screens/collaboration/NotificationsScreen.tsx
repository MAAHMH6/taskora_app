import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { BellIcon, CalendarIcon, FilterIcon, SparkleIcon, UsersIcon, WarningIcon } from '../../components/Icons';
import { BackButton, EmptyState, formatShortDate, Switch } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const NotificationsScreen: React.FC = () => {
  const navigate = useNavigate();
  const {
    notifications,
    userPreferences,
    browserNotifyPermission,
    markNotificationRead,
    markAllNotificationsRead,
    requestBrowserNotifications,
    sendTestNotification,
    updateUserPreferences,
  } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'all' | 'reminders' | 'preferences'>('all');

  const filtered = notifications.filter((n) => {
    if (tab === 'reminders') return n.type === 'reminder';
    return true;
  });

  const renderIcon = (type: string) => {
    if (type === 'ai_approval') return <SparkleIcon />;
    if (type === 'planner') return <CalendarIcon />;
    if (type === 'comment') return <UsersIcon />;
    if (type === 'warning') return <WarningIcon className="ic wn" />;
    return <BellIcon />;
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/dashboard" />
        <h2>Notifications</h2>
        <button type="button" className="ib" aria-label="Preferences" onClick={() => setTab('preferences')}>
          <FilterIcon />
        </button>
      </div>

      <div className="bd">
        <div className="seg">
          <button type="button" className={tab === 'all' ? 'on' : ''} onClick={() => setTab('all')}>All</button>
          <button type="button" className={tab === 'reminders' ? 'on' : ''} onClick={() => setTab('reminders')}>Reminders</button>
          <button type="button" className={tab === 'preferences' ? 'on' : ''} onClick={() => setTab('preferences')}>Preferences</button>
        </div>

        {tab !== 'preferences' && (
          <>
            {browserNotifyPermission === 'default' && (
              <div className="card" style={{ padding: 14, borderColor: 'color-mix(in srgb, var(--ac) 45%, transparent)' }}>
                <div className="row">
                  <div className="ico" style={{ background: 'var(--ac)', color: 'var(--onac)' }}>
                    <BellIcon />
                  </div>
                  <div className="sp">
                    <div className="b">Enable task reminder alerts</div>
                    <div className="sm mu">Receive browser notifications when tasks are due or reminders trigger.</div>
                  </div>
                  <button
                    type="button"
                    className="btn s"
                    onClick={async () => {
                      const res = await requestBrowserNotifications();
                      if (res === 'granted') showToast('Browser reminder alerts enabled!', 'ok');
                      else showToast('Browser notifications blocked or dismissed', 'info');
                    }}
                  >
                    Enable
                  </button>
                </div>
              </div>
            )}

            {notifications.some((n) => !n.is_read) && (
              <div className="sec">
                <span className="lab">Inbox ({notifications.filter((n) => !n.is_read).length} unread)</span>
                <button
                  type="button"
                  className="sm ac b"
                  style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
                  onClick={() => markAllNotificationsRead()}
                >
                  Mark all read
                </button>
              </div>
            )}

            {filtered.length === 0 ? (
              <EmptyState
                title="You're all caught up"
                subtitle="Reminders, AI approvals, and team updates appear here."
                action={
                  <button type="button" className="btn dark s" onClick={() => sendTestNotification()}>
                    Send test reminder
                  </button>
                }
              />
            ) : (
              <div className="card" style={{ padding: '4px 16px' }}>
                <div className="list">
                  {filtered.map((n) => (
                    <div
                      key={n.id}
                      className="li"
                      style={{ cursor: 'pointer' }}
                      onClick={async () => {
                        await markNotificationRead(n.id);
                        navigate(n.action_url || '/dashboard');
                      }}
                    >
                      <div
                        className="ico"
                        style={n.type === 'ai_approval' ? { background: 'var(--ac)', color: 'var(--onac)' } : undefined}
                      >
                        {renderIcon(n.type)}
                      </div>
                      <div className="sp">
                        <div className="b">{n.title}</div>
                        <div className="sm mu">{n.body || formatShortDate(n.created_at)}</div>
                      </div>
                      {!n.is_read && <i className="dot" />}
                    </div>
                  ))}
                </div>
              </div>
            )}
          </>
        )}

        <div className="lab">Channels</div>
        <div className="card" style={{ padding: '4px 16px' }}>
          <div className="list">
            <div className="li">
              <span className="sp b">Push</span>
              <Switch
                checked={userPreferences?.notify_push ?? true}
                onChange={async (v) => {
                  await updateUserPreferences({ notify_push: v });
                  showToast('Notification settings updated', 'ok');
                }}
              />
            </div>
            <div className="li">
              <span className="sp b">Email digest</span>
              <Switch
                checked={userPreferences?.notify_email_digest ?? true}
                onChange={async (v) => {
                  await updateUserPreferences({ notify_email_digest: v });
                  showToast('Notification settings updated', 'ok');
                }}
              />
            </div>
            <div className="li">
              <span className="sp b">Slack</span>
              <Switch
                checked={userPreferences?.notify_slack ?? false}
                onChange={async (v) => {
                  await updateUserPreferences({ notify_slack: v });
                  showToast('Notification settings updated', 'ok');
                }}
              />
            </div>
          </div>
        </div>
      </div>
    </AppShell>
  );
};

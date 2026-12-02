import React, { useMemo, useState } from 'react';
import { AppShell } from '../../components/AppShell';
import { SparkleIcon } from '../../components/Icons';
import { BackButton, EmptyState, getInitials } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const ActivityFeedScreen: React.FC = () => {
  const { user } = useAuth();
  const { activityLogs } = useWorkspace();
  const [tab, setTab] = useState<'all' | 'mine' | 'team'>('all');

  const filtered = useMemo(() => {
    return activityLogs.filter((a) => {
      if (tab === 'mine') return a.actor_id === user?.id && a.actor_type === 'user';
      if (tab === 'team') return a.actor_id !== user?.id || a.actor_type === 'ai';
      return true;
    });
  }, [activityLogs, tab, user?.id]);

  const todayStr = new Date().toDateString();
  const yestStr = new Date(Date.now() - 86400000).toDateString();

  const todayLogs = filtered.filter((a) => new Date(a.created_at).toDateString() === todayStr);
  const olderLogs = filtered.filter((a) => new Date(a.created_at).toDateString() !== todayStr);

  const renderGroup = (label: string, items: typeof filtered) =>
    items.length > 0 && (
      <>
        <div className="lab">{label}</div>
        <div className="card" style={{ padding: '4px 16px' }}>
          <div className="list">
            {items.map((a) => {
              const isAi = a.actor_type === 'ai';
              const isMine = a.actor_id === user?.id;
              return (
                <div key={a.id} className="li" style={{ alignItems: 'flex-start' }}>
                  <span
                    className="av"
                    style={isAi || isMine ? { background: 'var(--ac)', color: 'var(--onac)' } : undefined}
                  >
                    {isAi ? <SparkleIcon className="ic sm" /> : getInitials(a.actor_name)}
                  </span>
                  <div className="sp">
                    <div>
                      <b>{isMine && !isAi ? 'You' : a.actor_name}</b> {a.summary}
                    </div>
                    <div className="sm mu">
                      {new Date(a.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                      {new Date(a.created_at).toDateString() === yestStr ? ' · Yesterday' : ''}
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </>
    );

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Activity</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd">
        <div className="seg">
          <button type="button" className={tab === 'all' ? 'on' : ''} onClick={() => setTab('all')}>All</button>
          <button type="button" className={tab === 'mine' ? 'on' : ''} onClick={() => setTab('mine')}>Mine</button>
          <button type="button" className={tab === 'team' ? 'on' : ''} onClick={() => setTab('team')}>Team &amp; AI</button>
        </div>

        {filtered.length === 0 ? (
          <EmptyState title="No activity yet" subtitle="Task, project, note, and AI actions will appear here in real time." />
        ) : (
          <>
            {renderGroup('Today', todayLogs)}
            {renderGroup('Earlier', olderLogs)}
          </>
        )}
      </div>
    </AppShell>
  );
};

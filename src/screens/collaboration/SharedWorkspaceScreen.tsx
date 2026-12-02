import React, { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { LinkIcon, TrashIcon, UserPlusIcon } from '../../components/Icons';
import { BackButton, BottomSheet, formatShortDate, getInitials, Switch } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const SharedWorkspaceScreen: React.FC = () => {
  const [searchParams, setSearchParams] = useSearchParams();
  const {
    workspaces,
    activeWorkspace,
    members,
    invitations,
    projects,
    tasks,
    inviteMember,
    revokeInvitation,
    toggleShareLink,
    switchWorkspace,
    createWorkspace,
    invokeEdgeFunction,
    refreshAll,
  } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'projects' | 'tasks' | 'members' | 'invitations'>('members');
  const [inviteOpen, setInviteOpen] = useState(false);
  const [inviteEmail, setInviteEmail] = useState('');
  const [inviteRole, setInviteRole] = useState<'editor' | 'viewer' | 'guest'>('editor');
  const [newWsOpen, setNewWsOpen] = useState(false);
  const [wsName, setWsName] = useState('');

  useEffect(() => {
    const inviteToken = searchParams.get('invite');
    const joinWsId = searchParams.get('join');
    const joinToken = searchParams.get('token');
    if (!inviteToken && !(joinWsId && joinToken)) return;

    let cancelled = false;
    (async () => {
      if (inviteToken) {
        const { data, error } = await invokeEdgeFunction<{ joinedWorkspaceId?: string }>('account-manage', {
          action: 'accept_invite',
          token: inviteToken,
        });
        if (!cancelled) {
          setSearchParams({}, { replace: true });
          if (error) {
            showToast(error, 'er');
          } else {
            await refreshAll();
            if (data?.joinedWorkspaceId) await switchWorkspace(data.joinedWorkspaceId);
            showToast('Joined shared workspace!', 'ok');
          }
        }
      } else if (joinWsId && joinToken) {
        const { data, error } = await invokeEdgeFunction<{ joinedWorkspaceId?: string }>('account-manage', {
          action: 'join_share_link',
          workspaceId: joinWsId,
          token: joinToken,
        });
        if (!cancelled) {
          setSearchParams({}, { replace: true });
          if (error) {
            showToast(error, 'er');
          } else {
            await refreshAll();
            if (data?.joinedWorkspaceId) await switchWorkspace(data.joinedWorkspaceId);
            showToast('Joined workspace via share link!', 'ok');
          }
        }
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [searchParams]);

  const pendingInvites = invitations.filter((i) => i.status === 'pending');

  const handleInvite = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!inviteEmail.trim()) return;
    const { error } = await inviteMember(inviteEmail, inviteRole);
    if (error) {
      showToast(error, 'er');
    } else {
      showToast(`Invitation created for ${inviteEmail}`, 'ok');
      setInviteEmail('');
      setInviteOpen(false);
    }
  };

  const handleCreateWs = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!wsName.trim()) return;
    await createWorkspace(wsName.trim());
    setWsName('');
    setNewWsOpen(false);
    showToast('Workspace created', 'ok');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Shared workspace</h2>
        <button type="button" className="ib" aria-label="Invite" onClick={() => setInviteOpen(true)}>
          <UserPlusIcon />
        </button>
      </div>

      <div className="bd">
        <div className="row" style={{ gap: 8 }}>
          <select
            value={activeWorkspace?.id || ''}
            onChange={(e) => switchWorkspace(e.target.value)}
            className="inp"
            style={{ minHeight: 42, fontWeight: 700 }}
          >
            {workspaces.map((w) => (
              <option key={w.id} value={w.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{w.name}</option>
            ))}
          </select>
          <button type="button" className="btn dark s" onClick={() => setNewWsOpen(true)}>+ New</button>
        </div>

        <div className="chips">
          <button type="button" className={`chip ${tab === 'projects' ? 'on' : ''}`} onClick={() => setTab('projects')}>Projects</button>
          <button type="button" className={`chip ${tab === 'tasks' ? 'on' : ''}`} onClick={() => setTab('tasks')}>Tasks</button>
          <button type="button" className={`chip ${tab === 'members' ? 'on' : ''}`} onClick={() => setTab('members')}>Members</button>
          <button type="button" className={`chip ${tab === 'invitations' ? 'on' : ''}`} onClick={() => setTab('invitations')}>
            Invitations {pendingInvites.length > 0 && <b className="tag ac">{pendingInvites.length}</b>}
          </button>
        </div>

        {tab === 'members' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {members.map((m) => (
                <div key={m.id} className="li">
                  <span
                    className="av"
                    style={{
                      width: 40,
                      height: 40,
                      background: m.role === 'owner' ? 'var(--ac)' : 'var(--s3)',
                      color: m.role === 'owner' ? 'var(--onac)' : 'var(--tx)',
                    }}
                  >
                    {getInitials(m.profile?.full_name)}
                  </span>
                  <div className="sp">
                    <div className="b">{m.profile?.full_name || 'Member'}</div>
                    <div className="sm mu">
                      {m.profile?.email || ''}
                      {m.expires_at ? ` · expires ${formatShortDate(m.expires_at)}` : ''}
                    </div>
                  </div>
                  <span className={`tag ${m.role === 'owner' ? 'ac' : m.role === 'editor' ? 'bl' : m.role === 'guest' ? 'wn' : ''}`} style={{ textTransform: 'capitalize' }}>
                    {m.role}
                  </span>
                </div>
              ))}
            </div>
          </div>
        )}

        {tab === 'projects' && (
          <div className="col">
            {projects.map((p) => (
              <Link key={p.id} className="card" to={`/projects/${p.id}`}>
                <div className="row">
                  <i className="dot" style={{ background: p.color }} />
                  <span className="b sp">{p.name}</span>
                  <span className="tag">{p.status}</span>
                </div>
              </Link>
            ))}
          </div>
        )}

        {tab === 'tasks' && (
          <div className="col">
            {tasks.slice(0, 10).map((t) => (
              <Link key={t.id} className="card" to={`/tasks/${t.id}`} style={{ padding: 12 }}>
                <div className="row">
                  <span className="b sp ell">{t.title}</span>
                  <span className="tag">{t.status.replace('_', ' ')}</span>
                </div>
              </Link>
            ))}
          </div>
        )}

        {(tab === 'members' || tab === 'invitations') && pendingInvites.length > 0 && (
          <div className="col">
            {pendingInvites.map((inv) => (
              <div key={inv.id} className="card" style={{ padding: 14 }}>
                <div className="lab">Pending invitation</div>
                <div className="row" style={{ marginTop: 8 }}>
                  <div className="sp">
                    <div className="b">{inv.email}</div>
                    <div className="sm mu" style={{ textTransform: 'capitalize' }}>
                      {inv.role} · sent {formatShortDate(inv.created_at)}
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn dark s"
                    onClick={() => {
                      navigator.clipboard?.writeText(`${window.location.origin}/workspace?invite=${inv.token}`);
                      showToast('Invite link copied to clipboard', 'ok');
                    }}
                  >
                    Copy link
                  </button>
                  <button
                    type="button"
                    className="ib"
                    style={{ width: 34, height: 34 }}
                    aria-label="Revoke invitation"
                    onClick={async () => {
                      await revokeInvitation(inv.id);
                      showToast('Invitation revoked', 'info');
                    }}
                  >
                    <TrashIcon className="ic sm mu" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}

        <div className="card" style={{ padding: 14 }}>
          <div className="row">
            <div className="ico"><LinkIcon /></div>
            <div className="sp">
              <div className="b">Shareable link</div>
              <div className="sm mu">Anyone with the link can view</div>
            </div>
            <Switch
              checked={Boolean(activeWorkspace?.shareable_link_enabled)}
              onChange={(v) => {
                toggleShareLink(v);
                if (v && activeWorkspace?.shareable_token) {
                  navigator.clipboard?.writeText(`${window.location.origin}/workspace?join=${activeWorkspace.id}&token=${activeWorkspace.shareable_token}`);
                  showToast('Shareable link enabled & copied', 'ok');
                }
              }}
            />
          </div>
        </div>
      </div>

      <BottomSheet open={inviteOpen} onClose={() => setInviteOpen(false)} title="Invite to workspace">
        <form className="col" style={{ gap: 12 }} onSubmit={handleInvite}>
          <div>
            <label className="fl">Email</label>
            <div className="inp">
              <input type="email" placeholder="teammate@example.com" value={inviteEmail} onChange={(e) => setInviteEmail(e.target.value)} required />
            </div>
          </div>
          <div>
            <label className="fl">Role</label>
            <div className="chips">
              {(['editor', 'viewer', 'guest'] as const).map((r) => (
                <button key={r} type="button" className={`chip ${inviteRole === r ? 'on' : ''}`} style={{ textTransform: 'capitalize' }} onClick={() => setInviteRole(r)}>
                  {r}
                </button>
              ))}
            </div>
          </div>
          <button type="submit" className="btn">Send invitation</button>
        </form>
      </BottomSheet>

      <BottomSheet open={newWsOpen} onClose={() => setNewWsOpen(false)} title="Create workspace">
        <form className="col" style={{ gap: 12 }} onSubmit={handleCreateWs}>
          <div className="inp">
            <input placeholder="Workspace name" value={wsName} onChange={(e) => setWsName(e.target.value)} required />
          </div>
          <button type="submit" className="btn">Create workspace</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

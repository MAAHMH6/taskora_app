import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { WarningIcon } from '../../components/Icons';
import { BackButton, Switch } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { ActionMode, AIPermissions } from '../../types/taskora';

export const AiPermissionsScreen: React.FC = () => {
  const navigate = useNavigate();
  const { aiPermissions, updateAIPermissions } = useWorkspace();
  const { showToast } = useToast();

  const [form, setForm] = useState<Partial<AIPermissions>>({
    action_mode: 'approval',
    can_read_tasks: true,
    can_create_tasks: true,
    can_edit_tasks: true,
    can_delete_tasks: false,
    can_edit_projects: true,
    can_edit_notes: true,
    can_manage_calendar: false,
    can_access_shared_workspaces: false,
  });

  useEffect(() => {
    if (aiPermissions) setForm(aiPermissions);
  }, [aiPermissions]);

  const setBool = (key: keyof AIPermissions, val: boolean) => {
    setForm((prev) => ({ ...prev, [key]: val }));
  };

  const handleSave = async () => {
    await updateAIPermissions(form);
    showToast('AI permissions saved', 'ok');
    navigate('/ai/connections');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/ai/connections" />
        <h2>AI permissions</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <div className="seg">
          {(
            [
              ['read_only', 'Read only'],
              ['approval', 'Approval'],
              ['trusted', 'Trusted'],
            ] as Array<[ActionMode, string]>
          ).map(([k, l]) => (
            <button
              key={k}
              type="button"
              className={form.action_mode === k ? 'on' : ''}
              onClick={() => setForm((prev) => ({ ...prev, action_mode: k }))}
            >
              {l}
            </button>
          ))}
        </div>

        <p className="sm mu">
          AI proposes changes and you approve them first. Permissions are enforced by the Taskora backend.
        </p>

        <div className="card" style={{ padding: '4px 16px' }}>
          <div className="list">
            <div className="li"><div className="sp b">Read tasks and projects</div><Switch checked={Boolean(form.can_read_tasks)} onChange={(v) => setBool('can_read_tasks', v)} /></div>
            <div className="li"><div className="sp b">Create tasks and subtasks</div><Switch checked={Boolean(form.can_create_tasks)} onChange={(v) => setBool('can_create_tasks', v)} /></div>
            <div className="li"><div className="sp b">Edit existing tasks</div><Switch checked={Boolean(form.can_edit_tasks)} onChange={(v) => setBool('can_edit_tasks', v)} /></div>
            <div className="li"><div className="sp b">Delete tasks</div><Switch checked={Boolean(form.can_delete_tasks)} onChange={(v) => setBool('can_delete_tasks', v)} /></div>
            <div className="li"><div className="sp b">Edit projects</div><Switch checked={Boolean(form.can_edit_projects)} onChange={(v) => setBool('can_edit_projects', v)} /></div>
            <div className="li"><div className="sp b">Edit notes</div><Switch checked={Boolean(form.can_edit_notes)} onChange={(v) => setBool('can_edit_notes', v)} /></div>
            <div className="li"><div className="sp b">Manage calendar</div><Switch checked={Boolean(form.can_manage_calendar)} onChange={(v) => setBool('can_manage_calendar', v)} /></div>
            <div className="li">
              <div className="sp">
                <div className="b">Access shared workspaces</div>
                <div className="sm mu">Needs owner approval</div>
              </div>
              <Switch checked={Boolean(form.can_access_shared_workspaces)} onChange={(v) => setBool('can_access_shared_workspaces', v)} />
            </div>
          </div>
        </div>

        <div className="card" style={{ padding: '12px 14px', background: 'var(--s2)', border: 0 }}>
          <div className="row">
            <WarningIcon className="ic sm wn" />
            <p className="sm" style={{ color: 'var(--tx)' }}>
              Even in Trusted mode, deleting projects or files always needs your confirmation.
            </p>
          </div>
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleSave}>
          Save permissions
        </button>
      </div>
    </AppShell>
  );
};

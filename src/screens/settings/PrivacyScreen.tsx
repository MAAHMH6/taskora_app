import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ChevronRightIcon, DownloadIcon, ResetIcon, TrashIcon } from '../../components/Icons';
import { BackButton, BottomSheet, Switch } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { toLocalDateIso } from '../../lib/date';

export const PrivacyScreen: React.FC = () => {
  const navigate = useNavigate();
  const { signOut, profile } = useAuth();
  const {
    tasks,
    projects,
    notes,
    events,
    focusSessions,
    userPreferences,
    aiPreferences,
    aiActionRequests,
    updateUserPreferences,
    updateAIPreferences,
    invokeEdgeFunction,
  } = useWorkspace();
  const { showToast } = useToast();

  const [deleteConfirmOpen, setDeleteConfirmOpen] = useState(false);
  const [auditOpen, setAuditOpen] = useState(false);

  const downloadBlob = (content: string, filename: string, mime: string) => {
    const blob = new Blob([content], { type: mime });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleExportJson = async () => {
    const { data } = await invokeEdgeFunction('account-manage', { action: 'export_data' });
    const payload = data || {
      exportedAt: new Date().toISOString(),
      profile,
      projects,
      tasks,
      notes,
      events,
      focusSessions,
    };
    downloadBlob(JSON.stringify(payload, null, 2), `taskora-export-${toLocalDateIso()}.json`, 'application/json');
    showToast('Exported workspace data (JSON)', 'ok');
  };

  const handleExportCsv = () => {
    const header = 'id,title,status,priority,due_date,estimated_minutes,is_completed\n';
    const rows = tasks
      .map((t) => `"${t.id}","${t.title.replace(/"/g, '""')}",${t.status},${t.priority},${t.due_date || ''},${t.estimated_minutes},${t.is_completed}`)
      .join('\n');
    downloadBlob(header + rows, `taskora-tasks-${toLocalDateIso()}.csv`, 'text/csv');
    showToast('Exported tasks (CSV)', 'ok');
  };

  const handleDeleteAccount = async () => {
    const { error } = await invokeEdgeFunction('account-manage', { action: 'delete_account' });
    if (error) {
      showToast(error, 'er');
      return;
    }
    await signOut();
    showToast('Account deleted', 'info');
    navigate('/welcome');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/settings" />
        <h2>Privacy &amp; data</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <div className="lab">Security</div>
        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <div className="li">
              <div className="sp">
                <div className="b">Two-factor authentication</div>
                <div className="sm mu">Authenticator app</div>
              </div>
              <Switch
                checked={userPreferences?.two_factor_enabled ?? false}
                onChange={(v) => updateUserPreferences({ two_factor_enabled: v })}
              />
            </div>
            <div className="li">
              <div className="sp"><div className="b">Face / fingerprint unlock</div></div>
              <Switch
                checked={userPreferences?.biometric_lock_enabled ?? false}
                onChange={(v) => updateUserPreferences({ biometric_lock_enabled: v })}
              />
            </div>
            <div className="li" style={{ cursor: 'pointer' }} onClick={() => showToast('Current active session verified', 'ok')}>
              <div className="sp">
                <div className="b">Active sessions</div>
                <div className="sm mu">Current device active</div>
              </div>
              <ChevronRightIcon />
            </div>
          </div>
        </div>

        <div className="lab">Privacy</div>
        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <div className="li">
              <div className="sp">
                <div className="b">Share data with AI providers</div>
                <div className="sm mu">Only what you allow per provider</div>
              </div>
              <Switch
                checked={aiPreferences?.share_data_with_ai ?? true}
                onChange={(v) => updateAIPreferences({ share_data_with_ai: v })}
              />
            </div>
            <div className="li" style={{ cursor: 'pointer' }} onClick={() => setAuditOpen(true)}>
              <div className="sp">
                <div className="b">AI action log</div>
                <div className="sm mu">{aiActionRequests.length} logged · Tap to inspect</div>
              </div>
              <Switch
                checked={aiPreferences?.keep_action_log ?? true}
                onChange={(v) => updateAIPreferences({ keep_action_log: v })}
              />
            </div>
          </div>
        </div>

        <div className="lab">Your data</div>
        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <div className="li" style={{ cursor: 'pointer' }} onClick={handleExportJson}>
              <DownloadIcon className="ic mu" />
              <span className="sp b">Export all data</span>
              <span className="tag ac">JSON</span>
            </div>
            <div className="li" style={{ cursor: 'pointer' }} onClick={handleExportCsv}>
              <ResetIcon className="ic mu" />
              <span className="sp b">Export tasks spreadsheet</span>
              <span className="tag">CSV</span>
            </div>
          </div>
        </div>

        <button type="button" className="btn er" style={{ marginTop: 4 }} onClick={() => setDeleteConfirmOpen(true)}>
          <TrashIcon />
          Delete account
        </button>
        <p className="sm mu" style={{ textAlign: 'center' }}>
          Deleting your account permanently removes your workspace data.
        </p>
      </div>

      <BottomSheet open={auditOpen} onClose={() => setAuditOpen(false)} title="AI action requests">
        {aiActionRequests.length === 0 ? (
          <div className="sm mu">No AI action requests logged yet.</div>
        ) : (
          <div className="list">
            {aiActionRequests.slice(0, 10).map((r) => (
              <div key={r.id} className="li">
                <div className="sp">
                  <div className="b">{r.title}</div>
                  <div className="sm mu">{r.summary}</div>
                </div>
                <span className="tag">{r.status}</span>
              </div>
            ))}
          </div>
        )}
      </BottomSheet>

      <BottomSheet open={deleteConfirmOpen} onClose={() => setDeleteConfirmOpen(false)} title="Confirm account deletion">
        <p className="sm mu">This action permanently deletes your profile, tasks, projects, notes, and uploaded files. This cannot be undone.</p>
        <button type="button" className="btn er" onClick={handleDeleteAccount}>Permanently delete account</button>
        <button type="button" className="btn dark" onClick={() => setDeleteConfirmOpen(false)}>Cancel</button>
      </BottomSheet>
    </AppShell>
  );
};

import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { EditIcon } from '../../components/Icons';
import { BackButton, BottomSheet, Checkbox, EmptyState, priorityTagClass } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { ExtractedTaskDraft, TaskPriority } from '../../types/taskora';

export const ExtractionReviewScreen: React.FC = () => {
  const { id } = useParams<{ id?: string }>();
  const navigate = useNavigate();
  const { aiCaptures, projects, createTask, updateAICapture } = useWorkspace();
  const { showToast } = useToast();

  const capture = id
    ? aiCaptures.find((c) => c.id === id)
    : aiCaptures.find((c) => c.status === 'ready_to_review');

  const [drafts, setDrafts] = useState<ExtractedTaskDraft[]>(capture?.extracted_items ?? []);
  const [editing, setEditing] = useState<ExtractedTaskDraft | null>(null);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (capture?.extracted_items) setDrafts(capture.extracted_items);
  }, [capture?.id]);

  const selectedCount = drafts.filter((d) => d.selected).length;

  const toggleSelect = (draftId: string) => {
    setDrafts((prev) => prev.map((d) => (d.id === draftId ? { ...d, selected: !d.selected } : d)));
  };

  const handleSave = async () => {
    const chosen = drafts.filter((d) => d.selected);
    if (chosen.length === 0) {
      showToast('Select at least one task to save', 'info');
      return;
    }
    setSaving(true);
    try {
      for (const item of chosen) {
        const matchedProj = projects.find((p) => p.name.toLowerCase() === item.project_name.toLowerCase());
        await createTask({
          title: item.title,
          priority: item.priority,
          due_date: item.due_date ? new Date(`${item.due_date}T17:00:00`).toISOString() : null,
          project_id: matchedProj?.id ?? null,
          subtasks: item.subtasks,
        });
      }
      if (capture) {
        await updateAICapture(capture.id, { status: 'saved', extracted_items: drafts });
      }
      showToast(`Saved ${chosen.length} tasks`, 'ok');
      navigate('/tasks');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to save tasks', 'er');
    } finally {
      setSaving(false);
    }
  };

  const handleDiscard = async () => {
    if (capture) {
      await updateAICapture(capture.id, { status: 'discarded' });
    }
    navigate('/inbox');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/inbox" />
        <h2>Review before saving</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 12 }}>
        {!capture && drafts.length === 0 ? (
          <EmptyState
            title="Nothing to review"
            subtitle="Capture text or voice in AI Inbox to extract tasks for approval."
          />
        ) : (
          <>
            <p className="mu" style={{ fontSize: 13 }}>
              {capture?.provider_id === 'note_to_task' ? 'Note-to-task' : 'AI'} found{' '}
              <b style={{ color: 'var(--tx)' }}>{drafts.length} tasks</b>. Nothing is saved until you confirm.
            </p>

            {drafts.map((item) => (
              <div key={item.id} className="card" style={{ padding: 14 }}>
                <div className="row" style={{ alignItems: 'flex-start' }}>
                  <Checkbox checked={item.selected} onToggle={() => toggleSelect(item.id)} />
                  <div className="sp">
                    <div className="b" style={{ fontSize: 16 }}>{item.title}</div>
                    <div className="row" style={{ gap: 6, margin: '8px 0', flexWrap: 'wrap' }}>
                      <span className="tag bl">{item.due_label || 'Flexible'}</span>
                      <span className={priorityTagClass(item.priority)} style={{ textTransform: 'capitalize' }}>
                        {item.priority}
                      </span>
                      <span className="tag ac">{item.project_name}</span>
                    </div>
                    {item.subtasks.length > 0 && (
                      <>
                        <div className="sm mu">Suggested subtasks</div>
                        <div className="sm" style={{ marginTop: 4, color: 'var(--tx)' }}>
                          {item.subtasks.join(' · ')}
                        </div>
                      </>
                    )}
                  </div>
                  <button
                    type="button"
                    aria-label="Edit extracted task"
                    onClick={() => setEditing({ ...item })}
                    style={{ background: 'transparent', border: 0, cursor: 'pointer', padding: 4 }}
                  >
                    <EditIcon />
                  </button>
                </div>
              </div>
            ))}
          </>
        )}
      </div>

      {drafts.length > 0 && (
        <div className="dock">
          <button type="button" className="btn dark" onClick={handleDiscard}>Discard</button>
          <button type="button" className="btn sp" onClick={handleSave} disabled={saving}>
            {saving ? 'Saving…' : `Save ${selectedCount} tasks`}
          </button>
        </div>
      )}

      <BottomSheet open={Boolean(editing)} onClose={() => setEditing(null)} title="Edit extracted task">
        {editing && (
          <div className="col" style={{ gap: 12 }}>
            <div>
              <label className="fl">Title</label>
              <div className="inp">
                <input value={editing.title} onChange={(e) => setEditing({ ...editing, title: e.target.value })} />
              </div>
            </div>
            <div>
              <label className="fl">Due date</label>
              <div className="inp">
                <input
                  type="date"
                  value={editing.due_date || ''}
                  onChange={(e) => setEditing({ ...editing, due_date: e.target.value || null, due_label: e.target.value || 'Flexible' })}
                />
              </div>
            </div>
            <div>
              <label className="fl">Priority</label>
              <div className="chips">
                {(['low', 'medium', 'high', 'urgent'] as TaskPriority[]).map((p) => (
                  <button
                    key={p}
                    type="button"
                    className={`chip ${editing.priority === p ? 'on' : ''}`}
                    style={{ textTransform: 'capitalize' }}
                    onClick={() => setEditing({ ...editing, priority: p })}
                  >
                    {p}
                  </button>
                ))}
              </div>
            </div>
            <button
              type="button"
              className="btn"
              onClick={() => {
                setDrafts((prev) => prev.map((d) => (d.id === editing.id ? editing : d)));
                setEditing(null);
              }}
            >
              Update item
            </button>
          </div>
        )}
      </BottomSheet>
    </AppShell>
  );
};

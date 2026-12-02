import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ClockIcon, FileDocIcon, PinIcon, SparkleIcon, TrashIcon } from '../../components/Icons';
import { BackButton, BottomSheet, Checkbox, formatShortDate } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { ChecklistItem } from '../../types/taskora';

export const NoteEditorScreen: React.FC = () => {
  const { id } = useParams<{ id?: string }>();
  const isNew = !id || id === 'new';
  const navigate = useNavigate();
  const { activeWorkspace, notes, projects, folders, saveNote, deleteNote, invokeEdgeFunction, createAICapture } = useWorkspace();
  const { showToast } = useToast();

  const existing = !isNew ? notes.find((n) => n.id === id) : undefined;

  const [title, setTitle] = useState(existing?.title || '');
  const [content, setContent] = useState(existing?.content || '');
  const [checklist, setChecklist] = useState<ChecklistItem[]>(existing?.checklist_items || []);
  const [isPinned, setIsPinned] = useState(existing?.is_pinned || false);
  const [isArchived, setIsArchived] = useState(existing?.is_archived || false);
  const [projectId, setProjectId] = useState<string>(existing?.project_id || '');
  const [folderId, setFolderId] = useState<string>(existing?.folder_id || '');
  const [aiSummary, setAiSummary] = useState<string | null>(existing?.ai_summary ?? null);
  const [newCheckText, setNewCheckText] = useState('');
  const [historyOpen, setHistoryOpen] = useState(false);
  const [saving, setSaving] = useState(false);
  const [summarizing, setSummarizing] = useState(false);

  useEffect(() => {
    if (existing) {
      setTitle(existing.title);
      setContent(existing.content);
      setChecklist(existing.checklist_items ?? []);
      setIsPinned(existing.is_pinned);
      setIsArchived(existing.is_archived);
      setProjectId(existing.project_id || '');
      setFolderId(existing.folder_id || '');
      setAiSummary(existing.ai_summary ?? null);
    }
  }, [existing?.id]);

  const handleSave = async () => {
    setSaving(true);
    try {
      const saved = await saveNote({
        id: existing?.id,
        title: title.trim() || 'Untitled note',
        content,
        checklist_items: checklist,
        is_pinned: isPinned,
        is_archived: isArchived,
        project_id: projectId || null,
        folder_id: folderId || null,
        ai_summary: aiSummary,
      });
      showToast('Note saved', 'ok');
      if (isNew && saved) navigate(`/notes/${saved.id}`, { replace: true });
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Save failed', 'er');
    } finally {
      setSaving(false);
    }
  };

  const handleSummarize = async () => {
    setSummarizing(true);
    const bodyText = `${content}\n${checklist.map((c) => `- [${c.checked ? 'x' : ' '}] ${c.text}`).join('\n')}`.trim();
    const { data, error } = await invokeEdgeFunction<{ summary: string }>('ai-gateway', {
      mode: 'summarize_note',
      workspaceId: activeWorkspace?.id,
      title,
      content: bodyText,
    });
    setSummarizing(false);
    if (!error && data?.summary) {
      setAiSummary(data.summary);
      showToast('AI summary updated', 'ok');
    } else {
      const openItems = checklist.filter((c) => !c.checked).map((c) => c.text);
      setAiSummary(
        openItems.length > 0
          ? `${openItems.length} open checklist items: ${openItems.slice(0, 4).join(', ')}.`
          : content.slice(0, 140) || 'Note ready for review.'
      );
      showToast('Generated local summary', 'info');
    }
  };

  const handleConvertToTasks = async () => {
    const unchecked = checklist.filter((c) => !c.checked);
    const items = unchecked.length > 0
      ? unchecked.map((c, idx) => ({
          id: `n2t-${idx}`,
          selected: true,
          title: c.text,
          due_date: null,
          due_label: 'This week',
          priority: 'medium' as const,
          project_name: projects.find((p) => p.id === projectId)?.name || 'Personal',
          subtasks: [],
        }))
      : content
          .split('\n')
          .map((s) => s.replace(/^[-*]\s*/, '').trim())
          .filter(Boolean)
          .slice(0, 6)
          .map((line, idx) => ({
            id: `n2t-${idx}`,
            selected: true,
            title: line,
            due_date: null,
            due_label: 'This week',
            priority: 'medium' as const,
            project_name: projects.find((p) => p.id === projectId)?.name || 'Personal',
            subtasks: [],
          }));

    if (items.length === 0) {
      showToast('Add checklist items or note lines first', 'info');
      return;
    }

    const cap = await createAICapture({
      capture_type: 'text',
      raw_text: `${title}\n${content}`,
      status: 'ready_to_review',
      extracted_items: items,
      provider_id: 'note_to_task',
    });
    navigate(cap ? `/inbox/review/${cap.id}` : '/inbox/review');
  };

  const addChecklistItem = () => {
    if (!newCheckText.trim()) return;
    setChecklist((prev) => [...prev, { id: `${Date.now()}`, text: newCheckText.trim(), checked: false }]);
    setNewCheckText('');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/notes" />
        <span className="sp" />
        <button type="button" className="ib" aria-label="Version history" onClick={() => setHistoryOpen(true)}>
          <ClockIcon />
        </button>
        <button
          type="button"
          className="ib"
          aria-label="Pin"
          style={isPinned ? { color: 'var(--ac)' } : undefined}
          onClick={() => setIsPinned((p) => !p)}
        >
          <PinIcon />
        </button>
        {existing && (
          <button
            type="button"
            className="ib"
            aria-label="Delete note"
            onClick={async () => {
              await deleteNote(existing.id);
              showToast('Note deleted', 'ok');
              navigate('/notes');
            }}
          >
            <TrashIcon />
          </button>
        )}
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <div className="row" style={{ gap: 6, flexWrap: 'wrap' }}>
          <select
            value={projectId}
            onChange={(e) => setProjectId(e.target.value)}
            className="tag ac"
            style={{ border: 0, cursor: 'pointer' }}
          >
            <option value="" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Personal</option>
            {projects.map((p) => (
              <option key={p.id} value={p.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{p.name}</option>
            ))}
          </select>
          <select
            value={folderId}
            onChange={(e) => setFolderId(e.target.value)}
            className="tag"
            style={{ border: 0, cursor: 'pointer' }}
          >
            <option value="" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>No folder</option>
            {folders.map((f) => (
              <option key={f.id} value={f.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{f.name}</option>
            ))}
          </select>
          <button
            type="button"
            className="tag"
            style={{ border: 0, cursor: 'pointer' }}
            onClick={() => setIsArchived((a) => !a)}
          >
            {isArchived ? 'Archived' : 'Archive'}
          </button>
          {existing && <span className="sm mu">Edited {formatShortDate(existing.updated_at)}</span>}
        </div>

        <input
          type="text"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          placeholder="Note title"
          style={{
            fontSize: 28,
            fontWeight: 800,
            letterSpacing: '-0.02em',
            background: 'transparent',
            border: 0,
            outline: 'none',
            color: 'var(--tx)',
          }}
        />

        <div className="card" style={{ background: 'var(--s2)', border: 0, padding: '12px 14px' }}>
          <div className="sec">
            <div className="row" style={{ gap: 8 }}>
              <SparkleIcon className="ic sm ac" />
              <span className="lab ac">AI summary</span>
            </div>
            <button
              type="button"
              className="sm ac b"
              style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
              onClick={handleSummarize}
              disabled={summarizing}
            >
              {summarizing ? 'Summarizing…' : 'Summarize'}
            </button>
          </div>
          <p className="sm" style={{ marginTop: 6, color: 'var(--tx)' }}>
            {aiSummary || 'Tap Summarize to generate an AI overview of this note.'}
          </p>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {checklist.map((item) => (
            <div key={item.id} className="row" style={{ alignItems: 'center' }}>
              <Checkbox
                checked={item.checked}
                size={20}
                onToggle={() =>
                  setChecklist((prev) => prev.map((c) => (c.id === item.id ? { ...c, checked: !c.checked } : c)))
                }
              />
              <span className="sp" style={item.checked ? { color: 'var(--mu)', textDecoration: 'line-through' } : undefined}>
                {item.text}
              </span>
            </div>
          ))}
          <div className="row" style={{ gap: 8 }}>
            <input
              type="text"
              placeholder="+ Add checklist item…"
              value={newCheckText}
              onChange={(e) => setNewCheckText(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'Enter') {
                  e.preventDefault();
                  addChecklistItem();
                }
              }}
              style={{ background: 'transparent', border: 0, outline: 'none', color: 'var(--tx)', flex: 1, fontSize: 14 }}
            />
            {newCheckText.trim() && (
              <button type="button" className="tag ac" style={{ border: 0, cursor: 'pointer' }} onClick={addChecklistItem}>
                Add
              </button>
            )}
          </div>
        </div>

        <textarea
          rows={6}
          placeholder="Write your note here…"
          value={content}
          onChange={(e) => setContent(e.target.value)}
          style={{
            background: 'transparent',
            border: 0,
            outline: 'none',
            color: 'var(--tx)',
            fontSize: 15,
            lineHeight: 1.65,
            resize: 'vertical',
          }}
        />
      </div>

      <div className="dock" style={{ flexDirection: 'column', alignItems: 'stretch', gap: 10, paddingBottom: 20 }}>
        <button
          type="button"
          className="btn ghost s"
          style={{ borderColor: 'color-mix(in srgb, var(--ac) 50%, transparent)', color: 'var(--ac)' }}
          onClick={handleConvertToTasks}
        >
          <SparkleIcon className="ic sm" />
          Convert unchecked items to tasks
        </button>
        <div className="row" style={{ justifyContent: 'space-between' }}>
          <div className="row" style={{ gap: 16, color: 'var(--mu)' }}>
            <button type="button" onClick={() => setContent((c) => `${c}**bold** `)} style={{ background: 'transparent', border: 0, color: 'inherit', fontWeight: 800, cursor: 'pointer' }}>B</button>
            <button type="button" onClick={() => setContent((c) => `${c}*italic* `)} style={{ background: 'transparent', border: 0, color: 'inherit', fontStyle: 'italic', cursor: 'pointer' }}>I</button>
            <button type="button" onClick={() => setContent((c) => `${c}\n- `)} style={{ background: 'transparent', border: 0, color: 'inherit', cursor: 'pointer' }}>• List</button>
            <button type="button" onClick={() => navigate('/files')} style={{ background: 'transparent', border: 0, color: 'inherit', cursor: 'pointer' }}><FileDocIcon className="ic sm" /></button>
          </div>
          <button type="button" className="btn s" onClick={handleSave} disabled={saving}>
            {saving ? 'Saving…' : 'Save'}
          </button>
        </div>
      </div>

      <BottomSheet open={historyOpen} onClose={() => setHistoryOpen(false)} title="Version history">
        {(existing?.version_history ?? []).length === 0 ? (
          <div className="sm mu">No previous versions saved yet.</div>
        ) : (
          <div className="list">
            {existing!.version_history.map((v, i) => (
              <div key={i} className="li" style={{ cursor: 'pointer' }} onClick={() => { setTitle(v.title); setContent(v.content); setHistoryOpen(false); }}>
                <div className="sp">
                  <div className="b">{v.title}</div>
                  <div className="sm mu">{new Date(v.saved_at).toLocaleString()}</div>
                </div>
                <span className="tag ac">Restore</span>
              </div>
            ))}
          </div>
        )}
      </BottomSheet>
    </AppShell>
  );
};

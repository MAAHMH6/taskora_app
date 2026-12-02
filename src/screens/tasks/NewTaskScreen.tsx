import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import {
  BellIcon,
  CalendarIcon,
  ChevronRightIcon,
  ClockIcon,
  FolderIcon,
  RepeatIcon,
  SparkleIcon,
} from '../../components/Icons';
import { BackButton, BottomSheet } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { toLocalDateIso } from '../../lib/date';
import type { TaskPriority } from '../../types/taskora';

export const NewTaskScreen: React.FC = () => {
  const navigate = useNavigate();
  const { projects, activeWorkspace, createTask, saveTaskTags, createReminder, invokeEdgeFunction } = useWorkspace();
  const { showToast } = useToast();

  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [priority, setPriority] = useState<TaskPriority>('medium');
  const [projectId, setProjectId] = useState<string | null>(projects[0]?.id ?? null);
  const [dueDate, setDueDate] = useState(() => {
    const tomorrow = new Date();
    tomorrow.setDate(tomorrow.getDate() + 1);
    return toLocalDateIso(tomorrow);
  });
  const [estimatedMinutes, setEstimatedMinutes] = useState(60);
  const [reminderLabel, setReminderLabel] = useState('1 day before');
  const [repeatRule, setRepeatRule] = useState('never');
  const [tags, setTags] = useState<string[]>([]);
  const [newTag, setNewTag] = useState('');
  const [suggestedSubtasks, setSuggestedSubtasks] = useState<string[]>([]);
  const [suggesting, setSuggesting] = useState(false);
  const [saving, setSaving] = useState(false);

  const [pickerSheet, setPickerSheet] = useState<'project' | 'date' | 'estimate' | 'reminder' | 'repeat' | 'tag' | null>(null);

  const selectedProject = projects.find((p) => p.id === projectId);

  const handleSuggestSubtasks = async () => {
    if (!title.trim()) {
      showToast('Enter a task title first', 'info');
      return;
    }
    setSuggesting(true);
    const { data, error } = await invokeEdgeFunction<{ subtasks: string[] }>('ai-gateway', {
      mode: 'suggest_subtasks',
      workspaceId: activeWorkspace?.id,
      title,
      description,
    });
    setSuggesting(false);

    if (error || !data?.subtasks?.length) {
      // Helpful fallback breakdown if edge function isn't configured with an AI key yet
      setSuggestedSubtasks([
        `Outline requirements for "${title.trim()}"`,
        'Complete core execution steps',
        'Review & finalize deliverable',
      ]);
      showToast(error ? 'AI not configured yet — added starter subtasks' : 'Suggested subtasks added', 'info');
    } else {
      setSuggestedSubtasks(data.subtasks);
      showToast(`AI suggested ${data.subtasks.length} subtasks`, 'ok');
    }
  };

  const handleCreate = async () => {
    if (!title.trim()) {
      showToast('Please enter a task title', 'er');
      return;
    }
    setSaving(true);
    try {
      const dueIso = dueDate ? new Date(`${dueDate}T17:00:00`).toISOString() : null;
      const created = await createTask({
        title: title.trim(),
        description: description.trim(),
        priority,
        project_id: projectId,
        due_date: dueIso,
        estimated_minutes: estimatedMinutes,
        repeat_rule: repeatRule,
        subtasks: suggestedSubtasks,
      });
      if (created) {
        if (tags.length > 0) {
          await saveTaskTags(created.id, tags);
        }
        if (dueIso && reminderLabel !== 'None') {
          const offsetMap: Record<string, number> = {
            'At due time': 0,
            '15 min before': 15 * 60000,
            '1 hour before': 60 * 60000,
            '1 day before': 24 * 60 * 60000,
          };
          const remindAt = new Date(new Date(dueIso).getTime() - (offsetMap[reminderLabel] ?? 0)).toISOString();
          await createReminder({ taskId: created.id, remindAt, label: reminderLabel });
        }
      }
      showToast('Task created', 'ok');
      navigate(created ? `/tasks/${created.id}` : '/tasks');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to create task', 'er');
    } finally {
      setSaving(false);
    }
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/tasks" close label="Close" />
        <h2>New task</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="inp" style={{ fontSize: 18, fontWeight: 700 }}>
          <input
            type="text"
            placeholder="What needs to get done?"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
          />
        </div>

        <div className="inp ta" style={{ minHeight: 76 }}>
          <textarea
            rows={2}
            placeholder="Add a description…"
            value={description}
            onChange={(e) => setDescription(e.target.value)}
          />
        </div>

        <div>
          <span className="fl">Priority</span>
          <div className="chips">
            {(['low', 'medium', 'high', 'urgent'] as TaskPriority[]).map((p) => (
              <button
                key={p}
                type="button"
                className={`chip ${priority === p ? 'on' : ''}`}
                style={{ textTransform: 'capitalize' }}
                onClick={() => setPriority(p)}
              >
                {p}
              </button>
            ))}
          </div>
        </div>

        <div className="list card" style={{ padding: '2px 16px' }}>
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPickerSheet('project')}>
            <FolderIcon className="ic mu" />
            <span className="sp">Project</span>
            <span className="b">{selectedProject?.name || 'None'}</span>
            <ChevronRightIcon />
          </div>
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPickerSheet('date')}>
            <CalendarIcon className="ic mu" />
            <span className="sp">Deadline</span>
            <span className="b">{dueDate || 'None'}</span>
            <ChevronRightIcon />
          </div>
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPickerSheet('estimate')}>
            <ClockIcon className="ic mu" />
            <span className="sp">Estimated time</span>
            <span className="b">{estimatedMinutes >= 60 ? `${estimatedMinutes / 60} h` : `${estimatedMinutes} m`}</span>
            <ChevronRightIcon />
          </div>
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPickerSheet('reminder')}>
            <BellIcon className="ic mu" />
            <span className="sp">Reminder</span>
            <span className="b">{reminderLabel}</span>
            <ChevronRightIcon />
          </div>
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPickerSheet('repeat')}>
            <RepeatIcon className="ic mu" />
            <span className="sp">Repeat</span>
            <span className={repeatRule === 'never' ? 'mu' : 'b'} style={{ textTransform: 'capitalize' }}>{repeatRule}</span>
            <ChevronRightIcon />
          </div>
        </div>

        <div className="row" style={{ gap: 6, flexWrap: 'wrap' }}>
          {tags.map((tag) => (
            <span key={tag} className="tag ac" style={{ cursor: 'pointer' }} onClick={() => setTags((prev) => prev.filter((t) => t !== tag))}>
              #{tag} ×
            </span>
          ))}
          <button type="button" className="tag mu" style={{ border: 0, cursor: 'pointer' }} onClick={() => setPickerSheet('tag')}>
            + tag
          </button>
        </div>

        {suggestedSubtasks.length > 0 && (
          <div className="card" style={{ padding: 12 }}>
            <div className="lab" style={{ marginBottom: 6 }}>Subtasks ({suggestedSubtasks.length})</div>
            {suggestedSubtasks.map((st, idx) => (
              <div key={idx} className="row sm" style={{ padding: '4px 0' }}>
                <span className="dot" />
                <span className="sp">{st}</span>
                <button
                  type="button"
                  className="sm mu"
                  style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
                  onClick={() => setSuggestedSubtasks((prev) => prev.filter((_, i) => i !== idx))}
                >
                  Remove
                </button>
              </div>
            ))}
          </div>
        )}

        <button
          type="button"
          className="btn ghost"
          style={{ borderColor: 'color-mix(in srgb, var(--ac) 50%, transparent)', color: 'var(--ac)' }}
          onClick={handleSuggestSubtasks}
          disabled={suggesting}
        >
          <SparkleIcon />
          {suggesting ? 'Generating subtasks…' : 'Suggest subtasks with AI'}
        </button>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleCreate} disabled={saving}>
          {saving ? 'Creating…' : 'Create task'}
        </button>
      </div>

      <BottomSheet open={pickerSheet === 'project'} onClose={() => setPickerSheet(null)} title="Select project">
        <div className="list">
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => { setProjectId(null); setPickerSheet(null); }}>
            <span className="sp b">No project</span>
          </div>
          {projects.map((p) => (
            <div key={p.id} className="li" style={{ cursor: 'pointer' }} onClick={() => { setProjectId(p.id); setPickerSheet(null); }}>
              <i className="dot" style={{ background: p.color }} />
              <span className="sp b">{p.name}</span>
            </div>
          ))}
        </div>
      </BottomSheet>

      <BottomSheet open={pickerSheet === 'date'} onClose={() => setPickerSheet(null)} title="Deadline">
        <div className="inp">
          <input type="date" value={dueDate} onChange={(e) => setDueDate(e.target.value)} />
        </div>
        <button type="button" className="btn" onClick={() => setPickerSheet(null)}>Done</button>
      </BottomSheet>

      <BottomSheet open={pickerSheet === 'estimate'} onClose={() => setPickerSheet(null)} title="Estimated duration">
        <div className="chips">
          {[15, 30, 45, 60, 120, 180].map((m) => (
            <button key={m} type="button" className={`chip ${estimatedMinutes === m ? 'on' : ''}`} onClick={() => { setEstimatedMinutes(m); setPickerSheet(null); }}>
              {m >= 60 ? `${m / 60} h` : `${m} min`}
            </button>
          ))}
        </div>
      </BottomSheet>

      <BottomSheet open={pickerSheet === 'reminder'} onClose={() => setPickerSheet(null)} title="Reminder">
        <div className="chips">
          {['At due time', '15 min before', '1 hour before', '1 day before', 'None'].map((r) => (
            <button key={r} type="button" className={`chip ${reminderLabel === r ? 'on' : ''}`} onClick={() => { setReminderLabel(r); setPickerSheet(null); }}>
              {r}
            </button>
          ))}
        </div>
      </BottomSheet>

      <BottomSheet open={pickerSheet === 'repeat'} onClose={() => setPickerSheet(null)} title="Repeat">
        <div className="chips">
          {['never', 'daily', 'weekdays', 'weekly', 'monthly'].map((r) => (
            <button key={r} type="button" className={`chip ${repeatRule === r ? 'on' : ''}`} style={{ textTransform: 'capitalize' }} onClick={() => { setRepeatRule(r); setPickerSheet(null); }}>
              {r}
            </button>
          ))}
        </div>
      </BottomSheet>

      <BottomSheet open={pickerSheet === 'tag'} onClose={() => setPickerSheet(null)} title="Add tag">
        <div className="row">
          <div className="inp sp">
            <input
              placeholder="e.g. outreach"
              value={newTag}
              onChange={(e) => setNewTag(e.target.value)}
            />
          </div>
          <button
            type="button"
            className="btn s"
            onClick={() => {
              if (newTag.trim()) setTags((prev) => [...prev, newTag.trim().replace(/^#/, '')]);
              setNewTag('');
              setPickerSheet(null);
            }}
          >
            Add
          </button>
        </div>
      </BottomSheet>
    </AppShell>
  );
};

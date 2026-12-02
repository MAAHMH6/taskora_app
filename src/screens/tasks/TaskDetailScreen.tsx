import React, { useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { BellIcon, FileDocIcon, MoreDotsIcon, PlayIcon, PlusIcon, SparkleIcon, TrashIcon } from '../../components/Icons';
import { BackButton, BottomSheet, Checkbox, EmptyState, formatShortDate, priorityTagClass } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { supabase } from '../../lib/supabase';

export const TaskDetailScreen: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const {
    activeWorkspace,
    tasks,
    projects,
    attachments,
    updateTask,
    deleteTask,
    toggleTaskComplete,
    addSubtask,
    toggleSubtask,
    uploadFile,
  } = useWorkspace();
  const { showToast } = useToast();

  const task = tasks.find((t) => t.id === id);
  const project = task?.project_id ? projects.find((p) => p.id === task.project_id) : null;
  const taskFiles = attachments.filter((a) => a.task_id === id);

  const [newSubtask, setNewSubtask] = useState('');
  const [menuOpen, setMenuOpen] = useState(false);
  const [editOpen, setEditOpen] = useState(false);
  const [editTitle, setEditTitle] = useState('');
  const [editDesc, setEditDesc] = useState('');
  const [editPriority, setEditPriority] = useState('medium');
  const [editStatus, setEditStatus] = useState('todo');
  const [editDue, setEditDue] = useState('');
  const [editEst, setEditEst] = useState('30');
  const [comments, setComments] = useState<Array<{ id: string; body: string; created_at: string }>>([]);
  const [commentText, setCommentText] = useState('');

  useEffect(() => {
    if (!supabase || !id) return;
    supabase
      .from('comments')
      .select('id, body, created_at')
      .eq('task_id', id)
      .order('created_at', { ascending: true })
      .then(({ data }) => {
        if (data) setComments(data);
      });
  }, [id]);

  if (!task) {
    return (
      <AppShell>
        <div className="top">
          <BackButton to="/tasks" />
          <h2>Task</h2>
          <span style={{ width: 44 }} />
        </div>
        <div className="bd">
          <EmptyState title="Task not found" subtitle="It may have been deleted or moved." action={<Link className="btn s" to="/tasks">Back to tasks</Link>} />
        </div>
      </AppShell>
    );
  }

  const subtasks = task.subtasks ?? [];
  const doneSubs = subtasks.filter((s) => s.is_completed).length;
  const subPct = subtasks.length === 0 ? 0 : Math.round((doneSubs / subtasks.length) * 100);

  const openEdit = () => {
    setEditTitle(task.title);
    setEditDesc(task.description || '');
    setEditPriority(task.priority);
    setEditStatus(task.status);
    setEditDue(task.due_date ? task.due_date.slice(0, 10) : '');
    setEditEst(String(task.estimated_minutes || 30));
    setMenuOpen(false);
    setEditOpen(true);
  };

  const handleSaveEdit = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      await updateTask(task.id, {
        title: editTitle.trim() || task.title,
        description: editDesc,
        priority: editPriority as typeof task.priority,
        status: editStatus as typeof task.status,
        is_completed: editStatus === 'done',
        due_date: editDue ? new Date(`${editDue}T17:00:00`).toISOString() : null,
        estimated_minutes: Number(editEst) || 30,
      });
      setEditOpen(false);
      showToast('Task updated', 'ok');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to update', 'er');
    }
  };

  const handleDelete = async () => {
    try {
      await deleteTask(task.id);
      showToast('Task deleted', 'ok');
      navigate('/tasks');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Delete failed', 'er');
    }
  };

  const handleAddSubtask = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newSubtask.trim()) return;
    await addSubtask(task.id, newSubtask.trim());
    setNewSubtask('');
  };

  const handleAddComment = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!supabase || !user || !activeWorkspace || !commentText.trim()) return;
    const { data, error } = await supabase
      .from('comments')
      .insert({ workspace_id: activeWorkspace.id, author_id: user.id, task_id: task.id, body: commentText.trim() })
      .select('id, body, created_at')
      .single();
    if (!error && data) {
      setComments((prev) => [...prev, data]);
      setCommentText('');
    }
  };

  const handleFileAttach = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      await uploadFile(file, { taskId: task.id, projectId: task.project_id });
      showToast(`Attached ${file.name}`, 'ok');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Upload failed', 'er');
    }
  };

  const spentH = Math.floor((task.time_spent_minutes || 0) / 60);
  const spentM = (task.time_spent_minutes || 0) % 60;
  const estH = Math.floor((task.estimated_minutes || 0) / 60);
  const estM = (task.estimated_minutes || 0) % 60;

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/tasks" />
        <h2>Task</h2>
        <button type="button" className="ib" aria-label="More" onClick={() => setMenuOpen(true)}>
          <MoreDotsIcon />
        </button>
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div>
          <div className="row" style={{ gap: 6, marginBottom: 10, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="tag bl"
              style={{ border: 0, cursor: 'pointer', textTransform: 'capitalize' }}
              onClick={() =>
                updateTask(task.id, {
                  status: task.status === 'todo' ? 'in_progress' : task.status === 'in_progress' ? 'done' : 'todo',
                  is_completed: task.status === 'in_progress',
                })
              }
            >
              {task.status.replace('_', ' ')}
            </button>
            <span className={priorityTagClass(task.priority)} style={{ textTransform: 'capitalize' }}>
              {task.priority}
            </span>
            {project && (
              <span className="tag" style={{ background: 'color-mix(in srgb, var(--or) 15%, transparent)', color: project.color || 'var(--or)' }}>
                {project.name}
              </span>
            )}
          </div>
          <div className="row" style={{ alignItems: 'flex-start' }}>
            <Checkbox checked={task.is_completed} onToggle={() => toggleTaskComplete(task)} />
            <h1
              style={{
                fontSize: 26,
                fontWeight: 800,
                letterSpacing: '-0.02em',
                lineHeight: 1.15,
                textDecoration: task.is_completed ? 'line-through' : undefined,
                color: task.is_completed ? 'var(--mu)' : undefined,
              }}
            >
              {task.title}
            </h1>
          </div>
          {task.description && (
            <p className="mu" style={{ marginTop: 8, fontSize: 14 }}>
              {task.description}
            </p>
          )}
        </div>

        <div className="grid2" style={{ gap: 10 }}>
          <div className="card" style={{ padding: 12, cursor: 'pointer' }} onClick={openEdit}>
            <div className="lab">Start</div>
            <div className="b" style={{ marginTop: 2 }}>{task.start_date ? formatShortDate(task.start_date) : formatShortDate(task.created_at)}</div>
          </div>
          <div className="card" style={{ padding: 12, cursor: 'pointer' }} onClick={openEdit}>
            <div className="lab">Deadline</div>
            <div className="b er" style={{ marginTop: 2 }}>{task.due_date ? formatShortDate(task.due_date) : 'None'}</div>
          </div>
          <div className="card" style={{ padding: 12, cursor: 'pointer' }} onClick={openEdit}>
            <div className="lab">Estimate</div>
            <div className="b" style={{ marginTop: 2 }}>{estH ? `${estH} h ` : ''}{estM} m</div>
          </div>
          <div className="card" style={{ padding: 12 }}>
            <div className="lab">Time spent</div>
            <div className="b" style={{ marginTop: 2 }}>{spentH ? `${spentH} h ` : ''}{spentM} m</div>
          </div>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="sec">
            <span className="h2">Subtasks</span>
            <span className="sm mu b">{doneSubs} of {subtasks.length}</span>
          </div>
          <div className="bar" style={{ margin: '10px 0' }}>
            <i style={{ width: `${subPct}%` }} />
          </div>
          <div className="list">
            {subtasks.map((s) => (
              <div key={s.id} className="li" style={{ padding: '9px 0' }}>
                <Checkbox checked={s.is_completed} round onToggle={() => toggleSubtask(s)} />
                <span className={s.is_completed ? 'mu' : ''} style={s.is_completed ? { textDecoration: 'line-through' } : undefined}>
                  {s.title}
                </span>
              </div>
            ))}
          </div>
          <form className="row" style={{ marginTop: 8, gap: 8 }} onSubmit={handleAddSubtask}>
            <input
              type="text"
              placeholder="Add subtask…"
              value={newSubtask}
              onChange={(e) => setNewSubtask(e.target.value)}
              style={{
                flex: 1,
                background: 'var(--s2)',
                border: '1px solid var(--line)',
                borderRadius: 10,
                padding: '8px 12px',
                color: 'var(--tx)',
                fontSize: 13,
              }}
            />
            <button type="submit" className="ib" style={{ width: 36, height: 36, borderRadius: 10 }} aria-label="Add subtask">
              <PlusIcon className="ic sm" />
            </button>
          </form>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="row">
            <div className="ico"><BellIcon /></div>
            <div className="sp">
              <div className="b">Reminder</div>
              <div className="sm mu">{task.due_date ? formatShortDate(task.due_date) : 'No reminder set'}</div>
            </div>
            <label className="row" style={{ cursor: 'pointer', gap: 8 }}>
              <span className="ico"><FileDocIcon /></span>
              <span className="sm mu b">{taskFiles.length} files</span>
              <input type="file" hidden onChange={handleFileAttach} />
            </label>
          </div>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="lab" style={{ marginBottom: 8 }}>Comments ({comments.length})</div>
          {comments.length > 0 && (
            <div className="col" style={{ gap: 6, marginBottom: 10 }}>
              {comments.map((c) => (
                <div key={c.id} className="sm" style={{ background: 'var(--s2)', padding: '8px 10px', borderRadius: 10 }}>
                  {c.body}
                </div>
              ))}
            </div>
          )}
          <form className="row" style={{ gap: 8 }} onSubmit={handleAddComment}>
            <input
              type="text"
              placeholder="Write a comment…"
              value={commentText}
              onChange={(e) => setCommentText(e.target.value)}
              style={{
                flex: 1,
                background: 'var(--s2)',
                border: '1px solid var(--line)',
                borderRadius: 10,
                padding: '8px 12px',
                color: 'var(--tx)',
                fontSize: 13,
              }}
            />
            <button type="submit" className="btn s">Post</button>
          </form>
        </div>
      </div>

      <div className="dock">
        <Link className="ib" to={`/assistant?taskId=${task.id}`} aria-label="Ask AI" style={{ width: 52, height: 52, color: 'var(--ac)' }}>
          <SparkleIcon />
        </Link>
        <Link className="btn sp" to={`/focus?taskId=${task.id}`}>
          <PlayIcon />
          Start focus session
        </Link>
      </div>

      <BottomSheet open={menuOpen} onClose={() => setMenuOpen(false)} title="Task actions">
        <button type="button" className="btn dark" onClick={openEdit}>Edit task details</button>
        <button type="button" className="btn er" onClick={handleDelete}>
          <TrashIcon />
          Delete task
        </button>
      </BottomSheet>

      <BottomSheet open={editOpen} onClose={() => setEditOpen(false)} title="Edit task">
        <form className="col" style={{ gap: 12 }} onSubmit={handleSaveEdit}>
          <div>
            <label className="fl">Title</label>
            <div className="inp"><input value={editTitle} onChange={(e) => setEditTitle(e.target.value)} /></div>
          </div>
          <div>
            <label className="fl">Description</label>
            <div className="inp ta" style={{ minHeight: 80 }}>
              <textarea rows={3} value={editDesc} onChange={(e) => setEditDesc(e.target.value)} />
            </div>
          </div>
          <div className="grid2">
            <div>
              <label className="fl">Deadline</label>
              <div className="inp"><input type="date" value={editDue} onChange={(e) => setEditDue(e.target.value)} /></div>
            </div>
            <div>
              <label className="fl">Estimate (min)</label>
              <div className="inp"><input type="number" min={5} step={5} value={editEst} onChange={(e) => setEditEst(e.target.value)} /></div>
            </div>
          </div>
          <div>
            <label className="fl">Priority</label>
            <div className="chips">
              {['low', 'medium', 'high', 'urgent'].map((p) => (
                <button key={p} type="button" className={`chip ${editPriority === p ? 'on' : ''}`} style={{ textTransform: 'capitalize' }} onClick={() => setEditPriority(p)}>
                  {p}
                </button>
              ))}
            </div>
          </div>
          <button type="submit" className="btn">Save changes</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

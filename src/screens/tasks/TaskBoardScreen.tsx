import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { FilterIcon, PlusIcon } from '../../components/Icons';
import { formatShortDate, priorityTagClass } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { Task, TaskStatus } from '../../types/taskora';

export const TaskBoardScreen: React.FC = () => {
  const navigate = useNavigate();
  const { tasks, updateTask } = useWorkspace();
  const { showToast } = useToast();

  const columns: Array<{ key: TaskStatus; label: string; tagClass: string; borderAccent?: boolean }> = [
    { key: 'todo', label: 'To do', tagClass: 'tag' },
    { key: 'in_progress', label: 'In progress', tagClass: 'tag ac', borderAccent: true },
    { key: 'done', label: 'Done', tagClass: 'tag ok' },
  ];

  const moveTask = async (task: Task, nextStatus: TaskStatus) => {
    try {
      await updateTask(task.id, {
        status: nextStatus,
        is_completed: nextStatus === 'done',
        completed_at: nextStatus === 'done' ? new Date().toISOString() : null,
      });
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Move failed', 'er');
    }
  };

  return (
    <AppShell tab="tasks" wideDesktop>
      <div className="top">
        <h1>My Tasks</h1>
        <Link className="ib" to="/tasks" aria-label="Filter">
          <FilterIcon />
        </Link>
      </div>

      <div className="bd pb" style={{ gap: 14 }}>
        <div className="seg">
          <Link to="/tasks">List</Link>
          <Link className="on" to="/tasks/board">Board</Link>
          <Link to="/calendar">Calendar</Link>
          <Link to="/timeline">Timeline</Link>
        </div>

        <div style={{ display: 'flex', gap: 12, overflowX: 'auto', flex: 1, paddingBottom: 8 }}>
          {columns.map((col) => {
            const colTasks = tasks.filter((t) => (col.key === 'done' ? t.is_completed || t.status === 'done' : !t.is_completed && t.status === col.key));
            return (
              <div
                key={col.key}
                className="kcol"
                style={col.borderAccent ? { borderColor: 'color-mix(in srgb, var(--ac) 40%, transparent)' } : undefined}
                onDragOver={(e) => e.preventDefault()}
                onDrop={(e) => {
                  const taskId = e.dataTransfer.getData('text/plain');
                  const target = tasks.find((t) => t.id === taskId);
                  if (target) moveTask(target, col.key);
                }}
              >
                <div className="sec">
                  <span className="b">{col.label}</span>
                  <span className={col.tagClass}>{colTasks.length}</span>
                </div>

                {colTasks.map((t) => {
                  const subs = t.subtasks ?? [];
                  const pct = subs.length > 0 ? Math.round((subs.filter((s) => s.is_completed).length / subs.length) * 100) : col.key === 'in_progress' ? 40 : 0;
                  return (
                    <div
                      key={t.id}
                      className="kcard"
                      draggable
                      onDragStart={(e) => e.dataTransfer.setData('text/plain', t.id)}
                      onClick={() => navigate(`/tasks/${t.id}`)}
                      style={{ cursor: 'pointer' }}
                    >
                      <span style={col.key === 'done' ? { color: 'var(--mu)', textDecoration: 'line-through' } : undefined}>
                        {t.title}
                      </span>
                      {col.key === 'in_progress' && (
                        <div className="bar">
                          <i style={{ width: `${pct}%` }} />
                        </div>
                      )}
                      {col.key !== 'done' && (
                        <div className="row" style={{ justifyContent: 'space-between' }}>
                          <span className={priorityTagClass(t.priority)} style={{ textTransform: 'capitalize' }}>
                            {t.priority}
                          </span>
                          <span className="sm mu b">{t.due_date ? formatShortDate(t.due_date) : 'No date'}</span>
                        </div>
                      )}
                      <div className="row" style={{ gap: 6, marginTop: 2 }} onClick={(e) => e.stopPropagation()}>
                        {col.key !== 'todo' && (
                          <button type="button" className="tag" style={{ border: 0, cursor: 'pointer' }} onClick={() => moveTask(t, 'todo')}>
                            ← To do
                          </button>
                        )}
                        {col.key !== 'in_progress' && (
                          <button type="button" className="tag ac" style={{ border: 0, cursor: 'pointer' }} onClick={() => moveTask(t, 'in_progress')}>
                            In progress
                          </button>
                        )}
                        {col.key !== 'done' && (
                          <button type="button" className="tag ok" style={{ border: 0, cursor: 'pointer' }} onClick={() => moveTask(t, 'done')}>
                            Done ✓
                          </button>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>
            );
          })}
        </div>
      </div>

      <Link className="fab" to="/tasks/new" aria-label="New task">
        <PlusIcon className="ic lg" />
      </Link>
    </AppShell>
  );
};

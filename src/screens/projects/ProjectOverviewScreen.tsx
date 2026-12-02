import React, { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ChevronRightIcon, FileDocIcon, MoreDotsIcon } from '../../components/Icons';
import { BackButton, BottomSheet, Checkbox, EmptyState, formatShortDate, getInitials } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const ProjectOverviewScreen: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { profile } = useAuth();
  const { projects, tasks, notes, attachments, activityLogs, members, toggleTaskComplete, updateProject, deleteProject } = useWorkspace();
  const { showToast } = useToast();

  const [section, setSection] = useState<'overview' | 'tasks' | 'notes' | 'files' | 'members' | 'activity'>('overview');
  const [menuOpen, setMenuOpen] = useState(false);

  const project = projects.find((p) => p.id === id);
  if (!project) {
    return (
      <AppShell>
        <div className="top"><BackButton to="/projects" /><h2>Project</h2><span style={{ width: 44 }} /></div>
        <div className="bd"><EmptyState title="Project not found" action={<Link className="btn s" to="/projects">Back to projects</Link>} /></div>
      </AppShell>
    );
  }

  const pTasks = tasks.filter((t) => t.project_id === project.id);
  const doneCount = pTasks.filter((t) => t.is_completed).length;
  const pct = pTasks.length === 0 ? 0 : Math.round((doneCount / pTasks.length) * 100);
  const now = new Date();
  const nextWeek = new Date(Date.now() + 7 * 86400000);
  const overdueCount = pTasks.filter((t) => !t.is_completed && t.due_date && new Date(t.due_date) < now).length;
  const thisWeekCount = pTasks.filter((t) => !t.is_completed && t.due_date && new Date(t.due_date) <= nextWeek).length;
  const pNotes = notes.filter((n) => n.project_id === project.id);
  const pFiles = attachments.filter((a) => a.project_id === project.id);
  const pActivity = activityLogs.filter((a) => a.entity_id === project.id || pTasks.some((t) => t.id === a.entity_id));

  const toggleArchive = async () => {
    const nextStatus = project.status === 'active' ? 'archived' : 'active';
    await updateProject(project.id, { status: nextStatus });
    setMenuOpen(false);
    showToast(nextStatus === 'archived' ? 'Project archived' : 'Project restored', 'ok');
  };

  const handleDelete = async () => {
    await deleteProject(project.id);
    showToast('Project deleted', 'ok');
    navigate('/projects');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/projects" />
        <h2 className="ell">{project.name}</h2>
        <button type="button" className="ib" aria-label="Project settings" onClick={() => setMenuOpen(true)}>
          <MoreDotsIcon />
        </button>
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="chips">
          <button type="button" className={`chip ${section === 'overview' ? 'on' : ''}`} onClick={() => setSection('overview')}>Overview</button>
          <button type="button" className={`chip ${section === 'tasks' ? 'on' : ''}`} onClick={() => setSection('tasks')}>Tasks</button>
          <Link className="chip" to="/tasks/board">Board</Link>
          <Link className="chip" to={`/projects/${project.id}/timeline`}>Timeline</Link>
          <Link className="chip" to="/calendar">Calendar</Link>
          <button type="button" className={`chip ${section === 'notes' ? 'on' : ''}`} onClick={() => setSection('notes')}>Notes</button>
          <button type="button" className={`chip ${section === 'files' ? 'on' : ''}`} onClick={() => setSection('files')}>Files</button>
          <button type="button" className={`chip ${section === 'members' ? 'on' : ''}`} onClick={() => setSection('members')}>Members</button>
          <button type="button" className={`chip ${section === 'activity' ? 'on' : ''}`} onClick={() => setSection('activity')}>Activity</button>
        </div>

        {section === 'overview' && (
          <>
            <div className="card hi" style={{ display: 'flex', gap: 16, alignItems: 'center' }}>
              <div className="ring" style={{ '--p': pct } as React.CSSProperties}>
                <i style={{ background: 'var(--highlight)', color: 'var(--onac)' }}>{pct}%</i>
              </div>
              <div className="sp">
                <div className="lab" style={{ color: 'var(--muted-on-hi)' }}>Progress</div>
                <div style={{ fontSize: 20, fontWeight: 800, lineHeight: 1.2, marginTop: 4 }}>
                  {doneCount} of {pTasks.length} tasks done
                </div>
                <div className="sm" style={{ marginTop: 4, opacity: 0.75 }}>
                  Target: {project.target_date ? formatShortDate(project.target_date) : 'No target date'}
                </div>
              </div>
            </div>

            <div className="grid2">
              <div className="card" style={{ padding: 14 }}>
                <div className="lab">Overdue</div>
                <div className="big er" style={{ marginTop: 6 }}>{overdueCount}</div>
              </div>
              <div className="card" style={{ padding: 14 }}>
                <div className="lab">This week</div>
                <div className="big" style={{ marginTop: 6 }}>{thisWeekCount}</div>
              </div>
            </div>

            <div className="sec">
              <span className="h2">Next up</span>
              <button type="button" className="ac b sm" style={{ background: 'transparent', border: 0, cursor: 'pointer' }} onClick={() => setSection('tasks')}>
                All tasks
              </button>
            </div>

            {pTasks.length === 0 ? (
              <EmptyState title="No tasks in this project yet" action={<Link className="btn s" to="/tasks/new">Add task</Link>} />
            ) : (
              <div className="card" style={{ padding: '4px 16px' }}>
                <div className="list">
                  {pTasks.slice(0, 4).map((t) => {
                    const isOver = !t.is_completed && t.due_date && new Date(t.due_date) < now;
                    return (
                      <div key={t.id} className="li" style={{ cursor: 'pointer' }} onClick={() => navigate(`/tasks/${t.id}`)}>
                        <Checkbox checked={t.is_completed} onToggle={() => toggleTaskComplete(t)} />
                        <div className="sp">
                          <div className="b ell" style={t.is_completed ? { textDecoration: 'line-through', color: 'var(--mu)' } : undefined}>
                            {t.title}
                          </div>
                          <div className={`sm ${isOver ? 'er b' : 'mu'}`}>
                            {isOver ? `Overdue · ${formatShortDate(t.due_date)}` : formatShortDate(t.due_date)}
                          </div>
                        </div>
                        <span className="av">{getInitials(profile?.full_name)}</span>
                      </div>
                    );
                  })}
                </div>
              </div>
            )}

            <div className="card" style={{ padding: 14, cursor: 'pointer' }} onClick={() => setSection('notes')}>
              <div className="row">
                <div className="ico"><FileDocIcon /></div>
                <div className="sp">
                  <div className="b">{pNotes.length} notes · {pFiles.length} files</div>
                  <div className="sm mu">{pNotes[0]?.title ? `Pinned: ${pNotes[0].title}` : 'Tap to view project notes'}</div>
                </div>
                <ChevronRightIcon />
              </div>
            </div>
          </>
        )}

        {section === 'tasks' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            {pTasks.length === 0 ? (
              <div className="li"><span className="mu">No tasks yet.</span></div>
            ) : (
              <div className="list">
                {pTasks.map((t) => (
                  <div key={t.id} className="li" style={{ cursor: 'pointer' }} onClick={() => navigate(`/tasks/${t.id}`)}>
                    <Checkbox checked={t.is_completed} onToggle={() => toggleTaskComplete(t)} />
                    <div className="sp">
                      <div className="b ell">{t.title}</div>
                      <div className="sm mu">{formatShortDate(t.due_date)}</div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {section === 'notes' && (
          <div className="col">
            {pNotes.length === 0 ? (
              <EmptyState title="No notes for this project" action={<Link className="btn s" to="/notes/new">New note</Link>} />
            ) : (
              pNotes.map((n) => (
                <Link key={n.id} className="card" to={`/notes/${n.id}`}>
                  <div className="b">{n.title}</div>
                  <p className="sm mu" style={{ marginTop: 4 }}>{n.content.slice(0, 100)}</p>
                </Link>
              ))
            )}
          </div>
        )}

        {section === 'files' && (
          <div className="col">
            {pFiles.length === 0 ? (
              <EmptyState title="No files attached" action={<Link className="btn s" to="/files">Open Files</Link>} />
            ) : (
              pFiles.map((f) => (
                <div key={f.id} className="card">
                  <div className="b">{f.file_name}</div>
                  <div className="sm mu">{(f.size_bytes / 1024).toFixed(1)} KB</div>
                </div>
              ))
            )}
          </div>
        )}

        {section === 'members' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {members.map((m) => (
                <div key={m.id} className="li">
                  <span className="av" style={{ width: 38, height: 38 }}>{getInitials(m.profile?.full_name)}</span>
                  <div className="sp">
                    <div className="b">{m.profile?.full_name || 'Member'}</div>
                    <div className="sm mu">{m.profile?.email}</div>
                  </div>
                  <span className="tag ac" style={{ textTransform: 'capitalize' }}>{m.role}</span>
                </div>
              ))}
            </div>
          </div>
        )}

        {section === 'activity' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            {pActivity.length === 0 ? (
              <div className="li"><span className="mu">No recent activity for this project.</span></div>
            ) : (
              <div className="list">
                {pActivity.map((a) => (
                  <div key={a.id} className="li">
                    <div className="sp">
                      <div className="b sm">{a.summary}</div>
                      <div className="sm mu">{formatShortDate(a.created_at)}</div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </div>

      <BottomSheet open={menuOpen} onClose={() => setMenuOpen(false)} title="Project options">
        <button type="button" className="btn dark" onClick={toggleArchive}>
          {project.status === 'active' ? 'Archive project' : 'Restore project'}
        </button>
        <button type="button" className="btn er" onClick={handleDelete}>
          Delete project
        </button>
      </BottomSheet>
    </AppShell>
  );
};

import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { FlagIcon, PlusIcon, RepeatIcon, TrashIcon, UsersIcon } from '../../components/Icons';
import { BackButton, BottomSheet, EmptyState, Switch } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const RecurringTemplatesScreen: React.FC = () => {
  const [params] = useSearchParams();
  const initialTab = params.get('tab') === 'templates' ? 'templates' : 'recurring';
  const [tab, setTab] = useState<'recurring' | 'templates'>(initialTab);

  useEffect(() => {
    const paramTab = params.get('tab') === 'templates' ? 'templates' : 'recurring';
    setTab(paramTab);
  }, [params]);

  const {
    recurringTasks,
    taskTemplates,
    toggleRecurringTask,
    createRecurringTask,
    deleteRecurringTask,
    createTaskTemplate,
    applyTaskTemplate,
    deleteTaskTemplate,
  } = useWorkspace();
  const { showToast } = useToast();

  const [newRecOpen, setNewRecOpen] = useState(false);
  const [recTitle, setRecTitle] = useState('');
  const [recSchedule, setRecSchedule] = useState('Every Monday · 09:00');

  const [newTplOpen, setNewTplOpen] = useState(false);
  const [tplName, setTplName] = useState('');
  const [tplItems, setTplItems] = useState('Kickoff meeting\nDraft outline\nFinal review');

  const handleCreateRecurring = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!recTitle.trim()) return;
    await createRecurringTask({ title: recTitle.trim(), schedule_label: recSchedule, schedule_rule: 'weekly', is_active: true });
    setRecTitle('');
    setNewRecOpen(false);
    showToast('Recurring task added', 'ok');
  };

  const handleCreateTemplate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!tplName.trim()) return;
    const tasksJson = tplItems
      .split('\n')
      .map((s) => s.trim())
      .filter(Boolean)
      .map((title) => ({ title, priority: 'medium' as const, estimated_minutes: 30 }));
    await createTaskTemplate({ name: tplName.trim(), category: 'Workflow', tasks_json: tasksJson });
    setTplName('');
    setNewTplOpen(false);
    showToast('Template created', 'ok');
  };

  const handleUseTemplate = async (tpl: (typeof taskTemplates)[0]) => {
    const count = await applyTaskTemplate(tpl);
    showToast(`Created ${count} tasks from "${tpl.name}"`, 'ok');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/tasks" />
        <h2>Recurring &amp; templates</h2>
        <button
          type="button"
          className="ib"
          aria-label="Add"
          onClick={() => (tab === 'recurring' ? setNewRecOpen(true) : setNewTplOpen(true))}
        >
          <PlusIcon />
        </button>
      </div>

      <div className="bd">
        <div className="seg">
          <button type="button" className={tab === 'recurring' ? 'on' : ''} onClick={() => setTab('recurring')}>
            Recurring
          </button>
          <button type="button" className={tab === 'templates' ? 'on' : ''} onClick={() => setTab('templates')}>
            Templates
          </button>
        </div>

        {tab === 'recurring' ? (
          recurringTasks.length === 0 ? (
            <EmptyState
              title="No recurring tasks yet"
              subtitle="Automate weekly reviews, standups, or study routines."
              action={<button type="button" className="btn s" onClick={() => setNewRecOpen(true)}>Add recurring</button>}
            />
          ) : (
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                {recurringTasks.map((r) => (
                  <div key={r.id} className="li">
                    <div className="ico"><RepeatIcon /></div>
                    <div className="sp">
                      <div className="b">{r.title}</div>
                      <div className="sm mu">{r.schedule_label}</div>
                    </div>
                    <Switch checked={r.is_active} onChange={() => toggleRecurringTask(r)} ariaLabel={`Toggle ${r.title}`} />
                    <button
                      type="button"
                      className="ib"
                      style={{ width: 32, height: 32 }}
                      aria-label={`Delete ${r.title}`}
                      onClick={() => deleteRecurringTask(r.id)}
                    >
                      <TrashIcon className="ic sm mu" />
                    </button>
                  </div>
                ))}
              </div>
            </div>
          )
        ) : (
          <>
            <div className="sec">
              <span className="h2">Task templates</span>
              <button
                type="button"
                className="sm ac b"
                style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
                onClick={() => setNewTplOpen(true)}
              >
                New
              </button>
            </div>

            {taskTemplates.length === 0 ? (
              <EmptyState
                title="No templates yet"
                subtitle="Save reusable task checklists to launch projects faster."
                action={<button type="button" className="btn s" onClick={() => setNewTplOpen(true)}>Create template</button>}
              />
            ) : (
              <div className="grid2">
                {taskTemplates.map((tpl, idx) => (
                  <div key={tpl.id} className="card" style={{ padding: 14, display: 'flex', flexDirection: 'column', gap: 10 }}>
                    <div className="row" style={{ justifyContent: 'space-between' }}>
                      <div className="ico">
                        {idx % 2 === 0 ? <FlagIcon /> : <UsersIcon />}
                      </div>
                      <button
                        type="button"
                        className="ib"
                        style={{ width: 30, height: 30 }}
                        aria-label={`Delete ${tpl.name}`}
                        onClick={() => deleteTaskTemplate(tpl.id)}
                      >
                        <TrashIcon className="ic sm mu" />
                      </button>
                    </div>
                    <button
                      type="button"
                      onClick={() => handleUseTemplate(tpl)}
                      style={{ background: 'transparent', border: 0, padding: 0, textAlign: 'left', color: 'inherit', cursor: 'pointer' }}
                    >
                      <div className="b">{tpl.name}</div>
                      <div className="sm mu">{tpl.tasks_json.length} tasks · Tap to add</div>
                    </button>
                  </div>
                ))}
              </div>
            )}
          </>
        )}
      </div>

      <BottomSheet open={newRecOpen} onClose={() => setNewRecOpen(false)} title="New recurring task">
        <form className="col" style={{ gap: 12 }} onSubmit={handleCreateRecurring}>
          <div className="inp">
            <input placeholder="Task title (e.g. Review weekly schedule)" value={recTitle} onChange={(e) => setRecTitle(e.target.value)} required />
          </div>
          <div className="inp">
            <input placeholder="Schedule (e.g. Every Monday · 09:00)" value={recSchedule} onChange={(e) => setRecSchedule(e.target.value)} />
          </div>
          <button type="submit" className="btn">Save recurring task</button>
        </form>
      </BottomSheet>

      <BottomSheet open={newTplOpen} onClose={() => setNewTplOpen(false)} title="New task template">
        <form className="col" style={{ gap: 12 }} onSubmit={handleCreateTemplate}>
          <div className="inp">
            <input placeholder="Template name (e.g. Product launch)" value={tplName} onChange={(e) => setTplName(e.target.value)} required />
          </div>
          <div>
            <label className="fl">Tasks (one per line)</label>
            <div className="inp ta">
              <textarea rows={4} value={tplItems} onChange={(e) => setTplItems(e.target.value)} />
            </div>
          </div>
          <button type="submit" className="btn">Create template</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

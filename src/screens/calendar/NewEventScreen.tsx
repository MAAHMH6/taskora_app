import React, { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { CalendarIcon, ClockIcon, FolderIcon, RepeatIcon, BellIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { toLocalDateIso } from '../../lib/date';

export const NewEventScreen: React.FC = () => {
  const [params] = useSearchParams();
  const navigate = useNavigate();
  const { projects, createEvent } = useWorkspace();
  const { showToast } = useToast();

  const [title, setTitle] = useState('');
  const [eventType, setEventType] = useState<'event' | 'appointment' | 'task_block'>('event');
  const [date, setDate] = useState(params.get('date') || toLocalDateIso());
  const [startTime, setStartTime] = useState('10:00');
  const [endTime, setEndTime] = useState('10:30');
  const [repeatRule, setRepeatRule] = useState('never');
  const [reminderMinutes, setReminderMinutes] = useState(15);
  const [projectId, setProjectId] = useState<string>(projects[0]?.id ?? '');
  const [syncTargets, setSyncTargets] = useState<string[]>(['Google Calendar']);
  const [saving, setSaving] = useState(false);

  const toggleSync = (target: string) => {
    setSyncTargets((prev) => (prev.includes(target) ? prev.filter((x) => x !== target) : [...prev, target]));
  };

  const handleSave = async () => {
    if (!title.trim()) {
      showToast('Enter an event title', 'er');
      return;
    }
    const startLocal = new Date(`${date}T${startTime}:00`);
    const endLocal = new Date(`${date}T${endTime}:00`);
    if (endLocal.getTime() <= startLocal.getTime()) {
      showToast('End time must be after start time', 'er');
      return;
    }
    setSaving(true);
    try {
      const startAt = startLocal.toISOString();
      const endAt = endLocal.toISOString();
      await createEvent({
        title: title.trim(),
        event_type: eventType,
        start_at: startAt,
        end_at: endAt,
        repeat_rule: repeatRule,
        reminder_minutes: reminderMinutes,
        project_id: projectId || null,
        calendar_source: 'Taskora',
        sync_targets: syncTargets,
        color: eventType === 'task_block' ? '#C5F45B' : eventType === 'appointment' ? '#fb923c' : '#38bdf8',
      });
      showToast('Event saved', 'ok');
      navigate(`/calendar/day?date=${date}`);
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to save event', 'er');
    } finally {
      setSaving(false);
    }
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/calendar" close label="Close" />
        <h2>New event</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="inp" style={{ fontSize: 18, fontWeight: 700 }}>
          <input placeholder="Event title (e.g. Team sync)" value={title} onChange={(e) => setTitle(e.target.value)} />
        </div>

        <div className="seg">
          <button type="button" className={eventType === 'event' ? 'on' : ''} onClick={() => setEventType('event')}>Event</button>
          <button type="button" className={eventType === 'appointment' ? 'on' : ''} onClick={() => setEventType('appointment')}>Appointment</button>
          <button type="button" className={eventType === 'task_block' ? 'on' : ''} onClick={() => setEventType('task_block')}>Task block</button>
        </div>

        <div className="card list" style={{ padding: '2px 16px' }}>
          <div className="li">
            <CalendarIcon className="ic mu" />
            <span className="sp">Date</span>
            <input type="date" value={date} onChange={(e) => setDate(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }} />
          </div>
          <div className="li">
            <ClockIcon className="ic mu" />
            <span className="sp">Time</span>
            <div className="row" style={{ gap: 4 }}>
              <input type="time" value={startTime} onChange={(e) => setStartTime(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }} />
              <span>–</span>
              <input type="time" value={endTime} onChange={(e) => setEndTime(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }} />
            </div>
          </div>
          <div className="li">
            <RepeatIcon className="ic mu" />
            <span className="sp">Repeat</span>
            <select value={repeatRule} onChange={(e) => setRepeatRule(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }}>
              <option value="never" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Never</option>
              <option value="daily" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Daily</option>
              <option value="weekly" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Weekly</option>
              <option value="monthly" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Monthly</option>
            </select>
          </div>
          <div className="li">
            <BellIcon className="ic mu" />
            <span className="sp">Reminder</span>
            <select value={reminderMinutes} onChange={(e) => setReminderMinutes(Number(e.target.value))} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }}>
              <option value={0} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>At time</option>
              <option value={15} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>15 min before</option>
              <option value={60} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>1 hour before</option>
            </select>
          </div>
          <div className="li">
            <FolderIcon className="ic mu" />
            <span className="sp">Project</span>
            <select value={projectId} onChange={(e) => setProjectId(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }}>
              <option value="" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>None</option>
              {projects.map((p) => (
                <option key={p.id} value={p.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{p.name}</option>
              ))}
            </select>
          </div>
          <div className="li">
            <CalendarIcon className="ic mu" />
            <span className="sp">Calendar</span>
            <span className="b">Taskora</span>
          </div>
        </div>

        <div className="row">
          <span className="sm mu">Sync to</span>
          {['Google Calendar', 'Outlook'].map((target) => (
            <button
              key={target}
              type="button"
              className={`chip ${syncTargets.includes(target) ? 'on' : ''}`}
              onClick={() => toggleSync(target)}
            >
              {target}
            </button>
          ))}
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleSave} disabled={saving}>
          {saving ? 'Saving…' : 'Save event'}
        </button>
      </div>
    </AppShell>
  );
};

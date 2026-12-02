import React, { useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { PlusIcon, TrashIcon } from '../../components/Icons';
import { BackButton, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const CalendarDayScreen: React.FC = () => {
  const [params] = useSearchParams();
  const initialView = (params.get('view') as 'day' | 'week' | 'agenda') || 'day';
  const [view, setView] = useState<'day' | 'week' | 'agenda'>(initialView);

  const initialDateStr = params.get('date') || new Date().toISOString().slice(0, 10);
  const [selectedIso, setSelectedIso] = useState(initialDateStr);

  const { events, tasks, deleteEvent } = useWorkspace();
  const { showToast } = useToast();

  const selectedDate = new Date(`${selectedIso}T12:00:00`);

  const weekStrip = useMemo(() => {
    const d = new Date(selectedDate);
    const day = d.getDay();
    const diff = day === 0 ? -6 : 1 - day;
    const monday = new Date(d);
    monday.setDate(d.getDate() + diff);
    return Array.from({ length: 7 }, (_, i) => {
      const cur = new Date(monday);
      cur.setDate(monday.getDate() + i);
      return {
        letter: cur.toLocaleDateString('en-US', { weekday: 'narrow' }),
        num: cur.getDate(),
        iso: cur.toISOString().slice(0, 10),
      };
    });
  }, [selectedIso]);

  const dayEvents = events.filter((e) => e.start_at.slice(0, 10) === selectedIso);
  const dayTasks = tasks.filter((t) => t.due_date && t.due_date.slice(0, 10) === selectedIso);
  const hours = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19];

  const handleDelete = async (id: string) => {
    await deleteEvent(id);
    showToast('Event deleted', 'ok');
  };

  return (
    <AppShell tab="calendar">
      <div className="top">
        <BackButton to="/calendar" label="Back to month" />
        <div className="sp">
          <div className="h2" style={{ textAlign: 'left' }}>
            {selectedDate.toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}
          </div>
          <div className="sm mu">
            {dayEvents.length} events · {dayTasks.length} task deadlines
          </div>
        </div>
        <Link className="ib" to={`/calendar/new?date=${selectedIso}`} aria-label="New event">
          <PlusIcon />
        </Link>
      </div>

      <div className="bd pb" style={{ gap: 12 }}>
        <div className="seg">
          <button type="button" className={view === 'day' ? 'on' : ''} onClick={() => setView('day')}>Day</button>
          <button type="button" className={view === 'week' ? 'on' : ''} onClick={() => setView('week')}>Week</button>
          <Link to="/calendar">Month</Link>
          <button type="button" className={view === 'agenda' ? 'on' : ''} onClick={() => setView('agenda')}>Agenda</button>
        </div>

        <div className="cal" style={{ gap: 2 }}>
          {weekStrip.map((w) => (
            <button
              key={w.iso}
              type="button"
              onClick={() => setSelectedIso(w.iso)}
              className={w.iso === selectedIso ? 't' : ''}
              style={{ height: 52, color: w.iso === selectedIso ? 'var(--onac)' : 'var(--mu)' }}
            >
              {w.letter}
              <b style={{ color: w.iso === selectedIso ? 'var(--onac)' : 'var(--tx)', fontSize: 14 }}>{w.num}</b>
            </button>
          ))}
        </div>

        {view === 'day' && (
          <div style={{ position: 'relative', minHeight: hours.length * 56 }}>
            {hours.map((hr, idx) => (
              <div key={hr} className="hr" style={idx === 0 ? { borderTop: 0 } : undefined}>
                <span>{String(hr).padStart(2, '0')}:00</span>
                <span />
              </div>
            ))}
            {dayEvents.map((ev) => {
              const s = new Date(ev.start_at);
              const e = new Date(ev.end_at);
              const startHr = s.getHours() + s.getMinutes() / 60;
              const durHrs = Math.max(0.6, (e.getTime() - s.getTime()) / 3600000);
              const topPx = Math.max(4, (startHr - 8) * 56 + 4);
              const heightPx = Math.max(38, durHrs * 56 - 6);
              const isTaskBlock = ev.event_type === 'task_block';
              return (
                <div
                  key={ev.id}
                  className="evb row"
                  style={{
                    position: 'absolute',
                    left: 54,
                    right: 0,
                    top: topPx,
                    height: heightPx,
                    background: isTaskBlock ? 'var(--ac)' : `color-mix(in srgb, ${ev.color || 'var(--bl)'} 18%, transparent)`,
                    color: isTaskBlock ? 'var(--onac)' : ev.color || 'var(--bl)',
                    alignItems: 'flex-start',
                  }}
                >
                  <div className="sp">
                    <div className="ell">{ev.title}</div>
                    <div style={{ fontWeight: 600, fontSize: 11, opacity: 0.8 }}>
                      {s.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false })} –{' '}
                      {e.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false })}
                    </div>
                  </div>
                  <button
                    type="button"
                    aria-label="Delete event"
                    onClick={() => handleDelete(ev.id)}
                    style={{ background: 'transparent', border: 0, color: 'inherit', cursor: 'pointer', padding: 2 }}
                  >
                    <TrashIcon className="ic sm" />
                  </button>
                </div>
              );
            })}
          </div>
        )}

        {view === 'week' && (
          <div className="col">
            {weekStrip.map((w) => {
              const wEvents = events.filter((e) => e.start_at.slice(0, 10) === w.iso);
              return (
                <div key={w.iso} className="card" style={{ padding: 12 }}>
                  <div className="sec">
                    <span className="b">{new Date(`${w.iso}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}</span>
                    <span className="sm mu">{wEvents.length} events</span>
                  </div>
                  {wEvents.map((ev) => (
                    <div key={ev.id} className="sm" style={{ marginTop: 6 }}>
                      • {new Date(ev.start_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false })} {ev.title}
                    </div>
                  ))}
                </div>
              );
            })}
          </div>
        )}

        {view === 'agenda' && (
          <div className="col">
            {events.length === 0 ? (
              <EmptyState title="Agenda is clear" subtitle="Tap + to schedule an event or task block." />
            ) : (
              events.map((ev) => (
                <div key={ev.id} className="card" style={{ padding: 14 }}>
                  <div className="row">
                    <div className="sp">
                      <div className="b">{ev.title}</div>
                      <div className="sm mu">
                        {new Date(ev.start_at).toLocaleString([], { weekday: 'short', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' })}
                      </div>
                    </div>
                    <span className="tag ac" style={{ textTransform: 'capitalize' }}>{ev.event_type.replace('_', ' ')}</span>
                  </div>
                </div>
              ))
            )}
          </div>
        )}
      </div>
    </AppShell>
  );
};

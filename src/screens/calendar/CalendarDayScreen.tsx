import React, { useEffect, useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { PlusIcon, TrashIcon } from '../../components/Icons';
import { BackButton, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { layoutOverlappingEvents } from '../../lib/calendarLayout';
import { getLocalDateKey, parseLocalDate, toLocalDateIso } from '../../lib/date';

export const CalendarDayScreen: React.FC = () => {
  const [params] = useSearchParams();
  const paramView = params.get('view');
  const paramDate = params.get('date');

  const [view, setView] = useState<'day' | 'week' | 'agenda'>(
    paramView === 'week' || paramView === 'agenda' ? paramView : 'day'
  );
  const [selectedIso, setSelectedIso] = useState(paramDate || toLocalDateIso());

  useEffect(() => {
    if (paramView === 'day' || paramView === 'week' || paramView === 'agenda') {
      setView(paramView);
    }
    if (paramDate) {
      setSelectedIso(paramDate);
    }
  }, [paramView, paramDate]);

  const { events, tasks, deleteEvent } = useWorkspace();
  const { showToast } = useToast();

  const selectedDate = parseLocalDate(selectedIso);

  const weekStrip = useMemo(() => {
    const d = parseLocalDate(selectedIso);
    const day = d.getDay();
    const diff = day === 0 ? -6 : 1 - day;
    const monday = new Date(d.getFullYear(), d.getMonth(), d.getDate() + diff);
    return Array.from({ length: 7 }, (_, i) => {
      const cur = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + i);
      return {
        letter: cur.toLocaleDateString('en-US', { weekday: 'narrow' }),
        num: cur.getDate(),
        iso: toLocalDateIso(cur),
      };
    });
  }, [selectedIso]);

  const dayEvents = useMemo(
    () => events.filter((e) => getLocalDateKey(e.start_at) === selectedIso),
    [events, selectedIso]
  );
  const dayTasks = useMemo(
    () => tasks.filter((t) => t.due_date && getLocalDateKey(t.due_date) === selectedIso),
    [tasks, selectedIso]
  );

  const { items: positionedEvents, minHour, maxHour } = useMemo(
    () => layoutOverlappingEvents(dayEvents),
    [dayEvents]
  );
  const hours = useMemo(
    () => Array.from({ length: maxHour - minHour + 1 }, (_, i) => minHour + i),
    [minHour, maxHour]
  );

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
          <>
            {dayTasks.length > 0 && (
              <div className="card" style={{ padding: '10px 14px' }}>
                <div className="lab" style={{ marginBottom: 6 }}>Due on this day</div>
                <div className="col" style={{ gap: 6 }}>
                  {dayTasks.map((t) => (
                    <Link key={t.id} to={`/tasks/${t.id}`} className="row sm" style={{ gap: 8 }}>
                      <i className="dot" style={{ background: 'var(--or)' }} />
                      <span className="b sp ell">{t.title}</span>
                      <span className="tag">{t.priority}</span>
                    </Link>
                  ))}
                </div>
              </div>
            )}

            <div style={{ position: 'relative', minHeight: hours.length * 56 }}>
              {hours.map((hr, idx) => (
                <div key={hr} className="hr" style={idx === 0 ? { borderTop: 0 } : undefined}>
                  <span>{String(hr).padStart(2, '0')}:00</span>
                  <span />
                </div>
              ))}
              {positionedEvents.map(({ event: ev, startHour, durationHours, colIndex, colCount }) => {
                const s = new Date(ev.start_at);
                const e = new Date(ev.end_at);
                const topPx = Math.max(4, (startHour - minHour) * 56 + 4);
                const heightPx = Math.max(38, durationHours * 56 - 6);
                const isTaskBlock = ev.event_type === 'task_block';
                const leftExpr = `calc(54px + ((100% - 54px) / ${colCount}) * ${colIndex})`;
                const widthExpr = `calc(((100% - 54px) / ${colCount}) - ${colCount > 1 ? 4 : 0}px)`;
                return (
                  <div
                    key={ev.id}
                    className="evb row"
                    style={{
                      position: 'absolute',
                      left: leftExpr,
                      width: widthExpr,
                      top: topPx,
                      height: heightPx,
                      background: isTaskBlock ? 'var(--ac)' : `color-mix(in srgb, ${ev.color || 'var(--bl)'} 18%, transparent)`,
                      color: isTaskBlock ? 'var(--onac)' : ev.color || 'var(--bl)',
                      alignItems: 'flex-start',
                      overflow: 'hidden',
                    }}
                  >
                    <div className="sp" style={{ minWidth: 0 }}>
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
          </>
        )}

        {view === 'week' && (
          <div className="col">
            {weekStrip.map((w) => {
              const wEvents = events.filter((e) => getLocalDateKey(e.start_at) === w.iso);
              const wTasks = tasks.filter((t) => t.due_date && getLocalDateKey(t.due_date) === w.iso);
              return (
                <div key={w.iso} className="card" style={{ padding: 12 }}>
                  <div className="sec">
                    <span className="b">{parseLocalDate(w.iso).toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}</span>
                    <span className="sm mu">{wEvents.length} events · {wTasks.length} due</span>
                  </div>
                  {wEvents.map((ev) => (
                    <div key={ev.id} className="sm" style={{ marginTop: 6 }}>
                      • {new Date(ev.start_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false })} {ev.title}
                    </div>
                  ))}
                  {wTasks.map((t) => (
                    <Link key={t.id} to={`/tasks/${t.id}`} className="sm ac" style={{ display: 'block', marginTop: 6 }}>
                      • Due: {t.title}
                    </Link>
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
                    <button
                      type="button"
                      className="ib"
                      style={{ width: 32, height: 32 }}
                      aria-label="Delete event"
                      onClick={() => handleDelete(ev.id)}
                    >
                      <TrashIcon className="ic sm" />
                    </button>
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

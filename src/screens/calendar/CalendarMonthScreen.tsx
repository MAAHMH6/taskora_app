import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { BackIcon, ChevronRightIcon, PlusIcon } from '../../components/Icons';
import { useWorkspace } from '../../context/WorkspaceContext';
import { getLocalDateKey, toLocalDateIso } from '../../lib/date';

export const CalendarMonthScreen: React.FC = () => {
  const { events, tasks } = useWorkspace();
  const today = useMemo(() => new Date(), []);
  const [cursor, setCursor] = useState(new Date(today.getFullYear(), today.getMonth(), 1));
  const [selectedDate, setSelectedDate] = useState<Date>(today);

  const monthName = cursor.toLocaleDateString('en-US', { month: 'long' });
  const yearNum = cursor.getFullYear();

  const eventDateSet = useMemo(() => {
    const set = new Set<string>();
    for (const e of events) set.add(getLocalDateKey(e.start_at));
    for (const t of tasks) if (t.due_date) set.add(getLocalDateKey(t.due_date));
    return set;
  }, [events, tasks]);

  const calendarCells = useMemo(() => {
    const year = cursor.getFullYear();
    const month = cursor.getMonth();
    const firstDay = new Date(year, month, 1);
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const startWeekday = (firstDay.getDay() + 6) % 7; // Mon=0..Sun=6
    const totalCells = startWeekday + daysInMonth > 35 ? 42 : 35;

    const startCell = new Date(year, month, 1 - startWeekday);

    return Array.from({ length: totalCells }, (_, i) => {
      const d = new Date(startCell.getFullYear(), startCell.getMonth(), startCell.getDate() + i);
      const iso = toLocalDateIso(d);
      return {
        date: d,
        iso,
        day: d.getDate(),
        otherMonth: d.getMonth() !== month,
        isToday: d.toDateString() === today.toDateString(),
        isSelected: d.toDateString() === selectedDate.toDateString(),
        hasEvent: eventDateSet.has(iso),
      };
    });
  }, [cursor, selectedDate, eventDateSet, today]);

  const selectedIso = toLocalDateIso(selectedDate);
  const dayEvents = events.filter((e) => getLocalDateKey(e.start_at) === selectedIso);
  const dayTasks = tasks.filter((t) => t.due_date && getLocalDateKey(t.due_date) === selectedIso);

  const prevMonth = () => setCursor(new Date(cursor.getFullYear(), cursor.getMonth() - 1, 1));
  const nextMonth = () => setCursor(new Date(cursor.getFullYear(), cursor.getMonth() + 1, 1));

  return (
    <AppShell tab="calendar">
      <div className="top">
        <h1>{monthName}</h1>
        <span className="mu b">{yearNum}</span>
        <button type="button" className="ib" aria-label="Previous month" onClick={prevMonth}>
          <BackIcon />
        </button>
        <button type="button" className="ib" aria-label="Next month" onClick={nextMonth}>
          <ChevronRightIcon className="ic" />
        </button>
      </div>

      <div className="bd pb">
        <div className="seg">
          <Link to={`/calendar/day?date=${selectedIso}&view=day`}>Day</Link>
          <Link to={`/calendar/day?date=${selectedIso}&view=week`}>Week</Link>
          <Link className="on" to="/calendar">Month</Link>
          <Link to={`/calendar/day?date=${selectedIso}&view=agenda`}>Agenda</Link>
        </div>

        <div className="cal">
          <b>MON</b><b>TUE</b><b>WED</b><b>THU</b><b>FRI</b><b>SAT</b><b>SUN</b>
          {calendarCells.map((c) => (
            <button
              key={c.iso}
              type="button"
              onClick={() => setSelectedDate(c.date)}
              className={[
                c.otherMonth ? 'o' : '',
                c.isToday ? 't' : '',
                !c.isToday && c.isSelected ? 'sel' : '',
                c.hasEvent ? 'e' : '',
              ].join(' ')}
            >
              {c.day}
            </button>
          ))}
        </div>

        <div className="sec">
          <span className="h2">
            {selectedDate.toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}
          </span>
          <Link className="ac b sm" to={`/calendar/day?date=${selectedIso}`}>
            Open day
          </Link>
        </div>

        <div className="card" style={{ padding: '4px 16px' }}>
          {dayEvents.length === 0 && dayTasks.length === 0 ? (
            <div className="li">
              <span className="sm mu">No events or due tasks on this day.</span>
            </div>
          ) : (
            <div className="list">
              {dayEvents.map((ev) => (
                <div key={ev.id} className="li">
                  <div className="sm b" style={{ width: 44, color: 'var(--mu)' }}>
                    {new Date(ev.start_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false })}
                  </div>
                  <div className="sp">
                    <div className="b">{ev.title}</div>
                    <div className="sm mu" style={{ textTransform: 'capitalize' }}>
                      {ev.event_type.replace('_', ' ')} · {ev.calendar_source}
                    </div>
                  </div>
                  <i className="dot" style={{ background: ev.color || 'var(--bl)' }} />
                </div>
              ))}
              {dayTasks.map((t) => (
                <Link key={t.id} to={`/tasks/${t.id}`} className="li">
                  <div className="sm b" style={{ width: 44, color: 'var(--mu)' }}>Due</div>
                  <div className="sp">
                    <div className="b">{t.title}</div>
                    <div className="sm mu">Task · {t.estimated_minutes} min</div>
                  </div>
                  <i className="dot" style={{ background: 'var(--or)' }} />
                </Link>
              ))}
            </div>
          )}
        </div>
      </div>

      <Link className="fab" to={`/calendar/new?date=${selectedIso}`} aria-label="New event">
        <PlusIcon className="ic lg" />
      </Link>
    </AppShell>
  );
};

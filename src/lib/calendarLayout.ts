import type { CalendarEvent } from '../types/taskora';

export interface PositionedEvent {
  event: CalendarEvent;
  startHour: number;
  durationHours: number;
  colIndex: number;
  colCount: number;
}

export function layoutOverlappingEvents(dayEvents: CalendarEvent[]): {
  items: PositionedEvent[];
  minHour: number;
  maxHour: number;
} {
  if (dayEvents.length === 0) {
    return { items: [], minHour: 8, maxHour: 19 };
  }

  let minHr = 8;
  let maxHr = 19;

  const normalized = dayEvents
    .map((event) => {
      const s = new Date(event.start_at);
      const e = new Date(event.end_at);
      const startHour = s.getHours() + s.getMinutes() / 60;
      const rawDur = (e.getTime() - s.getTime()) / 3600000;
      const durationHours = Math.max(0.5, Number.isFinite(rawDur) && rawDur > 0 ? rawDur : 0.75);
      const endHour = startHour + durationHours;
      if (Math.floor(startHour) < minHr) minHr = Math.max(0, Math.floor(startHour));
      if (Math.ceil(endHour) > maxHr) maxHr = Math.min(23, Math.ceil(endHour));
      return { event, startHour, endHour, durationHours };
    })
    .sort((a, b) => a.startHour - b.startHour || b.durationHours - a.durationHours);

  // Cluster overlapping events into connected groups and assign non-overlapping columns
  const items: PositionedEvent[] = [];
  let group: typeof normalized = [];
  let groupMaxEnd = -1;

  const flushGroup = () => {
    if (group.length === 0) return;
    const colEndTimes: number[] = [];
    const assigned: Array<{ entry: (typeof normalized)[0]; colIndex: number }> = [];

    for (const item of group) {
      let col = colEndTimes.findIndex((endT) => endT <= item.startHour + 0.001);
      if (col === -1) {
        col = colEndTimes.length;
        colEndTimes.push(item.endHour);
      } else {
        colEndTimes[col] = item.endHour;
      }
      assigned.push({ entry: item, colIndex: col });
    }

    const colCount = Math.max(1, colEndTimes.length);
    for (const a of assigned) {
      items.push({
        event: a.entry.event,
        startHour: a.entry.startHour,
        durationHours: a.entry.durationHours,
        colIndex: a.colIndex,
        colCount,
      });
    }
    group = [];
    groupMaxEnd = -1;
  };

  for (const item of normalized) {
    if (group.length > 0 && item.startHour >= groupMaxEnd - 0.001) {
      flushGroup();
    }
    group.push(item);
    groupMaxEnd = Math.max(groupMaxEnd, item.endHour);
  }
  flushGroup();

  return { items, minHour: minHr, maxHour: maxHr };
}

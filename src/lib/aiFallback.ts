import type { ExtractedTaskDraft, TaskPriority } from '../types/taskora';
import { toLocalDateIso } from './date';

export function parseCaptureLocally(rawText: string): ExtractedTaskDraft[] {
  const parts = rawText
    .split(/(?:,\s*and\s+|,\s+|\.\s+|\n+|;\s+)/i)
    .map((s) => s.replace(/^(i need to|need to|please|remember to|todo:)\s+/i, '').trim())
    .filter((s) => s.length >= 3);

  const items = parts.length > 0 ? parts : [rawText.trim()].filter(Boolean);

  return items.slice(0, 8).map((chunk, idx) => {
    const lower = chunk.toLowerCase();
    let priority: TaskPriority = 'medium';
    if (lower.includes('urgent') || lower.includes('asap') || lower.includes('today')) priority = 'high';
    if (lower.includes('by thursday') || lower.includes('by friday') || lower.includes('deadline')) priority = 'high';

    let dueLabel = 'This week';
    let dueDate: string | null = null;
    const now = new Date();
    if (lower.includes('tomorrow')) {
      dueLabel = 'Tomorrow';
      dueDate = toLocalDateIso(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1));
    } else if (lower.includes('today')) {
      dueLabel = 'Today';
      dueDate = toLocalDateIso(now);
    } else if (lower.includes('next week')) {
      dueLabel = 'Next week';
      dueDate = toLocalDateIso(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 7));
    }

    const cleanTitle = chunk.charAt(0).toUpperCase() + chunk.slice(1).replace(/\.$/, '');
    return {
      id: `draft-${Date.now()}-${idx}`,
      selected: true,
      title: cleanTitle,
      due_date: dueDate,
      due_label: dueLabel,
      priority,
      project_name: 'General',
      subtasks: [],
    };
  });
}

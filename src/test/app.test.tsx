import { describe, expect, it } from 'vitest';
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { ToastProvider } from '../context/ToastContext';
import { ThemeProvider } from '../context/ThemeContext';
import { AuthProvider } from '../context/AuthContext';
import { WorkspaceProvider } from '../context/WorkspaceContext';
import { WelcomeScreen } from '../screens/auth/WelcomeScreen';
import { SignInScreen } from '../screens/auth/SignInScreen';
import { CreateAccountScreen } from '../screens/auth/CreateAccountScreen';
import { parseCaptureLocally } from '../lib/aiFallback';
import { getLocalDateKey, parseLocalDate, toLocalDateIso } from '../lib/date';
import { layoutOverlappingEvents } from '../lib/calendarLayout';
import { getContrastText, buildModeTheme, DEFAULT_THEME, THEME_PRESETS, applyThemeToDocument } from '../lib/themes';
import { isSoundEnabled, playUiSound, setSoundEnabled } from '../lib/sound';
import type { CalendarEvent } from '../types/taskora';

const Providers: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <MemoryRouter>
    <ToastProvider>
      <ThemeProvider>
        <AuthProvider>
          <WorkspaceProvider>{children}</WorkspaceProvider>
        </AuthProvider>
      </ThemeProvider>
    </ToastProvider>
  </MemoryRouter>
);

function makeEvent(id: string, startHour: number, endHour: number): CalendarEvent {
  const base = new Date(2026, 11, 2, 0, 0, 0);
  const start = new Date(base.getFullYear(), base.getMonth(), base.getDate(), Math.floor(startHour), (startHour % 1) * 60);
  const end = new Date(base.getFullYear(), base.getMonth(), base.getDate(), Math.floor(endHour), (endHour % 1) * 60);
  return {
    id,
    workspace_id: 'ws-1',
    owner_id: 'user-1',
    project_id: null,
    task_id: null,
    title: `Event ${id}`,
    event_type: 'event',
    start_at: start.toISOString(),
    end_at: end.toISOString(),
    repeat_rule: 'never',
    reminder_minutes: 15,
    calendar_source: 'Taskora',
    sync_targets: [],
    color: '#38bdf8',
    created_at: start.toISOString(),
  };
}

describe('Taskora Core & Auth UI', () => {
  it('renders Welcome screen preserving brand identity, slides, and CTAs', () => {
    render(
      <Providers>
        <WelcomeScreen />
      </Providers>
    );
    expect(screen.getByText('TASKORA')).toBeInTheDocument();
    expect(screen.getByText(/Your work\./i)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Create account' })).toHaveAttribute('href', '/sign-up');
    expect(screen.getByRole('link', { name: 'Sign in' })).toHaveAttribute('href', '/sign-in');

    fireEvent.click(screen.getByRole('button', { name: 'Slide 2' }));
    expect(screen.getByText(/Daily schedule built around your deadlines/i)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Next slide' }));
    expect(screen.getByText(/Gemini, Groq, OpenRouter, Claude & OpenAI/i)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Previous slide' }));
    expect(screen.getByText(/Daily schedule built around your deadlines/i)).toBeInTheDocument();
  });

  it('toggles sound preference and safely handles sound playback in jsdom', () => {
    expect(isSoundEnabled()).toBe(true);
    setSoundEnabled(false);
    expect(isSoundEnabled()).toBe(false);
    expect(() => playUiSound('task_complete')).not.toThrow();
    setSoundEnabled(true);
    expect(isSoundEnabled()).toBe(true);
    expect(() => playUiSound('task_add')).not.toThrow();
  });

  it('renders Sign in screen with password visibility toggle', () => {
    render(
      <Providers>
        <SignInScreen />
      </Providers>
    );
    expect(screen.getByText('Welcome back')).toBeInTheDocument();
    const pwInput = screen.getByLabelText('Password') as HTMLInputElement;
    expect(pwInput.type).toBe('password');
    fireEvent.click(screen.getByRole('button', { name: 'Show' }));
    expect(pwInput.type).toBe('text');
  });

  it('renders Create account screen with password strength meter', () => {
    render(
      <Providers>
        <CreateAccountScreen />
      </Providers>
    );
    expect(screen.getByText('Create your workspace')).toBeInTheDocument();
    fireEvent.change(screen.getByLabelText('Password'), { target: { value: 'StrongP@ss123!' } });
    expect(screen.getByText('Strong')).toBeInTheDocument();
  });

  it('parses natural language capture into structured task drafts', () => {
    const drafts = parseCaptureLocally(
      'I need to finish my website by Thursday, study Google Cloud tomorrow, and call three schools next week.'
    );
    expect(drafts.length).toBe(3);
    expect(drafts[0].priority).toBe('high');
    expect(drafts[1].due_label).toBe('Tomorrow');
    expect(drafts[2].due_label).toBe('Next week');
  });

  it('computes accessible contrast and applies all 8 preset themes', () => {
    expect(getContrastText('#C5F45B')).toBe('#090909');
    expect(getContrastText('#111111')).toBe('#ffffff');
    expect(THEME_PRESETS).toHaveLength(8);
    const light = buildModeTheme('light', DEFAULT_THEME);
    expect(light.background_color).toBe('#f7f7f5');
    expect(light.text_color).toBe('#111111');
    applyThemeToDocument(light);
    expect(document.documentElement.style.getPropertyValue('--bg')).toBe('#f7f7f5');
  });

  it('preserves local calendar dates without UTC off-by-one shifts', () => {
    const localMidnight = new Date(2026, 11, 1, 0, 0, 0);
    expect(toLocalDateIso(localMidnight)).toBe('2026-12-01');
    expect(getLocalDateKey('2026-12-01')).toBe('2026-12-01');
    const parsed = parseLocalDate('2026-12-01');
    expect(parsed.getFullYear()).toBe(2026);
    expect(parsed.getMonth()).toBe(11);
    expect(parsed.getDate()).toBe(1);
  });

  it('lays out overlapping calendar events into side-by-side non-overlapping columns and expands hours', () => {
    const { items, minHour, maxHour } = layoutOverlappingEvents([
      makeEvent('a', 6.5, 9),
      makeEvent('b', 8, 10),
      makeEvent('c', 11, 12),
      makeEvent('d', 19, 21),
    ]);
    expect(minHour).toBe(6);
    expect(maxHour).toBe(21);
    const evA = items.find((i) => i.event.id === 'a')!;
    const evB = items.find((i) => i.event.id === 'b')!;
    const evC = items.find((i) => i.event.id === 'c')!;
    expect(evA.colCount).toBe(2);
    expect(evB.colCount).toBe(2);
    expect(evA.colIndex).not.toBe(evB.colIndex);
    expect(evC.colCount).toBe(1);
    expect(evC.colIndex).toBe(0);
  });
});

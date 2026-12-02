import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { ToastProvider } from '../context/ToastContext';
import { ThemeProvider } from '../context/ThemeContext';
import { AuthProvider } from '../context/AuthContext';
import { WorkspaceProvider } from '../context/WorkspaceContext';
import { WelcomeScreen } from '../screens/auth/WelcomeScreen';
import { SignInScreen } from '../screens/auth/SignInScreen';
import { CreateAccountScreen } from '../screens/auth/CreateAccountScreen';
import { parseCaptureLocally } from '../lib/aiFallback';
import { getContrastText, buildModeTheme, DEFAULT_THEME, THEME_PRESETS } from '../lib/themes';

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

describe('Taskora Core & Auth UI', () => {
  it('renders Welcome screen preserving brand identity and CTAs', () => {
    render(
      <Providers>
        <WelcomeScreen />
      </Providers>
    );
    expect(screen.getByText('TASKORA')).toBeInTheDocument();
    expect(screen.getByText(/Your work\./i)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Create account' })).toHaveAttribute('href', '/sign-up');
    expect(screen.getByRole('link', { name: 'Sign in' })).toHaveAttribute('href', '/sign-in');
  });

  it('renders Sign in and Create account screens', () => {
    render(
      <Providers>
        <SignInScreen />
      </Providers>
    );
    expect(screen.getByText('Welcome back')).toBeInTheDocument();

    render(
      <Providers>
        <CreateAccountScreen />
      </Providers>
    );
    expect(screen.getByText('Create your workspace')).toBeInTheDocument();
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

  it('computes accessible contrast and all 8 preset themes', () => {
    expect(getContrastText('#C5F45B')).toBe('#090909');
    expect(getContrastText('#111111')).toBe('#ffffff');
    expect(THEME_PRESETS).toHaveLength(8);
    const light = buildModeTheme('light', DEFAULT_THEME);
    expect(light.background_color).toBe('#f7f7f5');
    expect(light.text_color).toBe('#111111');
  });
});

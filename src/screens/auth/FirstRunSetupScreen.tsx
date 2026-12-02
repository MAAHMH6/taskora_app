import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { GeminiStarIcon, ProviderOrbIcon, SparkleIcon } from '../../components/Icons';
import { Switch } from '../../components/UI';
import { useTheme } from '../../context/ThemeContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { buildModeTheme, THEME_PRESETS, type ThemePreset } from '../../lib/themes';

export const FirstRunSetupScreen: React.FC = () => {
  const navigate = useNavigate();
  const { theme, setThemeLocal, saveTheme } = useTheme();
  const { updateUserPreferences, createProject, createTask } = useWorkspace();
  const { showToast } = useToast();

  const [selectedPreset, setSelectedPreset] = useState(theme.preset_name || 'Lime Noir');
  const [seedStarterData, setSeedStarterData] = useState(true);
  const [saving, setSaving] = useState(false);

  const pickPreset = (preset: ThemePreset) => {
    setSelectedPreset(preset.name);
    const base = buildModeTheme(preset.mode, {
      ...theme,
      preset_name: preset.name,
      accent_color: preset.accent,
      primary_color: preset.accent,
      button_color: preset.accent,
      highlight_color: preset.accent,
    });
    setThemeLocal(base);
  };

  const handleFinish = async () => {
    setSaving(true);
    try {
      await saveTheme(theme);
      await updateUserPreferences({ onboarding_completed: true });
      if (seedStarterData) {
        const proj = await createProject({ name: 'Getting Started', color: theme.accent_color, description: 'Initial workspace checklist' });
        await createTask({
          title: 'Explore Taskora Dashboard & AI Inbox',
          priority: 'high',
          project_id: proj?.id ?? null,
          due_date: new Date(Date.now() + 86400000).toISOString(),
          estimated_minutes: 25,
          subtasks: ['Review today focus', 'Try AI text capture'],
        });
      }
      showToast('Workspace ready!', 'ok');
      navigate('/dashboard');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to save setup', 'er');
    } finally {
      setSaving(false);
    }
  };

  return (
    <AppShell showSidebar={false}>
      <div className="top">
        <span className="lab sp">Step 2 of 3</span>
        <Link className="b ac" to="/dashboard">
          Skip
        </Link>
      </div>

      <div className="bd" style={{ gap: 16 }}>
        <div className="row" style={{ gap: 6 }}>
          <i className="bar sp"><i style={{ width: '100%' }} /></i>
          <i className="bar sp"><i style={{ width: '60%' }} /></i>
          <i className="bar sp" />
        </div>

        <div>
          <h1 style={{ fontSize: 30, fontWeight: 800, letterSpacing: '-0.03em' }}>Make it yours</h1>
          <p className="mu" style={{ marginTop: 6 }}>
            Pick a theme. You can change every colour later.
          </p>
        </div>

        <div className="grid2" style={{ gap: 10 }}>
          {THEME_PRESETS.map((preset) => {
            const active = selectedPreset === preset.name;
            const isLight = preset.mode === 'light';
            return (
              <button
                key={preset.name}
                type="button"
                className="card"
                onClick={() => pickPreset(preset)}
                style={{
                  padding: 12,
                  borderColor: active ? 'var(--ac)' : 'var(--line)',
                  background: preset.cardBg,
                  color: isLight ? '#111111' : '#ffffff',
                  cursor: 'pointer',
                  textAlign: 'left',
                }}
              >
                <div className="row">
                  <i style={{ width: 26, height: 26, borderRadius: 9, background: preset.accent, flexShrink: 0 }} />
                  <span className="b ell">{preset.name}</span>
                </div>
              </button>
            );
          })}
        </div>

        <div className="card" style={{ padding: '12px 16px' }}>
          <div className="row">
            <div className="sp">
              <div className="b">Add starter checklist</div>
              <div className="sm mu">Creates a sample project & task to get started</div>
            </div>
            <Switch checked={seedStarterData} onChange={setSeedStarterData} ariaLabel="Add starter checklist" />
          </div>
        </div>

        <div className="row" style={{ marginTop: 4 }}>
          <span className="h2 sp">Connect an AI</span>
          <span className="tag">Optional</span>
        </div>

        <div className="card" style={{ padding: '4px 16px' }}>
          <div className="list">
            <div className="li">
              <div className="ico"><GeminiStarIcon /></div>
              <div className="sp">
                <div className="b">Gemini / Google</div>
                <div className="sm mu">Free tier available</div>
              </div>
              <Link className="btn s" to="/ai/connect/gemini">Connect</Link>
            </div>
            <div className="li">
              <div className="ico"><SparkleIcon /></div>
              <div className="sp">
                <div className="b">Groq (Llama / GPT-OSS)</div>
                <div className="sm mu">Free tier + Whisper voice</div>
              </div>
              <Link className="btn dark s" to="/ai/connect/groq">Connect</Link>
            </div>
            <div className="li">
              <div className="ico"><ProviderOrbIcon /></div>
              <div className="sp">
                <div className="b">Claude / OpenAI</div>
                <div className="sm mu">Bring your own key</div>
              </div>
              <Link className="btn dark s" to="/ai/connections">Browse</Link>
            </div>
          </div>
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleFinish} disabled={saving}>
          {saving ? 'Preparing workspace…' : 'Open my workspace'}
        </button>
      </div>
    </AppShell>
  );
};

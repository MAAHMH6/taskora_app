import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { CheckIcon, LogoChecksIcon } from '../../components/Icons';
import { BackButton, Switch } from '../../components/UI';
import { useTheme } from '../../context/ThemeContext';
import { useToast } from '../../context/ToastContext';
import { isSoundEnabled, playUiSound, setSoundEnabled } from '../../lib/sound';
import { ACCENT_SWATCHES, buildModeTheme, getContrastText, THEME_PRESETS } from '../../lib/themes';
import type { UserTheme } from '../../types/taskora';

const COLOR_TOKENS: Array<{ key: keyof UserTheme; label: string }> = [
  { key: 'primary_color', label: 'Primary color' },
  { key: 'secondary_color', label: 'Secondary color' },
  { key: 'accent_color', label: 'Accent color' },
  { key: 'background_color', label: 'Background color' },
  { key: 'sidebar_color', label: 'Sidebar color' },
  { key: 'card_background', label: 'Card background' },
  { key: 'text_color', label: 'Text color' },
  { key: 'border_color', label: 'Border color' },
  { key: 'button_color', label: 'Button color' },
  { key: 'highlight_color', label: 'Highlight color' },
  { key: 'success_color', label: 'Success color' },
  { key: 'warning_color', label: 'Warning color' },
  { key: 'error_color', label: 'Error color' },
];

const WIDGET_LABELS: Record<string, string> = {
  focus_ring: "Today's focus card",
  quick_actions: 'Quick action buttons',
  today_tasks: 'Today task list',
  upcoming_deadlines: 'Upcoming deadlines',
};

export const AppearanceScreen: React.FC = () => {
  const navigate = useNavigate();
  const { theme, dashboardWidgets, navPrefs, setThemeLocal, saveTheme, resetTheme, saveDashboardWidgets, saveNavPrefs } = useTheme();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'themes' | 'colors' | 'layout' | 'typography' | 'display'>('themes');
  const [saving, setSaving] = useState(false);
  const [soundsOn, setSoundsOn] = useState(() => isSoundEnabled());

  const onAccentText = getContrastText(theme.accent_color);
  const isDarkPreview = theme.mode === 'dark' || (theme.mode === 'system' && window.matchMedia?.('(prefers-color-scheme: dark)').matches);

  const updateField = <K extends keyof UserTheme>(key: K, val: UserTheme[K]) => {
    setThemeLocal({ ...theme, [key]: val });
  };

  const setAccentEverywhere = (hex: string) => {
    setThemeLocal({
      ...theme,
      accent_color: hex,
      primary_color: hex,
      button_color: hex,
      highlight_color: hex,
    });
  };

  const handleSave = async () => {
    setSaving(true);
    try {
      await saveTheme(theme);
      showToast('Theme saved & synced', 'ok');
      navigate('/settings');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Save failed', 'er');
    } finally {
      setSaving(false);
    }
  };

  const handleReset = async () => {
    await resetTheme();
    showToast('Reset to Lime Noir default', 'info');
  };

  const toggleWidget = (w: string) => {
    const next = dashboardWidgets.includes(w)
      ? dashboardWidgets.filter((x) => x !== w)
      : [...dashboardWidgets, w];
    saveDashboardWidgets(next);
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Appearance</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="chips">
          {(
            [
              ['themes', 'Themes'],
              ['colors', 'Colors'],
              ['layout', 'Layout'],
              ['typography', 'Typography'],
              ['display', 'Display'],
            ] as const
          ).map(([k, l]) => (
            <button key={k} type="button" className={`chip ${tab === k ? 'on' : ''}`} onClick={() => setTab(k)}>
              {l}
            </button>
          ))}
        </div>

        {tab === 'themes' && (
          <>
            <div className="seg">
              {(['dark', 'light', 'system'] as const).map((m) => (
                <button
                  key={m}
                  type="button"
                  className={theme.mode === m ? 'on' : ''}
                  style={{ textTransform: 'capitalize' }}
                  onClick={() => setThemeLocal(buildModeTheme(m, theme))}
                >
                  {m}
                </button>
              ))}
            </div>

            <div
              style={{
                borderRadius: 20,
                padding: 16,
                border: `1px solid ${theme.border_color}`,
                background: theme.background_color,
                color: theme.text_color,
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
                <span
                  style={{
                    width: 28,
                    height: 28,
                    borderRadius: 9,
                    display: 'grid',
                    placeItems: 'center',
                    background: theme.accent_color,
                    color: onAccentText,
                  }}
                >
                  <LogoChecksIcon className="ic sm" />
                </span>
                <b style={{ fontSize: 15 }}>Taskora</b>
                <span style={{ flex: 1 }} />
                <span
                  style={{
                    fontSize: 11,
                    fontWeight: 800,
                    padding: '3px 9px',
                    borderRadius: 99,
                    background: theme.accent_color,
                    color: onAccentText,
                  }}
                >
                  Preview
                </span>
              </div>
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 10,
                  padding: '10px 12px',
                  borderRadius: 12,
                  marginBottom: 8,
                  background: theme.secondary_color,
                }}
              >
                <span
                  style={{
                    width: 20,
                    height: 20,
                    borderRadius: 7,
                    background: theme.accent_color,
                    display: 'grid',
                    placeItems: 'center',
                    color: onAccentText,
                  }}
                >
                  <CheckIcon className="ic sm" style={{ width: 13, height: 13 }} />
                </span>
                <b style={{ fontSize: 13 }}>Complete project work</b>
              </div>
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 10,
                  padding: '10px 12px',
                  borderRadius: 12,
                  marginBottom: 8,
                  background: theme.secondary_color,
                }}
              >
                <span style={{ width: 20, height: 20, borderRadius: 7, border: '2px solid #777' }} />
                <b style={{ fontSize: 13 }}>Review weekly schedule</b>
              </div>
              <div
                style={{
                  height: 42,
                  borderRadius: 12,
                  background: theme.button_color,
                  color: onAccentText,
                  display: 'grid',
                  placeItems: 'center',
                  fontWeight: 800,
                  fontSize: 14,
                  marginTop: 10,
                }}
              >
                Create new task
              </div>
            </div>

            <div>
              <div className="sec" style={{ marginBottom: 10 }}>
                <span className="lab">Accent color</span>
                <b className="sm" style={{ letterSpacing: '0.04em' }}>{theme.accent_color.toUpperCase()}</b>
              </div>
              <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', alignItems: 'center' }}>
                {ACCENT_SWATCHES.map((s) => (
                  <button
                    key={s.name}
                    type="button"
                    aria-label={s.name}
                    onClick={() => setAccentEverywhere(s.hex)}
                    style={{
                      width: 40,
                      height: 40,
                      borderRadius: '50%',
                      padding: 0,
                      cursor: 'pointer',
                      background: s.hex,
                      border: `3px solid ${s.hex.toUpperCase() === theme.accent_color.toUpperCase() ? 'var(--tx)' : 'transparent'}`,
                    }}
                  />
                ))}
                <input
                  type="color"
                  aria-label="Custom accent color"
                  value={theme.accent_color}
                  onChange={(e) => setAccentEverywhere(e.target.value)}
                  style={{ width: 40, height: 40, borderRadius: '50%', border: '2px solid var(--line)', background: 'transparent', cursor: 'pointer', padding: 0 }}
                />
              </div>
            </div>

            <div className="lab">Presets</div>
            <div className="grid2" style={{ gap: 8 }}>
              {THEME_PRESETS.map((p) => (
                <button
                  key={p.name}
                  type="button"
                  className="card"
                  style={{
                    padding: 10,
                    background: p.cardBg,
                    color: p.mode === 'light' ? '#111' : '#fff',
                    borderColor: theme.preset_name === p.name ? 'var(--ac)' : 'var(--line)',
                    cursor: 'pointer',
                    textAlign: 'left',
                  }}
                  onClick={() =>
                    setThemeLocal(
                      buildModeTheme(p.mode, {
                        ...theme,
                        preset_name: p.name,
                        accent_color: p.accent,
                        primary_color: p.accent,
                        button_color: p.accent,
                        highlight_color: p.accent,
                      })
                    )
                  }
                >
                  <div className="row">
                    <i style={{ width: 20, height: 20, borderRadius: 6, background: p.accent }} />
                    <span className="sm b ell">{p.name}</span>
                  </div>
                </button>
              ))}
            </div>
          </>
        )}

        {tab === 'colors' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {COLOR_TOKENS.map(({ key, label }) => {
                const value = String(theme[key]);
                return (
                  <div key={key} className="li">
                    <span className="sp b">{label}</span>
                    <input
                      type="text"
                      value={value}
                      onChange={(e) => updateField(key, e.target.value as never)}
                      style={{
                        width: 82,
                        background: 'var(--s2)',
                        border: '1px solid var(--line)',
                        borderRadius: 8,
                        padding: '4px 8px',
                        color: 'var(--tx)',
                        fontSize: 12,
                        fontWeight: 700,
                      }}
                    />
                    <input
                      type="color"
                      value={value.startsWith('#') && value.length === 7 ? value : '#C5F45B'}
                      onChange={(e) => updateField(key, e.target.value as never)}
                      style={{ width: 32, height: 32, border: 0, background: 'transparent', cursor: 'pointer', padding: 0 }}
                    />
                  </div>
                );
              })}
            </div>
          </div>
        )}

        {tab === 'layout' && (
          <div className="col" style={{ gap: 14 }}>
            <div>
              <span className="fl">Density</span>
              <div className="seg">
                {(['compact', 'comfortable', 'spacious'] as const).map((d) => (
                  <button
                    key={d}
                    type="button"
                    className={theme.density === d ? 'on' : ''}
                    style={{ textTransform: 'capitalize' }}
                    onClick={() => updateField('density', d)}
                  >
                    {d}
                  </button>
                ))}
              </div>
            </div>

            <div>
              <span className="fl">Corners</span>
              <div className="seg">
                {(['sharp', 'rounded', 'pill'] as const).map((c) => (
                  <button
                    key={c}
                    type="button"
                    className={theme.corners === c ? 'on' : ''}
                    style={{ textTransform: 'capitalize' }}
                    onClick={() => updateField('corners', c)}
                  >
                    {c}
                  </button>
                ))}
              </div>
            </div>

            <div className="lab">Dashboard widgets</div>
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                {Object.entries(WIDGET_LABELS).map(([k, label]) => (
                  <div key={k} className="li">
                    <span className="sp b">{label}</span>
                    <Switch checked={dashboardWidgets.includes(k)} onChange={() => toggleWidget(k)} />
                  </div>
                ))}
              </div>
            </div>

            <div className="lab">Navigation preferences</div>
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                <div className="li">
                  <span className="sp b">Compact navigation</span>
                  <Switch checked={navPrefs.compact_nav} onChange={(v) => saveNavPrefs({ ...navPrefs, compact_nav: v })} />
                </div>
                <div className="li">
                  <span className="sp b">Collapse desktop sidebar</span>
                  <Switch checked={navPrefs.sidebar_collapsed} onChange={(v) => saveNavPrefs({ ...navPrefs, sidebar_collapsed: v })} />
                </div>
              </div>
            </div>
          </div>
        )}

        {tab === 'typography' && (
          <div className="col" style={{ gap: 14 }}>
            <div>
              <span className="fl">Font family</span>
              <div className="card" style={{ padding: '4px 16px' }}>
                <div className="list">
                  {['Manrope', 'Inter', 'Plus Jakarta Sans', 'Space Grotesk', 'System'].map((f) => (
                    <div key={f} className="li" style={{ cursor: 'pointer' }} onClick={() => updateField('font_family', f)}>
                      <span className="sp b" style={{ fontFamily: f }}>{f}</span>
                      {theme.font_family === f && <span className="tag ac">Active</span>}
                    </div>
                  ))}
                </div>
              </div>
            </div>
            <div>
              <span className="fl">Text size</span>
              <div className="seg">
                {(['small', 'medium', 'large'] as const).map((s) => (
                  <button
                    key={s}
                    type="button"
                    className={theme.font_scale === s ? 'on' : ''}
                    style={{ textTransform: 'capitalize' }}
                    onClick={() => updateField('font_scale', s)}
                  >
                    {s}
                  </button>
                ))}
              </div>
            </div>
          </div>
        )}

        {tab === 'display' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              <div className="li">
                <span className="sp b">Density</span>
                <span className="mu" style={{ textTransform: 'capitalize' }}>{theme.density}</span>
              </div>
              <div className="li">
                <span className="sp b">Corners</span>
                <span className="mu" style={{ textTransform: 'capitalize' }}>{theme.corners}</span>
              </div>
              <div className="li">
                <span className="sp b">Active mode</span>
                <span className="mu">{isDarkPreview ? 'Dark' : 'Light'}</span>
              </div>
              <div className="li">
                <span className="sp b">Reduce motion</span>
                <Switch checked={theme.reduce_motion} onChange={(v) => updateField('reduce_motion', v)} />
              </div>
              <div className="li">
                <div className="sp">
                  <div className="b">Sound effects</div>
                  <div className="sm mu">Subtle chimes for adding, completing, and reminders</div>
                </div>
                <Switch
                  checked={soundsOn}
                  onChange={(v) => {
                    setSoundsOn(v);
                    setSoundEnabled(v);
                    if (v) playUiSound('task_complete');
                  }}
                />
              </div>
            </div>
          </div>
        )}
      </div>

      <div className="dock">
        <button type="button" className="btn dark" style={{ padding: '0 16px' }} onClick={handleReset}>
          Reset
        </button>
        <button type="button" className="btn sp" onClick={handleSave} disabled={saving}>
          {saving ? 'Saving…' : 'Save theme'}
        </button>
      </div>
    </AppShell>
  );
};

import type { UserTheme } from '../types/taskora';

export interface ThemePreset {
  name: string;
  accent: string;
  bg: string;
  cardBg: string;
  mode: 'dark' | 'light';
}

// Presets from 04_First-run setup.html and 39_Appearance and personalization.html
export const THEME_PRESETS: ThemePreset[] = [
  { name: 'Lime Noir', accent: '#C5F45B', bg: '#090909', cardBg: '#0b0b0b', mode: 'dark' },
  { name: 'Ocean Blue', accent: '#38BDF8', bg: '#0a1628', cardBg: '#0a1628', mode: 'dark' },
  { name: 'Purple Dream', accent: '#A78BFA', bg: '#15102a', cardBg: '#15102a', mode: 'dark' },
  { name: 'Forest', accent: '#4ADE80', bg: '#0b1d12', cardBg: '#0b1d12', mode: 'dark' },
  { name: 'Rose', accent: '#FB7185', bg: '#2a1118', cardBg: '#2a1118', mode: 'dark' },
  { name: 'Sunset', accent: '#FB923C', bg: '#2a1a0e', cardBg: '#2a1a0e', mode: 'dark' },
  { name: 'Minimal White', accent: '#111111', bg: '#ffffff', cardBg: '#ffffff', mode: 'light' },
  { name: 'Cyber', accent: '#00F5D4', bg: '#0b1118', cardBg: '#0b1118', mode: 'dark' },
];

export const ACCENT_SWATCHES = [
  { name: 'Lime Noir', hex: '#C5F45B' },
  { name: 'Ocean Blue', hex: '#38BDF8' },
  { name: 'Purple Dream', hex: '#A78BFA' },
  { name: 'Forest', hex: '#4ADE80' },
  { name: 'Rose', hex: '#FB7185' },
  { name: 'Sunset', hex: '#FB923C' },
  { name: 'Cyber', hex: '#00F5D4' },
  { name: 'Amber', hex: '#FACC15' },
];

export const DEFAULT_THEME: UserTheme = {
  mode: 'dark',
  preset_name: 'Lime Noir',
  primary_color: '#C5F45B',
  secondary_color: '#1c1c1c',
  accent_color: '#C5F45B',
  background_color: '#090909',
  sidebar_color: '#0e0e0e',
  card_background: '#131313',
  text_color: '#ffffff',
  border_color: '#2b2b2b',
  button_color: '#C5F45B',
  highlight_color: '#C5F45B',
  success_color: '#4ade80',
  warning_color: '#fbbf24',
  error_color: '#f87171',
  font_family: 'Manrope',
  font_scale: 'medium',
  density: 'comfortable',
  corners: 'rounded',
  reduce_motion: false,
};

export function getContrastText(hex: string): string {
  const clean = hex.replace('#', '');
  if (clean.length !== 6) return '#090909';
  const r = parseInt(clean.slice(0, 2), 16);
  const g = parseInt(clean.slice(2, 4), 16);
  const b = parseInt(clean.slice(4, 6), 16);
  const lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  return lum > 0.52 ? '#090909' : '#ffffff';
}

export function buildModeTheme(mode: 'dark' | 'light' | 'system', base: UserTheme): UserTheme {
  const prefersDark = typeof window !== 'undefined' && window.matchMedia?.('(prefers-color-scheme: dark)').matches;
  const effectiveDark = mode === 'system' ? prefersDark : mode === 'dark';

  if (effectiveDark) {
    return {
      ...base,
      mode,
      background_color: '#090909',
      sidebar_color: '#0e0e0e',
      card_background: '#131313',
      secondary_color: '#1c1c1c',
      text_color: '#ffffff',
      border_color: '#2b2b2b',
    };
  }
  return {
    ...base,
    mode,
    background_color: '#f7f7f5',
    sidebar_color: '#efefe9',
    card_background: '#ffffff',
    secondary_color: '#ecece6',
    text_color: '#111111',
    border_color: '#e2e2dc',
  };
}

export function applyThemeToDocument(theme: UserTheme): void {
  if (typeof document === 'undefined') return;
  const root = document.documentElement;
  const prefersDark = typeof window !== 'undefined' && window.matchMedia?.('(prefers-color-scheme: dark)').matches;
  const isDark = theme.mode === 'system' ? prefersDark : theme.mode === 'dark';

  const bg = theme.background_color;
  const s1 = theme.card_background;
  const s2 = theme.secondary_color;
  const s3 = isDark ? '#262626' : '#e0e0da';
  const mu = isDark ? '#a3a3a3' : '#636360';
  const onac = getContrastText(theme.accent_color);

  root.style.setProperty('--bg', bg);
  root.style.setProperty('--s1', s1);
  root.style.setProperty('--s2', s2);
  root.style.setProperty('--s3', s3);
  root.style.setProperty('--line', theme.border_color);
  root.style.setProperty('--tx', theme.text_color);
  root.style.setProperty('--mu', mu);
  root.style.setProperty('--ac', theme.accent_color);
  root.style.setProperty('--onac', onac);
  root.style.setProperty('--primary', theme.primary_color);
  root.style.setProperty('--secondary', theme.secondary_color);
  root.style.setProperty('--sidebar', theme.sidebar_color);
  root.style.setProperty('--card', theme.card_background);
  root.style.setProperty('--button', theme.button_color);
  root.style.setProperty('--highlight', theme.highlight_color);
  root.style.setProperty('--ok', theme.success_color);
  root.style.setProperty('--wn', theme.warning_color);
  root.style.setProperty('--er', theme.error_color);
  root.style.setProperty('--tabbar-bg', isDark ? '#0e0e0e' : '#ffffff');
  root.style.setProperty('--ghost-border', isDark ? '#3a3a3a' : '#d0d0c8');
  root.style.setProperty('--muted-on-hi', onac === '#090909' ? 'rgba(9,9,9,0.7)' : 'rgba(255,255,255,0.78)');

  const fontMap: Record<string, string> = {
    Manrope: "'Manrope', system-ui, -apple-system, sans-serif",
    Inter: "'Inter', system-ui, -apple-system, sans-serif",
    'Plus Jakarta Sans': "'Plus Jakarta Sans', system-ui, -apple-system, sans-serif",
    'Space Grotesk': "'Space Grotesk', system-ui, -apple-system, sans-serif",
    System: "system-ui, -apple-system, BlinkMacSystemFont, sans-serif",
  };
  root.style.setProperty('--font-family', fontMap[theme.font_family] || fontMap.Manrope);

  const scaleMap = { small: '13px', medium: '14px', large: '15.5px' };
  root.style.setProperty('--font-size-base', scaleMap[theme.font_scale] || '14px');

  const densityMap = {
    compact: { pad: '12px', gap: '10px' },
    comfortable: { pad: '16px', gap: '16px' },
    spacious: { pad: '20px', gap: '20px' },
  };
  const d = densityMap[theme.density] || densityMap.comfortable;
  root.style.setProperty('--pad-card', d.pad);
  root.style.setProperty('--gap-bd', d.gap);

  const cornerMap = {
    sharp: { r: '8px', sm: '6px', btn: '8px' },
    rounded: { r: '18px', sm: '12px', btn: '16px' },
    pill: { r: '26px', sm: '16px', btn: '24px' },
  };
  const c = cornerMap[theme.corners] || cornerMap.rounded;
  root.style.setProperty('--r', c.r);
  root.style.setProperty('--r-sm', c.sm);
  root.style.setProperty('--r-btn', c.btn);

  if (theme.reduce_motion) {
    root.classList.add('reduce-motion');
  } else {
    root.classList.remove('reduce-motion');
  }

  const metaTheme = document.querySelector('meta[name="theme-color"]');
  if (metaTheme) metaTheme.setAttribute('content', bg);
}

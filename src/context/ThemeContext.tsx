import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { applyThemeToDocument, DEFAULT_THEME } from '../lib/themes';
import { supabase } from '../lib/supabase';
import type { UserTheme } from '../types/taskora';

export interface DashboardWidgetsConfig {
  widgets: string[];
}

export interface NavPrefsConfig {
  compact_nav: boolean;
  sidebar_collapsed: boolean;
}

interface ThemeContextValue {
  theme: UserTheme;
  dashboardWidgets: string[];
  navPrefs: NavPrefsConfig;
  setThemeLocal: (next: UserTheme) => void;
  saveTheme: (next: UserTheme) => Promise<void>;
  resetTheme: () => Promise<void>;
  saveDashboardWidgets: (widgets: string[]) => Promise<void>;
  saveNavPrefs: (prefs: NavPrefsConfig) => Promise<void>;
  loadUserTheme: (userId: string) => Promise<void>;
}

const DEFAULT_WIDGETS = ['focus_ring', 'quick_actions', 'today_tasks', 'upcoming_deadlines'];
const DEFAULT_NAV_PREFS: NavPrefsConfig = { compact_nav: false, sidebar_collapsed: false };

const ThemeContext = createContext<ThemeContextValue>({
  theme: DEFAULT_THEME,
  dashboardWidgets: DEFAULT_WIDGETS,
  navPrefs: DEFAULT_NAV_PREFS,
  setThemeLocal: () => {},
  saveTheme: async () => {},
  resetTheme: async () => {},
  saveDashboardWidgets: async () => {},
  saveNavPrefs: async () => {},
  loadUserTheme: async () => {},
});

const STORAGE_KEY = 'taskora_theme_cache';

export const ThemeProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [theme, setTheme] = useState<UserTheme>(() => {
    try {
      const cached = localStorage.getItem(STORAGE_KEY);
      if (cached) return { ...DEFAULT_THEME, ...JSON.parse(cached) };
    } catch {
      // ignore storage errors
    }
    return DEFAULT_THEME;
  });
  const [dashboardWidgets, setDashboardWidgets] = useState<string[]>(DEFAULT_WIDGETS);
  const [navPrefs, setNavPrefs] = useState<NavPrefsConfig>(DEFAULT_NAV_PREFS);
  const [activeUserId, setActiveUserId] = useState<string | null>(null);

  useEffect(() => {
    applyThemeToDocument(theme);
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(theme));
    } catch {
      // ignore
    }
  }, [theme]);

  useEffect(() => {
    const mq = window.matchMedia?.('(prefers-color-scheme: dark)');
    if (!mq) return;
    const handler = () => {
      if (theme.mode === 'system') applyThemeToDocument(theme);
    };
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, [theme]);

  const loadUserTheme = useCallback(async (userId: string) => {
    setActiveUserId(userId);
    if (!supabase) return;
    const [{ data: themeRow }, { data: dashRow }, { data: navRow }] = await Promise.all([
      supabase.from('user_themes').select('*').eq('user_id', userId).maybeSingle(),
      supabase.from('dashboard_layouts').select('*').eq('user_id', userId).maybeSingle(),
      supabase.from('navigation_preferences').select('*').eq('user_id', userId).maybeSingle(),
    ]);
    if (themeRow) {
      setTheme({ ...DEFAULT_THEME, ...themeRow });
    }
    if (dashRow?.widgets_json && Array.isArray(dashRow.widgets_json)) {
      setDashboardWidgets(dashRow.widgets_json as string[]);
    }
    if (navRow) {
      setNavPrefs({
        compact_nav: Boolean(navRow.compact_nav),
        sidebar_collapsed: Boolean(navRow.sidebar_collapsed),
      });
    }
  }, []);

  const setThemeLocal = useCallback((next: UserTheme) => {
    setTheme(next);
  }, []);

  const saveTheme = useCallback(
    async (next: UserTheme) => {
      setTheme(next);
      if (!supabase || !activeUserId) return;
      const { user_id: _omit, updated_at: _upd, ...payload } = next as UserTheme & { updated_at?: string };
      const { error } = await supabase
        .from('user_themes')
        .upsert({ user_id: activeUserId, ...payload }, { onConflict: 'user_id' });
      if (error) throw error;
    },
    [activeUserId]
  );

  const resetTheme = useCallback(async () => {
    await saveTheme(DEFAULT_THEME);
  }, [saveTheme]);

  const saveDashboardWidgets = useCallback(
    async (widgets: string[]) => {
      setDashboardWidgets(widgets);
      if (!supabase || !activeUserId) return;
      await supabase
        .from('dashboard_layouts')
        .upsert({ user_id: activeUserId, widgets_json: widgets }, { onConflict: 'user_id' });
    },
    [activeUserId]
  );

  const saveNavPrefs = useCallback(
    async (prefs: NavPrefsConfig) => {
      setNavPrefs(prefs);
      if (!supabase || !activeUserId) return;
      await supabase
        .from('navigation_preferences')
        .upsert({ user_id: activeUserId, ...prefs }, { onConflict: 'user_id' });
    },
    [activeUserId]
  );

  return (
    <ThemeContext.Provider
      value={{
        theme,
        dashboardWidgets,
        navPrefs,
        setThemeLocal,
        saveTheme,
        resetTheme,
        saveDashboardWidgets,
        saveNavPrefs,
        loadUserTheme,
      }}
    >
      {children}
    </ThemeContext.Provider>
  );
};

export function useTheme() {
  return useContext(ThemeContext);
}

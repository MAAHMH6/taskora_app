import React, { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import { playUiSound } from '../lib/sound';
import { supabase } from '../lib/supabase';
import { useAuth } from './AuthContext';
import { useToast } from './ToastContext';
import type {
  ActivityLog,
  AIActionRequest,
  AIConversation,
  AIInboxCapture,
  AIModel,
  AIPermissions,
  AIPlan,
  AIPreferences,
  AIProvider,
  AppNotification,
  Attachment,
  CalendarEvent,
  FocusSession,
  Folder,
  Integration,
  Note,
  Project,
  RecurringTask,
  Subtask,
  Task,
  TaskReminder,
  TaskTemplate,
  UserAIConnection,
  UserPreferences,
  Workspace,
  WorkspaceInvitation,
  WorkspaceMember,
} from '../types/taskora';

interface WorkspaceContextValue {
  loading: boolean;
  workspaces: Workspace[];
  activeWorkspace: Workspace | null;
  members: WorkspaceMember[];
  invitations: WorkspaceInvitation[];
  projects: Project[];
  tasks: Task[];
  recurringTasks: RecurringTask[];
  taskTemplates: TaskTemplate[];
  folders: Folder[];
  notes: Note[];
  events: CalendarEvent[];
  attachments: Attachment[];
  focusSessions: FocusSession[];
  activityLogs: ActivityLog[];
  notifications: AppNotification[];
  reminders: TaskReminder[];
  browserNotifyPermission: NotificationPermission | 'unsupported';
  integrations: Integration[];
  aiProviders: AIProvider[];
  aiModels: AIModel[];
  aiConnections: UserAIConnection[];
  aiPreferences: AIPreferences | null;
  aiPermissions: AIPermissions | null;
  aiCaptures: AIInboxCapture[];
  aiConversations: AIConversation[];
  aiActionRequests: AIActionRequest[];
  aiPlans: AIPlan[];
  userPreferences: UserPreferences | null;
  refreshAll: () => Promise<void>;
  switchWorkspace: (workspaceId: string) => Promise<void>;
  createWorkspace: (name: string) => Promise<Workspace | null>;
  logActivity: (entry: { actorType?: 'user' | 'ai'; actorName?: string; action: string; entityType: string; entityId?: string | null; entityTitle: string; summary: string }) => Promise<void>;
  // Tasks
  createTask: (input: Omit<Partial<Task>, 'subtasks'> & { subtasks?: string[] }) => Promise<Task | null>;
  updateTask: (id: string, patch: Partial<Task>) => Promise<void>;
  deleteTask: (id: string) => Promise<void>;
  toggleTaskComplete: (task: Task) => Promise<void>;
  addSubtask: (taskId: string, title: string) => Promise<void>;
  toggleSubtask: (subtask: Subtask) => Promise<void>;
  saveTaskTags: (taskId: string, tagNames: string[]) => Promise<void>;
  createReminder: (input: { taskId?: string | null; eventId?: string | null; remindAt: string; label: string }) => Promise<void>;
  // Recurring & Templates
  createRecurringTask: (input: Partial<RecurringTask>) => Promise<void>;
  toggleRecurringTask: (item: RecurringTask) => Promise<void>;
  deleteRecurringTask: (id: string) => Promise<void>;
  createTaskTemplate: (input: Partial<TaskTemplate>) => Promise<void>;
  applyTaskTemplate: (tpl: TaskTemplate) => Promise<number>;
  deleteTaskTemplate: (id: string) => Promise<void>;
  // Projects
  createProject: (input: Partial<Project>) => Promise<Project | null>;
  updateProject: (id: string, patch: Partial<Project>) => Promise<void>;
  deleteProject: (id: string) => Promise<void>;
  // Notes & Folders
  createFolder: (name: string, color?: string) => Promise<Folder | null>;
  saveNote: (note: Partial<Note> & { id?: string }) => Promise<Note | null>;
  deleteNote: (id: string) => Promise<void>;
  // Calendar
  createEvent: (input: Partial<CalendarEvent>) => Promise<CalendarEvent | null>;
  deleteEvent: (id: string) => Promise<void>;
  // Files
  uploadFile: (file: File, opts?: { projectId?: string | null; taskId?: string | null; noteId?: string | null }) => Promise<Attachment | null>;
  deleteAttachment: (att: Attachment) => Promise<void>;
  getSignedFileUrl: (storagePath: string) => Promise<string | null>;
  // Focus
  saveFocusSession: (input: Partial<FocusSession>) => Promise<void>;
  // Notifications & Preferences
  markNotificationRead: (id: string) => Promise<void>;
  markAllNotificationsRead: () => Promise<void>;
  requestBrowserNotifications: () => Promise<NotificationPermission | 'unsupported'>;
  sendTestNotification: () => Promise<void>;
  updateUserPreferences: (patch: Partial<UserPreferences>) => Promise<void>;
  // Collaboration & Integrations
  inviteMember: (email: string, role: 'editor' | 'viewer' | 'guest') => Promise<{ error: string | null }>;
  revokeInvitation: (id: string) => Promise<void>;
  toggleShareLink: (enabled: boolean) => Promise<void>;
  toggleIntegration: (providerKey: string, displayName: string, category: string, config?: Record<string, unknown>) => Promise<void>;
  // AI
  updateAIPreferences: (patch: Partial<AIPreferences>) => Promise<void>;
  updateAIPermissions: (patch: Partial<AIPermissions>) => Promise<void>;
  invokeEdgeFunction: <T = Record<string, unknown>>(fnName: string, body: Record<string, unknown>) => Promise<{ data: T | null; error: string | null }>;
  createAICapture: (input: Partial<AIInboxCapture>) => Promise<AIInboxCapture | null>;
  updateAICapture: (id: string, patch: Partial<AIInboxCapture>) => Promise<void>;
}

const WorkspaceContext = createContext<WorkspaceContextValue>({} as WorkspaceContextValue);

export const WorkspaceProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { user, profile } = useAuth();
  const { showToast } = useToast();
  const [loading, setLoading] = useState(false);
  const [workspaces, setWorkspaces] = useState<Workspace[]>([]);
  const [activeWorkspaceId, setActiveWorkspaceId] = useState<string | null>(null);
  const [members, setMembers] = useState<WorkspaceMember[]>([]);
  const [invitations, setInvitations] = useState<WorkspaceInvitation[]>([]);
  const [projects, setProjects] = useState<Project[]>([]);
  const [tasks, setTasks] = useState<Task[]>([]);
  const [recurringTasks, setRecurringTasks] = useState<RecurringTask[]>([]);
  const [taskTemplates, setTaskTemplates] = useState<TaskTemplate[]>([]);
  const [folders, setFolders] = useState<Folder[]>([]);
  const [notes, setNotes] = useState<Note[]>([]);
  const [events, setEvents] = useState<CalendarEvent[]>([]);
  const [attachments, setAttachments] = useState<Attachment[]>([]);
  const [focusSessions, setFocusSessions] = useState<FocusSession[]>([]);
  const [activityLogs, setActivityLogs] = useState<ActivityLog[]>([]);
  const [notifications, setNotifications] = useState<AppNotification[]>([]);
  const [reminders, setReminders] = useState<TaskReminder[]>([]);
  const [browserNotifyPermission, setBrowserNotifyPermission] = useState<NotificationPermission | 'unsupported'>(() =>
    typeof window !== 'undefined' && 'Notification' in window ? window.Notification.permission : 'unsupported'
  );
  const [integrations, setIntegrations] = useState<Integration[]>([]);
  const [aiProviders, setAiProviders] = useState<AIProvider[]>([]);
  const [aiModels, setAiModels] = useState<AIModel[]>([]);
  const [aiConnections, setAiConnections] = useState<UserAIConnection[]>([]);
  const [aiPreferences, setAiPreferences] = useState<AIPreferences | null>(null);
  const [aiPermissions, setAiPermissions] = useState<AIPermissions | null>(null);
  const [aiCaptures, setAiCaptures] = useState<AIInboxCapture[]>([]);
  const [aiConversations, setAiConversations] = useState<AIConversation[]>([]);
  const [aiActionRequests, setAiActionRequests] = useState<AIActionRequest[]>([]);
  const [aiPlans, setAiPlans] = useState<AIPlan[]>([]);
  const [userPreferences, setUserPreferences] = useState<UserPreferences | null>(null);

  const activeWorkspace = workspaces.find((w) => w.id === activeWorkspaceId) ?? workspaces[0] ?? null;

  const refreshWorkspaceScoped = useCallback(async (wsId: string, uid: string) => {
    if (!supabase) return;
    const [
      memRes,
      invRes,
      projRes,
      taskRes,
      subRes,
      recRes,
      tplRes,
      foldRes,
      noteRes,
      evRes,
      attRes,
      focRes,
      actRes,
      notRes,
      remRes,
      intRes,
      capRes,
      convRes,
      reqRes,
      planRes,
    ] = await Promise.all([
      supabase.from('workspace_members').select('*, profile:profiles(*)').eq('workspace_id', wsId),
      supabase.from('workspace_invitations').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }),
      supabase.from('projects').select('*').eq('workspace_id', wsId).order('created_at', { ascending: true }),
      supabase.from('tasks').select('*').eq('workspace_id', wsId).order('position', { ascending: true }).order('created_at', { ascending: false }),
      supabase.from('subtasks').select('*').order('position', { ascending: true }),
      supabase.from('recurring_tasks').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }),
      supabase.from('task_templates').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }),
      supabase.from('folders').select('*').eq('workspace_id', wsId).order('created_at', { ascending: true }),
      supabase.from('notes').select('*').eq('workspace_id', wsId).order('is_pinned', { ascending: false }).order('updated_at', { ascending: false }),
      supabase.from('calendar_events').select('*').eq('workspace_id', wsId).order('start_at', { ascending: true }),
      supabase.from('attachments').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }),
      supabase.from('focus_sessions').select('*').eq('owner_id', uid).order('started_at', { ascending: false }).limit(60),
      supabase.from('activity_logs').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }).limit(60),
      supabase.from('notifications').select('*').eq('user_id', uid).order('created_at', { ascending: false }).limit(40),
      supabase.from('reminders').select('*').eq('workspace_id', wsId).order('remind_at', { ascending: true }),
      supabase.from('integrations').select('*').eq('workspace_id', wsId),
      supabase.from('ai_inbox_captures').select('*').eq('workspace_id', wsId).order('created_at', { ascending: false }),
      supabase.from('ai_conversations').select('*').eq('user_id', uid).order('updated_at', { ascending: false }),
      supabase.from('ai_action_requests').select('*').eq('user_id', uid).order('created_at', { ascending: false }),
      supabase.from('ai_plans').select('*').eq('user_id', uid).order('created_at', { ascending: false }).limit(20),
    ]);

    const subMap = new Map<string, Subtask[]>();
    for (const s of (subRes.data ?? []) as Subtask[]) {
      const arr = subMap.get(s.task_id) ?? [];
      arr.push(s);
      subMap.set(s.task_id, arr);
    }

    const hydratedTasks = ((taskRes.data ?? []) as Task[]).map((t) => ({
      ...t,
      subtasks: subMap.get(t.id) ?? [],
    }));

    setMembers((memRes.data ?? []) as WorkspaceMember[]);
    setInvitations((invRes.data ?? []) as WorkspaceInvitation[]);
    setProjects((projRes.data ?? []) as Project[]);
    setTasks(hydratedTasks);
    setRecurringTasks((recRes.data ?? []) as RecurringTask[]);
    setTaskTemplates((tplRes.data ?? []) as TaskTemplate[]);
    setFolders((foldRes.data ?? []) as Folder[]);
    setNotes((noteRes.data ?? []) as Note[]);
    setEvents((evRes.data ?? []) as CalendarEvent[]);
    setAttachments((attRes.data ?? []) as Attachment[]);
    setFocusSessions((focRes.data ?? []) as FocusSession[]);
    setActivityLogs((actRes.data ?? []) as ActivityLog[]);
    setNotifications((notRes.data ?? []) as AppNotification[]);
    setReminders((remRes.data ?? []) as TaskReminder[]);
    setIntegrations((intRes.data ?? []) as Integration[]);
    setAiCaptures((capRes.data ?? []) as AIInboxCapture[]);
    setAiConversations((convRes.data ?? []) as AIConversation[]);
    setAiActionRequests((reqRes.data ?? []) as AIActionRequest[]);
    setAiPlans((planRes.data ?? []) as AIPlan[]);
  }, []);

  const refreshAll = useCallback(async () => {
    if (!supabase || !user) return;
    setLoading(true);
    try {
      const [wsRes, prefRes, provRes, modRes, connRes, aiPrefRes, aiPermRes] = await Promise.all([
        supabase.from('workspaces').select('*').order('created_at', { ascending: true }),
        supabase.from('user_preferences').select('*').eq('user_id', user.id).maybeSingle(),
        supabase.from('ai_providers').select('*').order('sort_order', { ascending: true }),
        supabase.from('ai_models').select('*'),
        supabase.from('user_ai_connections_safe').select('*').eq('user_id', user.id),
        supabase.from('ai_preferences').select('*').eq('user_id', user.id).maybeSingle(),
        supabase.from('ai_permissions').select('*').eq('user_id', user.id).maybeSingle(),
      ]);

      let wsList = (wsRes.data ?? []) as Workspace[];
      if (wsList.length === 0) {
        const { data: createdWs } = await supabase
          .from('workspaces')
          .insert({ name: `${profile?.full_name || 'My'} Workspace`, owner_id: user.id })
          .select('*')
          .single();
        if (createdWs) {
          await supabase.from('workspace_members').upsert({ workspace_id: createdWs.id, user_id: user.id, role: 'owner' });
          wsList = [createdWs as Workspace];
        }
      }
      setWorkspaces(wsList);

      const prefs = prefRes.data as UserPreferences | null;
      setUserPreferences(prefs);
      setAiProviders((provRes.data ?? []) as AIProvider[]);
      setAiModels((modRes.data ?? []) as AIModel[]);
      setAiConnections((connRes.data ?? []) as UserAIConnection[]);
      setAiPreferences(aiPrefRes.data as AIPreferences | null);
      setAiPermissions(aiPermRes.data as AIPermissions | null);

      const chosenWsId = prefs?.active_workspace_id && wsList.some((w) => w.id === prefs.active_workspace_id)
        ? prefs.active_workspace_id
        : wsList[0]?.id ?? null;

      setActiveWorkspaceId(chosenWsId);
      if (chosenWsId) {
        await refreshWorkspaceScoped(chosenWsId, user.id);
      }
    } finally {
      setLoading(false);
    }
  }, [user, profile?.full_name, refreshWorkspaceScoped]);

  useEffect(() => {
    if (user) {
      refreshAll();
    } else {
      setWorkspaces([]);
      setTasks([]);
      setProjects([]);
      setNotes([]);
      setEvents([]);
    }
  }, [user, refreshAll]);

  const logActivity = useCallback(
    async (entry: { actorType?: 'user' | 'ai'; actorName?: string; action: string; entityType: string; entityId?: string | null; entityTitle: string; summary: string }) => {
      if (!supabase || !user || !activeWorkspace) return;
      const { data } = await supabase
        .from('activity_logs')
        .insert({
          workspace_id: activeWorkspace.id,
          actor_id: user.id,
          actor_type: entry.actorType ?? 'user',
          actor_name: entry.actorName ?? profile?.full_name ?? 'You',
          action: entry.action,
          entity_type: entry.entityType,
          entity_id: entry.entityId ?? null,
          entity_title: entry.entityTitle,
          summary: entry.summary,
        })
        .select('*')
        .single();
      if (data) setActivityLogs((prev) => [data as ActivityLog, ...prev]);
    },
    [user, activeWorkspace, profile?.full_name]
  );

  const switchWorkspace = async (workspaceId: string) => {
    if (!supabase || !user) return;
    setActiveWorkspaceId(workspaceId);
    await supabase.from('user_preferences').upsert({ user_id: user.id, active_workspace_id: workspaceId }, { onConflict: 'user_id' });
    await refreshWorkspaceScoped(workspaceId, user.id);
  };

  const createWorkspace = async (name: string) => {
    if (!supabase || !user) return null;
    const { data, error } = await supabase.from('workspaces').insert({ name, owner_id: user.id }).select('*').single();
    if (error || !data) return null;
    await supabase.from('workspace_members').insert({ workspace_id: data.id, user_id: user.id, role: 'owner' });
    setWorkspaces((prev) => [...prev, data as Workspace]);
    await switchWorkspace(data.id);
    return data as Workspace;
  };

  const createTask = async (input: Omit<Partial<Task>, 'subtasks'> & { subtasks?: string[] }) => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { subtasks: subTitles, ...taskFields } = input;
    const { data, error } = await supabase
      .from('tasks')
      .insert({
        workspace_id: activeWorkspace.id,
        owner_id: user.id,
        title: taskFields.title || 'Untitled task',
        description: taskFields.description || '',
        priority: taskFields.priority || 'medium',
        status: taskFields.status || 'todo',
        project_id: taskFields.project_id ?? null,
        due_date: taskFields.due_date ?? null,
        start_date: taskFields.start_date ?? null,
        estimated_minutes: taskFields.estimated_minutes ?? 30,
        repeat_rule: taskFields.repeat_rule ?? 'never',
      })
      .select('*')
      .single();
    if (error || !data) throw new Error(error?.message || 'Could not create task');

    const createdSubs: Subtask[] = [];
    if (subTitles && subTitles.length > 0) {
      const rows = subTitles.map((title, idx) => ({ task_id: data.id, owner_id: user.id, title, position: idx }));
      const { data: sData } = await supabase.from('subtasks').insert(rows).select('*');
      if (sData) createdSubs.push(...(sData as Subtask[]));
    }

    const fullTask: Task = { ...(data as Task), subtasks: createdSubs };
    setTasks((prev) => [fullTask, ...prev]);
    playUiSound('task_add');
    await logActivity({ action: 'created', entityType: 'task', entityId: fullTask.id, entityTitle: fullTask.title, summary: `Created task "${fullTask.title}"` });
    return fullTask;
  };

  const updateTask = async (id: string, patch: Partial<Task>) => {
    if (!supabase) return;
    const { subtasks: _ignore, ...cleanPatch } = patch;
    const { data, error } = await supabase.from('tasks').update(cleanPatch).eq('id', id).select('*').single();
    if (error) throw new Error(error.message);
    setTasks((prev) => prev.map((t) => (t.id === id ? { ...t, ...(data as Task) } : t)));
  };

  const deleteTask = async (id: string) => {
    if (!supabase) return;
    const target = tasks.find((t) => t.id === id);
    const { error } = await supabase.from('tasks').delete().eq('id', id);
    if (error) throw new Error(error.message);
    setTasks((prev) => prev.filter((t) => t.id !== id));
    if (target) await logActivity({ action: 'deleted', entityType: 'task', entityId: id, entityTitle: target.title, summary: `Deleted task "${target.title}"` });
  };

  const toggleTaskComplete = async (task: Task) => {
    const nextDone = !task.is_completed;
    await updateTask(task.id, {
      is_completed: nextDone,
      status: nextDone ? 'done' : 'todo',
      completed_at: nextDone ? new Date().toISOString() : null,
    });
    if (nextDone) {
      playUiSound('task_complete');
      await logActivity({ action: 'completed', entityType: 'task', entityId: task.id, entityTitle: task.title, summary: `Completed "${task.title}"` });
    }
  };

  const addSubtask = async (taskId: string, title: string) => {
    if (!supabase || !user) return;
    const current = tasks.find((t) => t.id === taskId)?.subtasks ?? [];
    const { data, error } = await supabase
      .from('subtasks')
      .insert({ task_id: taskId, owner_id: user.id, title, position: current.length })
      .select('*')
      .single();
    if (error || !data) throw new Error(error?.message || 'Failed to add subtask');
    setTasks((prev) => prev.map((t) => (t.id === taskId ? { ...t, subtasks: [...(t.subtasks ?? []), data as Subtask] } : t)));
  };

  const toggleSubtask = async (subtask: Subtask) => {
    if (!supabase) return;
    const nextVal = !subtask.is_completed;
    await supabase.from('subtasks').update({ is_completed: nextVal }).eq('id', subtask.id);
    setTasks((prev) =>
      prev.map((t) =>
        t.id === subtask.task_id
          ? { ...t, subtasks: (t.subtasks ?? []).map((s) => (s.id === subtask.id ? { ...s, is_completed: nextVal } : s)) }
          : t
      )
    );
  };

  const saveTaskTags = async (taskId: string, tagNames: string[]) => {
    if (!supabase || !user || !activeWorkspace || tagNames.length === 0) return;
    const uniqueNames = Array.from(new Set(tagNames.map((n) => n.trim().replace(/^#/, '')).filter(Boolean)));
    for (const name of uniqueNames) {
      const { data: tagRow } = await supabase
        .from('tags')
        .upsert({ workspace_id: activeWorkspace.id, owner_id: user.id, name }, { onConflict: 'workspace_id,name' })
        .select('id')
        .single();
      if (tagRow?.id) {
        await supabase.from('task_tags').upsert({ task_id: taskId, tag_id: tagRow.id }, { onConflict: 'task_id,tag_id' });
      }
    }
  };

  const createReminder = async (input: { taskId?: string | null; eventId?: string | null; remindAt: string; label: string }) => {
    if (!supabase || !user || !activeWorkspace) return;
    const { data } = await supabase
      .from('reminders')
      .insert({
        workspace_id: activeWorkspace.id,
        owner_id: user.id,
        task_id: input.taskId ?? null,
        event_id: input.eventId ?? null,
        remind_at: input.remindAt,
        label: input.label,
      })
      .select('*')
      .single();
    if (data) setReminders((prev) => [...prev, data as TaskReminder]);
  };

  const createRecurringTask = async (input: Partial<RecurringTask>) => {
    if (!supabase || !user || !activeWorkspace) return;
    const { data, error } = await supabase
      .from('recurring_tasks')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, ...input })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    if (data) setRecurringTasks((prev) => [data as RecurringTask, ...prev]);
  };

  const toggleRecurringTask = async (item: RecurringTask) => {
    if (!supabase) return;
    const { data } = await supabase.from('recurring_tasks').update({ is_active: !item.is_active }).eq('id', item.id).select('*').single();
    if (data) setRecurringTasks((prev) => prev.map((r) => (r.id === item.id ? (data as RecurringTask) : r)));
  };

  const deleteRecurringTask = async (id: string) => {
    if (!supabase) return;
    await supabase.from('recurring_tasks').delete().eq('id', id);
    setRecurringTasks((prev) => prev.filter((r) => r.id !== id));
  };

  const createTaskTemplate = async (input: Partial<TaskTemplate>) => {
    if (!supabase || !user || !activeWorkspace) return;
    const { data, error } = await supabase
      .from('task_templates')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, ...input })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    if (data) setTaskTemplates((prev) => [data as TaskTemplate, ...prev]);
  };

  const applyTaskTemplate = async (tpl: TaskTemplate) => {
    let count = 0;
    for (const item of tpl.tasks_json) {
      await createTask({ title: item.title, priority: item.priority || 'medium', estimated_minutes: item.estimated_minutes || 30 });
      count++;
    }
    return count;
  };

  const deleteTaskTemplate = async (id: string) => {
    if (!supabase) return;
    await supabase.from('task_templates').delete().eq('id', id);
    setTaskTemplates((prev) => prev.filter((t) => t.id !== id));
  };

  const createProject = async (input: Partial<Project>) => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { data, error } = await supabase
      .from('projects')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, name: input.name || 'New Project', color: input.color || '#C5F45B', description: input.description || '', target_date: input.target_date ?? null })
      .select('*')
      .single();
    if (error || !data) throw new Error(error?.message || 'Failed to create project');
    setProjects((prev) => [...prev, data as Project]);
    await logActivity({ action: 'created', entityType: 'project', entityId: data.id, entityTitle: data.name, summary: `Created project "${data.name}"` });
    return data as Project;
  };

  const updateProject = async (id: string, patch: Partial<Project>) => {
    if (!supabase) return;
    const { data, error } = await supabase.from('projects').update(patch).eq('id', id).select('*').single();
    if (error) throw new Error(error.message);
    if (data) setProjects((prev) => prev.map((p) => (p.id === id ? (data as Project) : p)));
  };

  const deleteProject = async (id: string) => {
    if (!supabase) return;
    await supabase.from('projects').delete().eq('id', id);
    setProjects((prev) => prev.filter((p) => p.id !== id));
  };

  const createFolder = async (name: string, color = '#C5F45B') => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { data, error } = await supabase.from('folders').insert({ workspace_id: activeWorkspace.id, owner_id: user.id, name, color }).select('*').single();
    if (error || !data) throw new Error(error?.message || 'Failed to create folder');
    setFolders((prev) => [...prev, data as Folder]);
    return data as Folder;
  };

  const saveNote = async (note: Partial<Note> & { id?: string }) => {
    if (!supabase || !user || !activeWorkspace) return null;
    if (note.id) {
      const existing = notes.find((n) => n.id === note.id);
      const history = existing
        ? [{ saved_at: new Date().toISOString(), title: existing.title, content: existing.content }, ...(existing.version_history ?? [])].slice(0, 10)
        : [];
      const { data, error } = await supabase
        .from('notes')
        .update({ ...note, version_history: note.version_history ?? history })
        .eq('id', note.id)
        .select('*')
        .single();
      if (error) throw new Error(error.message);
      setNotes((prev) => prev.map((n) => (n.id === note.id ? (data as Note) : n)));
      return data as Note;
    }
    const { data, error } = await supabase
      .from('notes')
      .insert({
        workspace_id: activeWorkspace.id,
        owner_id: user.id,
        title: note.title || 'Untitled note',
        content: note.content || '',
        checklist_items: note.checklist_items ?? [],
        tags: note.tags ?? [],
        project_id: note.project_id ?? null,
        folder_id: note.folder_id ?? null,
        is_pinned: note.is_pinned ?? false,
      })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    setNotes((prev) => [data as Note, ...prev]);
    await logActivity({ action: 'created', entityType: 'note', entityId: data.id, entityTitle: data.title, summary: `Created note "${data.title}"` });
    return data as Note;
  };

  const deleteNote = async (id: string) => {
    if (!supabase) return;
    await supabase.from('notes').delete().eq('id', id);
    setNotes((prev) => prev.filter((n) => n.id !== id));
  };

  const createEvent = async (input: Partial<CalendarEvent>) => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { data, error } = await supabase
      .from('calendar_events')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, ...input })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    setEvents((prev) => [...prev, data as CalendarEvent].sort((a, b) => a.start_at.localeCompare(b.start_at)));
    return data as CalendarEvent;
  };

  const deleteEvent = async (id: string) => {
    if (!supabase) return;
    await supabase.from('calendar_events').delete().eq('id', id);
    setEvents((prev) => prev.filter((e) => e.id !== id));
  };

  const uploadFile = async (file: File, opts?: { projectId?: string | null; taskId?: string | null; noteId?: string | null }) => {
    if (!supabase || !user || !activeWorkspace) return null;
    if (file.size > 25 * 1024 * 1024) throw new Error('File exceeds 25 MB limit');
    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, '_');
    const storagePath = `${user.id}/${Date.now()}_${safeName}`;
    const { error: upErr } = await supabase.storage.from('taskora-files').upload(storagePath, file);
    if (upErr) throw new Error(upErr.message);

    const { data, error } = await supabase
      .from('attachments')
      .insert({
        workspace_id: activeWorkspace.id,
        owner_id: user.id,
        project_id: opts?.projectId ?? null,
        task_id: opts?.taskId ?? null,
        note_id: opts?.noteId ?? null,
        file_name: file.name,
        storage_path: storagePath,
        mime_type: file.type || 'application/octet-stream',
        size_bytes: file.size,
      })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    setAttachments((prev) => [data as Attachment, ...prev]);
    return data as Attachment;
  };

  const deleteAttachment = async (att: Attachment) => {
    if (!supabase) return;
    await supabase.storage.from('taskora-files').remove([att.storage_path]);
    await supabase.from('attachments').delete().eq('id', att.id);
    setAttachments((prev) => prev.filter((a) => a.id !== att.id));
  };

  const getSignedFileUrl = async (storagePath: string) => {
    if (!supabase) return null;
    const { data } = await supabase.storage.from('taskora-files').createSignedUrl(storagePath, 300);
    return data?.signedUrl ?? null;
  };

  const saveFocusSession = async (input: Partial<FocusSession>) => {
    if (!supabase || !user || !activeWorkspace) return;
    const { data, error } = await supabase
      .from('focus_sessions')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, ...input })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    if (data) setFocusSessions((prev) => [data as FocusSession, ...prev]);

    if (input.task_id && input.actual_minutes) {
      const target = tasks.find((t) => t.id === input.task_id);
      if (target) {
        await updateTask(target.id, { time_spent_minutes: (target.time_spent_minutes || 0) + input.actual_minutes });
      }
    }
  };

  const dispatchNotification = useCallback(
    async (entry: { type: string; title: string; body: string; actionUrl: string }) => {
      if (!supabase || !user) return;
      const { data } = await supabase
        .from('notifications')
        .insert({
          user_id: user.id,
          workspace_id: activeWorkspace?.id ?? null,
          type: entry.type,
          title: entry.title,
          body: entry.body,
          action_url: entry.actionUrl,
        })
        .select('*')
        .single();
      if (data) setNotifications((prev) => [data as AppNotification, ...prev]);
      playUiSound('notify');
      showToast(`${entry.title}${entry.body ? ` — ${entry.body}` : ''}`, 'info');

      if (
        typeof window !== 'undefined' &&
        'Notification' in window &&
        window.Notification.permission === 'granted' &&
        userPreferences?.notify_push !== false
      ) {
        try {
          new window.Notification(entry.title, { body: entry.body, icon: '/icons/icon-192.png' });
        } catch {
          // ignore notification constructor blocks in restricted contexts
        }
      }
    },
    [user, activeWorkspace?.id, showToast, userPreferences?.notify_push]
  );

  const checkingRemindersRef = useRef(false);
  useEffect(() => {
    const sb = supabase;
    if (!sb || !user || !activeWorkspace) return;

    const checkDueReminders = async () => {
      if (checkingRemindersRef.current) return;
      checkingRemindersRef.current = true;
      try {
        const nowMs = Date.now();
        // 1. Trigger unsent scheduled reminders whose remind_at has arrived
        const dueReminders = reminders.filter((r) => !r.is_sent && new Date(r.remind_at).getTime() <= nowMs);
        for (const rem of dueReminders) {
          const linkedTask = rem.task_id ? tasks.find((t) => t.id === rem.task_id) : null;
          await sb.from('reminders').update({ is_sent: true }).eq('id', rem.id);
          setReminders((prev) => prev.map((x) => (x.id === rem.id ? { ...x, is_sent: true } : x)));
          await dispatchNotification({
            type: 'reminder',
            title: linkedTask ? `Reminder: ${linkedTask.title}` : rem.label || 'Task reminder',
            body: rem.label || 'Scheduled task reminder',
            actionUrl: linkedTask ? `/tasks/${linkedTask.id}` : '/tasks',
          });
        }

        // 2. Notify once per day for open tasks due within 60 minutes (or newly overdue today)
        let seenMap: Record<string, string> = {};
        try {
          seenMap = JSON.parse(window.localStorage.getItem('taskora_due_notified') || '{}');
        } catch {
          seenMap = {};
        }
        const todayTag = new Date().toDateString();
        let dirty = false;
        for (const t of tasks) {
          if (t.is_completed || !t.due_date) continue;
          const dueMs = new Date(t.due_date).getTime();
          if (Number.isNaN(dueMs)) continue;
          const diffMs = dueMs - nowMs;
          const isSoon = diffMs <= 60 * 60 * 1000 && diffMs >= -24 * 60 * 60 * 1000;
          if (isSoon && seenMap[t.id] !== todayTag) {
            seenMap[t.id] = todayTag;
            dirty = true;
            await dispatchNotification({
              type: diffMs < 0 ? 'warning' : 'reminder',
              title: diffMs < 0 ? `Overdue: ${t.title}` : `Due soon: ${t.title}`,
              body: diffMs < 0 ? 'Tap to reschedule or complete' : 'Due within the hour',
              actionUrl: `/tasks/${t.id}`,
            });
          }
        }
        if (dirty) {
          try {
            window.localStorage.setItem('taskora_due_notified', JSON.stringify(seenMap));
          } catch {
            // ignore
          }
        }
      } finally {
        checkingRemindersRef.current = false;
      }
    };

    checkDueReminders();
    const timer = window.setInterval(checkDueReminders, 20000);
    return () => window.clearInterval(timer);
  }, [user, activeWorkspace, reminders, tasks, dispatchNotification]);

  const markNotificationRead = async (id: string) => {
    if (!supabase) return;
    await supabase.from('notifications').update({ is_read: true }).eq('id', id);
    setNotifications((prev) => prev.map((n) => (n.id === id ? { ...n, is_read: true } : n)));
  };

  const markAllNotificationsRead = async () => {
    if (!supabase || !user) return;
    await supabase.from('notifications').update({ is_read: true }).eq('user_id', user.id).eq('is_read', false);
    setNotifications((prev) => prev.map((n) => ({ ...n, is_read: true })));
  };

  const requestBrowserNotifications = async (): Promise<NotificationPermission | 'unsupported'> => {
    if (typeof window === 'undefined' || !('Notification' in window)) {
      setBrowserNotifyPermission('unsupported');
      return 'unsupported';
    }
    const perm = await window.Notification.requestPermission();
    setBrowserNotifyPermission(perm);
    if (perm === 'granted') {
      await updateUserPreferences({ notify_push: true });
      playUiSound('notify');
    }
    return perm;
  };

  const sendTestNotification = async () => {
    await dispatchNotification({
      type: 'reminder',
      title: 'Taskora reminder test',
      body: 'Task & reminder notifications are active!',
      actionUrl: '/notifications',
    });
  };

  const updateUserPreferences = async (patch: Partial<UserPreferences>) => {
    if (!supabase || !user) return;
    const { data, error } = await supabase
      .from('user_preferences')
      .upsert({ user_id: user.id, ...patch }, { onConflict: 'user_id' })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    if (data) setUserPreferences(data as UserPreferences);
  };

  const inviteMember = async (email: string, role: 'editor' | 'viewer' | 'guest') => {
    if (!supabase || !user || !activeWorkspace) return { error: 'Not ready' };
    const { data, error } = await supabase
      .from('workspace_invitations')
      .insert({ workspace_id: activeWorkspace.id, email: email.trim().toLowerCase(), role, invited_by: user.id })
      .select('*')
      .single();
    if (error) return { error: error.message };
    if (data) setInvitations((prev) => [data as WorkspaceInvitation, ...prev]);
    return { error: null };
  };

  const revokeInvitation = async (id: string) => {
    if (!supabase) return;
    const { data } = await supabase
      .from('workspace_invitations')
      .update({ status: 'revoked' })
      .eq('id', id)
      .select('*')
      .single();
    if (data) setInvitations((prev) => prev.map((inv) => (inv.id === id ? (data as WorkspaceInvitation) : inv)));
  };

  const toggleShareLink = async (enabled: boolean) => {
    if (!supabase || !activeWorkspace) return;
    const { data } = await supabase.from('workspaces').update({ shareable_link_enabled: enabled }).eq('id', activeWorkspace.id).select('*').single();
    if (data) setWorkspaces((prev) => prev.map((w) => (w.id === activeWorkspace.id ? (data as Workspace) : w)));
  };

  const toggleIntegration = async (providerKey: string, displayName: string, category: string, config?: Record<string, unknown>) => {
    if (!supabase || !user || !activeWorkspace) return;
    const existing = integrations.find((i) => i.provider_key === providerKey);
    const nextStatus = existing?.status === 'connected' ? 'disconnected' : 'connected';
    const { data } = await supabase
      .from('integrations')
      .upsert(
        {
          workspace_id: activeWorkspace.id,
          owner_id: user.id,
          provider_key: providerKey,
          display_name: displayName,
          category,
          status: nextStatus,
          config: config ?? existing?.config ?? {},
          connected_at: nextStatus === 'connected' ? new Date().toISOString() : null,
        },
        { onConflict: 'workspace_id,provider_key' }
      )
      .select('*')
      .single();
    if (data) {
      setIntegrations((prev) => {
        const filtered = prev.filter((i) => i.provider_key !== providerKey);
        return [...filtered, data as Integration];
      });
    }
  };

  const updateAIPreferences = async (patch: Partial<AIPreferences>) => {
    if (!supabase || !user) return;
    const { data } = await supabase
      .from('ai_preferences')
      .upsert({ user_id: user.id, ...patch }, { onConflict: 'user_id' })
      .select('*')
      .single();
    if (data) setAiPreferences(data as AIPreferences);
  };

  const updateAIPermissions = async (patch: Partial<AIPermissions>) => {
    if (!supabase || !user) return;
    const { data } = await supabase
      .from('ai_permissions')
      .upsert({ user_id: user.id, ...patch }, { onConflict: 'user_id' })
      .select('*')
      .single();
    if (data) setAiPermissions(data as AIPermissions);
  };

  const invokeEdgeFunction = async <T = Record<string, unknown>>(fnName: string, body: Record<string, unknown>) => {
    if (!supabase) return { data: null, error: 'Supabase is not configured' };
    const { data, error } = await supabase.functions.invoke<T>(fnName, { body });
    if (error) {
      let detail = error.message;
      const ctx = (error as { context?: unknown }).context;
      if (ctx && typeof (ctx as Response).clone === 'function') {
        try {
          const parsed = (await (ctx as Response).clone().json()) as { error?: string; message?: string };
          if (parsed?.message || parsed?.error) {
            detail = parsed.message || parsed.error || detail;
          }
        } catch {
          // keep default message if response body is not JSON
        }
      }
      return { data: null, error: detail };
    }
    return { data: data ?? null, error: null };
  };

  const createAICapture = async (input: Partial<AIInboxCapture>) => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { data, error } = await supabase
      .from('ai_inbox_captures')
      .insert({ workspace_id: activeWorkspace.id, owner_id: user.id, ...input })
      .select('*')
      .single();
    if (error) throw new Error(error.message);
    setAiCaptures((prev) => [data as AIInboxCapture, ...prev]);
    return data as AIInboxCapture;
  };

  const updateAICapture = async (id: string, patch: Partial<AIInboxCapture>) => {
    if (!supabase) return;
    const { data } = await supabase.from('ai_inbox_captures').update(patch).eq('id', id).select('*').single();
    if (data) setAiCaptures((prev) => prev.map((c) => (c.id === id ? (data as AIInboxCapture) : c)));
  };

  return (
    <WorkspaceContext.Provider
      value={{
        loading,
        workspaces,
        activeWorkspace,
        members,
        invitations,
        projects,
        tasks,
        recurringTasks,
        taskTemplates,
        folders,
        notes,
        events,
        attachments,
        focusSessions,
        activityLogs,
        notifications,
        reminders,
        browserNotifyPermission,
        integrations,
        aiProviders,
        aiModels,
        aiConnections,
        aiPreferences,
        aiPermissions,
        aiCaptures,
        aiConversations,
        aiActionRequests,
        aiPlans,
        userPreferences,
        refreshAll,
        switchWorkspace,
        createWorkspace,
        logActivity,
        createTask,
        updateTask,
        deleteTask,
        toggleTaskComplete,
        addSubtask,
        toggleSubtask,
        saveTaskTags,
        createReminder,
        createRecurringTask,
        toggleRecurringTask,
        deleteRecurringTask,
        createTaskTemplate,
        applyTaskTemplate,
        deleteTaskTemplate,
        createProject,
        updateProject,
        deleteProject,
        createFolder,
        saveNote,
        deleteNote,
        createEvent,
        deleteEvent,
        uploadFile,
        deleteAttachment,
        getSignedFileUrl,
        saveFocusSession,
        markNotificationRead,
        markAllNotificationsRead,
        requestBrowserNotifications,
        sendTestNotification,
        updateUserPreferences,
        inviteMember,
        revokeInvitation,
        toggleShareLink,
        toggleIntegration,
        updateAIPreferences,
        updateAIPermissions,
        invokeEdgeFunction,
        createAICapture,
        updateAICapture,
      }}
    >
      {children}
    </WorkspaceContext.Provider>
  );
};

export function useWorkspace() {
  return useContext(WorkspaceContext);
}

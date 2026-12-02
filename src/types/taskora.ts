export type TaskStatus = 'todo' | 'in_progress' | 'done';
export type TaskPriority = 'low' | 'medium' | 'high' | 'urgent';
export type ActionMode = 'read_only' | 'approval' | 'trusted';
export type WorkspaceRole = 'owner' | 'editor' | 'viewer' | 'guest';

export interface Profile {
  id: string;
  email: string | null;
  full_name: string;
  bio: string;
  avatar_url: string | null;
  language: string;
  timezone: string;
  subscription_tier: 'free' | 'pro';
}

export interface Workspace {
  id: string;
  name: string;
  owner_id: string;
  shareable_link_enabled: boolean;
  shareable_token: string | null;
  created_at: string;
}

export interface WorkspaceMember {
  id: string;
  workspace_id: string;
  user_id: string;
  role: WorkspaceRole;
  expires_at: string | null;
  joined_at: string;
  profile?: Profile;
}

export interface WorkspaceInvitation {
  id: string;
  workspace_id: string;
  email: string;
  role: 'editor' | 'viewer' | 'guest';
  token: string;
  status: 'pending' | 'accepted' | 'revoked' | 'expired';
  expires_at: string;
  created_at: string;
}

export interface Project {
  id: string;
  workspace_id: string;
  owner_id: string;
  name: string;
  description: string;
  color: string;
  target_date: string | null;
  status: 'active' | 'archived';
  is_shared: boolean;
  created_at: string;
  updated_at: string;
}

export interface Subtask {
  id: string;
  task_id: string;
  owner_id: string;
  title: string;
  is_completed: boolean;
  position: number;
}

export interface Task {
  id: string;
  workspace_id: string;
  project_id: string | null;
  owner_id: string;
  assigned_to: string | null;
  title: string;
  description: string;
  status: TaskStatus;
  priority: TaskPriority;
  start_date: string | null;
  due_date: string | null;
  estimated_minutes: number;
  time_spent_minutes: number;
  position: number;
  is_completed: boolean;
  completed_at: string | null;
  is_focus_featured: boolean;
  repeat_rule: string;
  created_at: string;
  updated_at: string;
  subtasks?: Subtask[];
}

export interface RecurringTask {
  id: string;
  workspace_id: string;
  owner_id: string;
  project_id: string | null;
  title: string;
  description: string;
  priority: TaskPriority;
  schedule_rule: string;
  schedule_label: string;
  is_active: boolean;
  created_at: string;
}

export interface TaskTemplate {
  id: string;
  workspace_id: string;
  owner_id: string;
  name: string;
  category: string;
  tasks_json: Array<{ title: string; priority?: TaskPriority; estimated_minutes?: number }>;
  created_at: string;
}

export interface Folder {
  id: string;
  workspace_id: string;
  owner_id: string;
  name: string;
  color: string;
}

export interface ChecklistItem {
  id: string;
  text: string;
  checked: boolean;
}

export interface Note {
  id: string;
  workspace_id: string;
  project_id: string | null;
  folder_id: string | null;
  owner_id: string;
  title: string;
  content: string;
  checklist_items: ChecklistItem[];
  ai_summary: string | null;
  tags: string[];
  is_pinned: boolean;
  is_archived: boolean;
  version_history: Array<{ saved_at: string; title: string; content: string }>;
  created_at: string;
  updated_at: string;
}

export interface CalendarEvent {
  id: string;
  workspace_id: string;
  owner_id: string;
  project_id: string | null;
  task_id: string | null;
  title: string;
  event_type: 'event' | 'appointment' | 'task_block';
  start_at: string;
  end_at: string;
  repeat_rule: string;
  reminder_minutes: number | null;
  calendar_source: string;
  sync_targets: string[];
  color: string;
  created_at: string;
}

export interface Attachment {
  id: string;
  workspace_id: string;
  owner_id: string;
  project_id: string | null;
  task_id: string | null;
  note_id: string | null;
  file_name: string;
  storage_path: string;
  mime_type: string;
  size_bytes: number;
  created_at: string;
}

export interface FocusSession {
  id: string;
  workspace_id: string;
  owner_id: string;
  task_id: string | null;
  task_title: string;
  mode: 'pomodoro' | 'custom' | 'stopwatch';
  planned_minutes: number;
  actual_minutes: number;
  completed_sessions: number;
  target_sessions: number;
  started_at: string;
  ended_at: string | null;
  status: 'active' | 'completed' | 'cancelled';
}

export interface ActivityLog {
  id: string;
  workspace_id: string;
  actor_id: string | null;
  actor_type: 'user' | 'ai';
  actor_name: string;
  action: string;
  entity_type: string;
  entity_id: string | null;
  entity_title: string;
  summary: string;
  created_at: string;
}

export interface TaskReminder {
  id: string;
  workspace_id: string;
  owner_id: string;
  task_id: string | null;
  event_id: string | null;
  remind_at: string;
  label: string;
  channel: 'in_app' | 'push' | 'email';
  is_sent: boolean;
  created_at: string;
}

export interface AppNotification {
  id: string;
  user_id: string;
  workspace_id: string | null;
  type: string;
  title: string;
  body: string;
  action_url: string;
  is_read: boolean;
  created_at: string;
}

export interface Integration {
  id: string;
  workspace_id: string;
  owner_id: string;
  provider_key: string;
  display_name: string;
  category: string;
  status: 'connected' | 'disconnected';
  config: Record<string, unknown>;
  connected_at: string | null;
}

export interface AIProvider {
  id: string;
  name: string;
  vendor: string;
  description: string;
  base_url: string | null;
  is_free_tier: boolean;
  supports_byok: boolean;
  is_built_in: boolean;
  default_model_slug: string;
  sort_order: number;
}

export interface AIModel {
  id: string;
  provider_id: string;
  name: string;
  context_window: number;
  is_free_tier: boolean;
  supports_tools: boolean;
  supports_audio: boolean;
  rpm_limit: number | null;
  rpd_limit: number | null;
}

export interface UserAIConnection {
  id: string;
  user_id: string;
  provider_id: string;
  selected_model_slug: string;
  key_last4: string | null;
  custom_base_url: string | null;
  action_mode: ActionMode;
  monthly_token_limit: number;
  status: 'connected' | 'expired' | 'error' | 'disconnected';
  last_tested_at: string | null;
  last_latency_ms: number | null;
  has_key: boolean;
}

export interface AIPermissions {
  user_id: string;
  action_mode: ActionMode;
  can_read_tasks: boolean;
  can_create_tasks: boolean;
  can_edit_tasks: boolean;
  can_delete_tasks: boolean;
  can_edit_projects: boolean;
  can_edit_notes: boolean;
  can_manage_calendar: boolean;
  can_access_shared_workspaces: boolean;
}

export interface AIPreferences {
  user_id: string;
  default_provider_id: string;
  default_model_slug: string;
  fallback_provider_id: string | null;
  auto_extract_inbox: boolean;
  share_data_with_ai: boolean;
  keep_action_log: boolean;
}

export interface ExtractedTaskDraft {
  id: string;
  selected: boolean;
  title: string;
  due_date: string | null;
  due_label: string;
  priority: TaskPriority;
  project_name: string;
  subtasks: string[];
}

export interface AIInboxCapture {
  id: string;
  workspace_id: string;
  owner_id: string;
  capture_type: 'text' | 'voice' | 'file';
  raw_text: string;
  audio_path: string | null;
  attachment_id: string | null;
  status: 'unprocessed' | 'ready_to_review' | 'saved' | 'discarded';
  extracted_items: ExtractedTaskDraft[];
  provider_id: string;
  created_at: string;
}

export interface AIConversation {
  id: string;
  user_id: string;
  workspace_id: string;
  title: string;
  context_type: 'chat' | 'task' | 'project' | 'notes';
  context_entity_id: string | null;
  provider_id: string;
  model_slug: string;
  created_at: string;
  updated_at: string;
}

export interface AIMessage {
  id: string;
  conversation_id: string;
  user_id: string;
  role: 'user' | 'assistant' | 'system';
  content: string;
  context_summary: string | null;
  action_request_id: string | null;
  tokens_used: number;
  created_at: string;
}

export interface ProposedAIAction {
  id: string;
  action_type: 'create_task' | 'update_task' | 'delete_task' | 'create_project' | 'create_note' | 'create_event';
  target_type: string;
  target_id?: string | null;
  title: string;
  before_label?: string;
  after_label?: string;
  payload: Record<string, unknown>;
}

export interface AIActionRequest {
  id: string;
  user_id: string;
  workspace_id: string;
  conversation_id: string | null;
  provider_id: string;
  title: string;
  summary: string;
  actions_json: ProposedAIAction[];
  status: 'pending' | 'approved' | 'rejected' | 'partially_approved';
  created_at: string;
}

export interface AIPlanBlock {
  time: string;
  end_time: string;
  duration_minutes: number;
  task_id: string | null;
  title: string;
  project: string;
  tag: string;
  tag_tone: 'er' | 'wn' | 'ac' | 'default';
  new_due_date?: string | null;
}

export interface AIPlan {
  id: string;
  user_id: string;
  workspace_id: string;
  plan_type: 'daily' | 'weekly' | 'reschedule';
  plan_date: string;
  summary: string;
  blocks_json: AIPlanBlock[];
  deadline_coverage_pct: number;
  workload_pct: number;
  status: 'proposed' | 'accepted' | 'rejected';
  created_at: string;
}

export interface UserTheme {
  user_id?: string;
  mode: 'dark' | 'light' | 'system';
  preset_name: string;
  primary_color: string;
  secondary_color: string;
  accent_color: string;
  background_color: string;
  sidebar_color: string;
  card_background: string;
  text_color: string;
  border_color: string;
  button_color: string;
  highlight_color: string;
  success_color: string;
  warning_color: string;
  error_color: string;
  font_family: string;
  font_scale: 'small' | 'medium' | 'large';
  density: 'compact' | 'comfortable' | 'spacious';
  corners: 'sharp' | 'rounded' | 'pill';
  reduce_motion: boolean;
}

export interface UserPreferences {
  user_id?: string;
  active_workspace_id: string | null;
  onboarding_completed: boolean;
  notify_push: boolean;
  notify_email_digest: boolean;
  notify_slack: boolean;
  two_factor_enabled: boolean;
  biometric_lock_enabled: boolean;
  start_of_week: string;
}

-- Taskora AI, Inbox & Personalization Schema Migration

-- 1. AI PROVIDERS & MODELS CATALOG
create table if not exists public.ai_providers (
  id text primary key,
  name text not null,
  vendor text not null,
  description text not null default '',
  base_url text,
  is_free_tier boolean not null default false,
  supports_byok boolean not null default true,
  is_built_in boolean not null default false,
  default_model_slug text not null,
  sort_order integer not null default 10
);

create table if not exists public.ai_models (
  id text primary key,
  provider_id text not null references public.ai_providers(id) on delete cascade,
  name text not null,
  context_window integer not null default 128000,
  is_free_tier boolean not null default false,
  supports_tools boolean not null default true,
  supports_audio boolean not null default false,
  rpm_limit integer,
  rpd_limit integer
);

-- Seed verified AI providers (Free-tier + BYOK)
insert into public.ai_providers (id, name, vendor, description, base_url, is_free_tier, supports_byok, is_built_in, default_model_slug, sort_order) values
  ('taskora_default', 'Taskora Default AI', 'Taskora', 'Built-in router across free-tier Gemini, Groq & OpenRouter', null, true, false, true, 'auto-free', 1),
  ('gemini', 'Gemini / Google', 'Google AI Studio', 'Free tier available (no credit card required)', 'https://generativelanguage.googleapis.com/v1beta', true, true, false, 'gemini-2.5-flash', 2),
  ('groq', 'Groq', 'Groq Console', 'Free tier ultra-fast inference + Whisper audio', 'https://api.groq.com/openai/v1', true, true, false, 'openai/gpt-oss-120b', 3),
  ('openrouter', 'OpenRouter', 'OpenRouter', 'Access :free models (50 req/day free)', 'https://openrouter.ai/api/v1', true, true, false, 'openrouter/free', 4),
  ('mistral', 'Mistral', 'Mistral AI', 'Free mode available for prototyping', 'https://api.mistral.ai/v1', true, true, false, 'mistral-small-latest', 5),
  ('anthropic', 'Claude / Anthropic', 'Anthropic', 'Bring your own Anthropic API key', 'https://api.anthropic.com/v1', false, true, false, 'claude-sonnet-4-20250514', 6),
  ('openai', 'ChatGPT / OpenAI', 'OpenAI', 'Bring your own OpenAI API key', 'https://api.openai.com/v1', false, true, false, 'gpt-4o-mini', 7),
  ('deepseek', 'DeepSeek', 'DeepSeek', 'Bring your own DeepSeek API key', 'https://api.deepseek.com/v1', false, true, false, 'deepseek-chat', 8),
  ('custom', 'Custom OpenAI-compatible API', 'Custom', 'Self-hosted or custom OpenAI-compatible endpoint', null, false, true, false, 'custom-model', 9)
on conflict (id) do update set
  name = excluded.name,
  vendor = excluded.vendor,
  description = excluded.description,
  base_url = excluded.base_url,
  is_free_tier = excluded.is_free_tier,
  default_model_slug = excluded.default_model_slug,
  sort_order = excluded.sort_order;

insert into public.ai_models (id, provider_id, name, context_window, is_free_tier, supports_tools, supports_audio, rpm_limit, rpd_limit) values
  ('auto-free', 'taskora_default', 'Taskora Smart Free Router', 128000, true, true, false, 30, 1000),
  ('gemini-2.5-flash', 'gemini', 'Gemini 2.5 Flash', 1000000, true, true, true, 10, 250),
  ('gemini-2.5-flash-lite', 'gemini', 'Gemini 2.5 Flash-Lite', 1000000, true, true, false, 15, 1000),
  ('openai/gpt-oss-120b', 'groq', 'GPT-OSS 120B (Groq)', 128000, true, true, false, 30, 1000),
  ('openai/gpt-oss-20b', 'groq', 'GPT-OSS 20B Fast (Groq)', 128000, true, true, false, 30, 1000),
  ('whisper-large-v3-turbo', 'groq', 'Whisper Large v3 Turbo', 0, true, false, true, 20, 2000),
  ('openrouter/free', 'openrouter', 'OpenRouter Free Router', 128000, true, true, false, 20, 50),
  ('mistral-small-latest', 'mistral', 'Mistral Small', 128000, true, true, false, 10, 500),
  ('claude-sonnet-4-20250514', 'anthropic', 'Claude Sonnet', 200000, false, true, false, null, null),
  ('gpt-4o-mini', 'openai', 'GPT-4o mini', 128000, false, true, false, null, null),
  ('deepseek-chat', 'deepseek', 'DeepSeek Chat', 64000, false, true, false, null, null),
  ('custom-model', 'custom', 'Custom Model', 32000, false, true, false, null, null)
on conflict (id) do update set
  name = excluded.name,
  is_free_tier = excluded.is_free_tier,
  rpm_limit = excluded.rpm_limit,
  rpd_limit = excluded.rpd_limit;

-- 2. USER AI CONNECTIONS (Encrypted server-side; never return encrypted_api_key to client!)
create table if not exists public.user_ai_connections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  provider_id text not null references public.ai_providers(id) on delete cascade,
  selected_model_slug text not null,
  encrypted_api_key text,
  has_key boolean not null default false,
  key_last4 text,
  custom_base_url text,
  action_mode text not null default 'approval' check (action_mode in ('read_only', 'approval', 'trusted')),
  monthly_token_limit integer not null default 500000,
  status text not null default 'connected' check (status in ('connected', 'expired', 'error', 'disconnected')),
  last_tested_at timestamptz,
  last_latency_ms integer,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, provider_id)
);

alter table public.user_ai_connections add column if not exists has_key boolean not null default false;

create or replace function public.sync_user_ai_connection_has_key()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.has_key := (new.encrypted_api_key is not null and length(new.encrypted_api_key) > 0);
  return new;
end;
$$;

drop trigger if exists trg_user_ai_connections_has_key on public.user_ai_connections;
create trigger trg_user_ai_connections_has_key
  before insert or update on public.user_ai_connections
  for each row execute function public.sync_user_ai_connection_has_key();

drop trigger if exists trg_user_ai_connections_updated_at on public.user_ai_connections;
create trigger trg_user_ai_connections_updated_at
  before update on public.user_ai_connections
  for each row execute function public.set_updated_at();

-- Safe view for client queries that NEVER exposes encrypted_api_key and respects RLS via security_invoker
create or replace view public.user_ai_connections_safe
with (security_invoker = true) as
select
  id, user_id, provider_id, selected_model_slug, key_last4, custom_base_url,
  action_mode, monthly_token_limit, status, last_tested_at, last_latency_ms,
  created_at, updated_at, has_key
from public.user_ai_connections;

-- 3. AI PREFERENCES & PERMISSIONS
create table if not exists public.ai_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  default_provider_id text not null default 'taskora_default' references public.ai_providers(id),
  default_model_slug text not null default 'auto-free',
  fallback_provider_id text default 'groq',
  auto_extract_inbox boolean not null default true,
  share_data_with_ai boolean not null default true,
  keep_action_log boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.ai_permissions (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  action_mode text not null default 'approval' check (action_mode in ('read_only', 'approval', 'trusted')),
  can_read_tasks boolean not null default true,
  can_create_tasks boolean not null default true,
  can_edit_tasks boolean not null default true,
  can_delete_tasks boolean not null default false,
  can_edit_projects boolean not null default true,
  can_edit_notes boolean not null default true,
  can_manage_calendar boolean not null default false,
  can_access_shared_workspaces boolean not null default false,
  updated_at timestamptz not null default now()
);

-- 4. AI CONVERSATIONS, MESSAGES, ACTION REQUESTS, ACTION LOGS, USAGE LOGS
create table if not exists public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  title text not null default 'New conversation',
  context_type text not null default 'chat' check (context_type in ('chat', 'task', 'project', 'notes')),
  context_entity_id uuid,
  provider_id text not null default 'taskora_default',
  model_slug text not null default 'auto-free',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_ai_conversations_user on public.ai_conversations(user_id, updated_at desc);
drop trigger if exists trg_ai_conversations_updated_at on public.ai_conversations;
create trigger trg_ai_conversations_updated_at
  before update on public.ai_conversations
  for each row execute function public.set_updated_at();

create table if not exists public.ai_action_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  provider_id text not null default 'taskora_default',
  title text not null,
  summary text not null default '',
  actions_json jsonb not null default '[]'::jsonb,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'partially_approved')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create index if not exists idx_ai_action_requests_user on public.ai_action_requests(user_id, status, created_at desc);

create table if not exists public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('user', 'assistant', 'system')),
  content text not null,
  context_summary text,
  action_request_id uuid references public.ai_action_requests(id) on delete set null,
  tokens_used integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_ai_messages_conv on public.ai_messages(conversation_id, created_at asc);

create table if not exists public.ai_action_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  request_id uuid references public.ai_action_requests(id) on delete set null,
  provider_id text not null,
  action_type text not null,
  target_type text not null,
  target_id uuid,
  before_state jsonb,
  after_state jsonb,
  status text not null default 'executed' check (status in ('executed', 'rejected', 'blocked')),
  created_at timestamptz not null default now()
);

create index if not exists idx_ai_action_logs_user on public.ai_action_logs(user_id, created_at desc);

create table if not exists public.ai_usage_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  provider_id text not null,
  model_slug text not null,
  feature text not null default 'chat',
  prompt_tokens integer not null default 0,
  completion_tokens integer not null default 0,
  total_tokens integer not null default 0,
  latency_ms integer not null default 0,
  success boolean not null default true,
  error_message text,
  created_at timestamptz not null default now()
);

create index if not exists idx_ai_usage_logs_user on public.ai_usage_logs(user_id, created_at desc);

-- 5. AI INBOX CAPTURES & AI PLANS
create table if not exists public.ai_inbox_captures (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  capture_type text not null default 'text' check (capture_type in ('text', 'voice', 'file')),
  raw_text text not null default '',
  audio_path text,
  attachment_id uuid references public.attachments(id) on delete set null,
  status text not null default 'ready_to_review' check (status in ('unprocessed', 'ready_to_review', 'saved', 'discarded')),
  extracted_items jsonb not null default '[]'::jsonb,
  provider_id text not null default 'taskora_default',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_ai_inbox_ws on public.ai_inbox_captures(workspace_id, created_at desc);
drop trigger if exists trg_ai_inbox_updated_at on public.ai_inbox_captures;
create trigger trg_ai_inbox_updated_at
  before update on public.ai_inbox_captures
  for each row execute function public.set_updated_at();

create table if not exists public.ai_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  plan_type text not null default 'daily' check (plan_type in ('daily', 'weekly', 'reschedule')),
  plan_date date not null default current_date,
  summary text not null default '',
  blocks_json jsonb not null default '[]'::jsonb,
  deadline_coverage_pct integer not null default 100,
  workload_pct integer not null default 70,
  status text not null default 'proposed' check (status in ('proposed', 'accepted', 'rejected')),
  created_at timestamptz not null default now()
);

-- 6. PERSONALIZATION TABLES
create table if not exists public.user_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  active_workspace_id uuid references public.workspaces(id) on delete set null,
  onboarding_completed boolean not null default false,
  notify_push boolean not null default true,
  notify_email_digest boolean not null default true,
  notify_slack boolean not null default false,
  two_factor_enabled boolean not null default false,
  biometric_lock_enabled boolean not null default false,
  start_of_week text not null default 'monday',
  updated_at timestamptz not null default now()
);

create table if not exists public.user_themes (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  mode text not null default 'dark' check (mode in ('dark', 'light', 'system')),
  preset_name text not null default 'Lime Noir',
  primary_color text not null default '#C5F45B',
  secondary_color text not null default '#1c1c1c',
  accent_color text not null default '#C5F45B',
  background_color text not null default '#090909',
  sidebar_color text not null default '#0e0e0e',
  card_background text not null default '#131313',
  text_color text not null default '#ffffff',
  border_color text not null default '#2b2b2b',
  button_color text not null default '#C5F45B',
  highlight_color text not null default '#C5F45B',
  success_color text not null default '#4ade80',
  warning_color text not null default '#fbbf24',
  error_color text not null default '#f87171',
  font_family text not null default 'Manrope',
  font_scale text not null default 'medium' check (font_scale in ('small', 'medium', 'large')),
  density text not null default 'comfortable' check (density in ('compact', 'comfortable', 'spacious')),
  corners text not null default 'rounded' check (corners in ('sharp', 'rounded', 'pill')),
  reduce_motion boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.workspace_themes (
  workspace_id uuid primary key references public.workspaces(id) on delete cascade,
  theme_json jsonb not null default '{}'::jsonb,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.dashboard_layouts (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  widgets_json jsonb not null default '["focus_ring","quick_actions","today_tasks","upcoming_deadlines"]'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.navigation_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  tab_bar_items jsonb not null default '["home","tasks","ai","calendar","more"]'::jsonb,
  sidebar_collapsed boolean not null default false,
  compact_nav boolean not null default false,
  updated_at timestamptz not null default now()
);

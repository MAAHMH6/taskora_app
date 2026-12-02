-- Taskora Row Level Security, Auto-Provisioning & Storage Policies

-- 1. Helper functions for workspace authorization
create or replace function public.is_workspace_member(ws_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.workspace_members wm
    where wm.workspace_id = ws_id
      and wm.user_id = (select auth.uid())
      and (wm.expires_at is null or wm.expires_at > now())
  )
  or exists (
    select 1 from public.workspaces w
    where w.id = ws_id and w.owner_id = (select auth.uid())
  );
$$;

create or replace function public.can_edit_workspace(ws_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.workspace_members wm
    where wm.workspace_id = ws_id
      and wm.user_id = (select auth.uid())
      and wm.role in ('owner', 'editor')
      and (wm.expires_at is null or wm.expires_at > now())
  )
  or exists (
    select 1 from public.workspaces w
    where w.id = ws_id and w.owner_id = (select auth.uid())
  );
$$;

create or replace function public.is_workspace_owner(ws_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.workspaces w
    where w.id = ws_id and w.owner_id = (select auth.uid())
  );
$$;

-- 2. Auto-provision new user profile, workspace, preferences & defaults
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ws_id uuid;
  v_name text;
begin
  v_name := coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(coalesce(new.email, 'User'), '@', 1));

  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, v_name)
  on conflict (id) do update set email = excluded.email;

  insert into public.workspaces (name, owner_id)
  values (v_name || '''s Workspace', new.id)
  returning id into v_ws_id;

  insert into public.workspace_members (workspace_id, user_id, role)
  values (v_ws_id, new.id, 'owner')
  on conflict (workspace_id, user_id) do nothing;

  insert into public.user_preferences (user_id, active_workspace_id)
  values (new.id, v_ws_id)
  on conflict (user_id) do nothing;

  insert into public.user_themes (user_id) values (new.id) on conflict (user_id) do nothing;
  insert into public.dashboard_layouts (user_id) values (new.id) on conflict (user_id) do nothing;
  insert into public.navigation_preferences (user_id) values (new.id) on conflict (user_id) do nothing;
  insert into public.ai_preferences (user_id) values (new.id) on conflict (user_id) do nothing;
  insert into public.ai_permissions (user_id) values (new.id) on conflict (user_id) do nothing;

  insert into public.user_ai_connections (user_id, provider_id, selected_model_slug, status)
  values (new.id, 'taskora_default', 'auto-free', 'connected')
  on conflict (user_id, provider_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 3. Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.workspace_invitations enable row level security;
alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.tasks enable row level security;
alter table public.subtasks enable row level security;
alter table public.tags enable row level security;
alter table public.task_tags enable row level security;
alter table public.recurring_tasks enable row level security;
alter table public.task_templates enable row level security;
alter table public.folders enable row level security;
alter table public.notes enable row level security;
alter table public.calendar_events enable row level security;
alter table public.reminders enable row level security;
alter table public.attachments enable row level security;
alter table public.comments enable row level security;
alter table public.activity_logs enable row level security;
alter table public.focus_sessions enable row level security;
alter table public.notifications enable row level security;
alter table public.integrations enable row level security;
alter table public.ai_providers enable row level security;
alter table public.ai_models enable row level security;
alter table public.user_ai_connections enable row level security;
alter table public.ai_preferences enable row level security;
alter table public.ai_permissions enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.ai_action_requests enable row level security;
alter table public.ai_action_logs enable row level security;
alter table public.ai_usage_logs enable row level security;
alter table public.ai_inbox_captures enable row level security;
alter table public.ai_plans enable row level security;
alter table public.user_preferences enable row level security;
alter table public.user_themes enable row level security;
alter table public.workspace_themes enable row level security;
alter table public.dashboard_layouts enable row level security;
alter table public.navigation_preferences enable row level security;

-- 4. Profiles policies
drop policy if exists "profiles_select_self_or_coworker" on public.profiles;
create policy "profiles_select_self_or_coworker" on public.profiles
  for select using (
    id = auth.uid()
    or exists (
      select 1 from public.workspace_members wm1
      join public.workspace_members wm2 on wm1.workspace_id = wm2.workspace_id
      where wm1.user_id = auth.uid() and wm2.user_id = profiles.id
    )
  );
drop policy if exists "profiles_update_self" on public.profiles;
create policy "profiles_update_self" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid());
drop policy if exists "profiles_insert_self" on public.profiles;
create policy "profiles_insert_self" on public.profiles
  for insert with check (id = auth.uid());

-- 5. Workspaces & Members & Invitations
drop policy if exists "workspaces_select" on public.workspaces;
create policy "workspaces_select" on public.workspaces
  for select using (public.is_workspace_member(id));
drop policy if exists "workspaces_insert" on public.workspaces;
create policy "workspaces_insert" on public.workspaces
  for insert with check (owner_id = auth.uid());
drop policy if exists "workspaces_update" on public.workspaces;
create policy "workspaces_update" on public.workspaces
  for update using (public.is_workspace_owner(id));
drop policy if exists "workspaces_delete" on public.workspaces;
create policy "workspaces_delete" on public.workspaces
  for delete using (public.is_workspace_owner(id));

drop policy if exists "ws_members_select" on public.workspace_members;
create policy "ws_members_select" on public.workspace_members
  for select using (public.is_workspace_member(workspace_id));
drop policy if exists "ws_members_manage" on public.workspace_members;
create policy "ws_members_manage" on public.workspace_members
  for all using (public.is_workspace_owner(workspace_id) or user_id = auth.uid())
  with check (public.is_workspace_owner(workspace_id));

drop policy if exists "ws_invitations_select" on public.workspace_invitations;
create policy "ws_invitations_select" on public.workspace_invitations
  for select using (
    public.is_workspace_member(workspace_id)
    or lower(email) = lower(coalesce((select email from public.profiles where id = auth.uid()), ''))
  );
drop policy if exists "ws_invitations_manage" on public.workspace_invitations;
create policy "ws_invitations_manage" on public.workspace_invitations
  for all using (public.is_workspace_owner(workspace_id))
  with check (public.is_workspace_owner(workspace_id));

-- 6. Workspace-scoped tables (Projects, Tasks, Notes, Folders, Calendar, Files, etc.)
drop policy if exists "projects_select" on public.projects;
create policy "projects_select" on public.projects for select using (public.is_workspace_member(workspace_id));
drop policy if exists "projects_write" on public.projects;
create policy "projects_write" on public.projects for insert with check (public.can_edit_workspace(workspace_id) and owner_id = auth.uid());
drop policy if exists "projects_update" on public.projects;
create policy "projects_update" on public.projects for update using (public.can_edit_workspace(workspace_id));
drop policy if exists "projects_delete" on public.projects;
create policy "projects_delete" on public.projects for delete using (public.is_workspace_owner(workspace_id) or owner_id = auth.uid());

drop policy if exists "project_members_select" on public.project_members;
create policy "project_members_select" on public.project_members
  for select using (exists (select 1 from public.projects p where p.id = project_id and public.is_workspace_member(p.workspace_id)));
drop policy if exists "project_members_manage" on public.project_members;
create policy "project_members_manage" on public.project_members
  for all using (exists (select 1 from public.projects p where p.id = project_id and public.can_edit_workspace(p.workspace_id)));

drop policy if exists "tasks_select" on public.tasks;
create policy "tasks_select" on public.tasks for select using (public.is_workspace_member(workspace_id));
drop policy if exists "tasks_insert" on public.tasks;
create policy "tasks_insert" on public.tasks for insert with check (public.can_edit_workspace(workspace_id) and owner_id = auth.uid());
drop policy if exists "tasks_update" on public.tasks;
create policy "tasks_update" on public.tasks for update using (public.can_edit_workspace(workspace_id));
drop policy if exists "tasks_delete" on public.tasks;
create policy "tasks_delete" on public.tasks for delete using (public.can_edit_workspace(workspace_id));

drop policy if exists "subtasks_select" on public.subtasks;
create policy "subtasks_select" on public.subtasks
  for select using (exists (select 1 from public.tasks t where t.id = task_id and public.is_workspace_member(t.workspace_id)));
drop policy if exists "subtasks_write" on public.subtasks;
create policy "subtasks_write" on public.subtasks
  for all using (exists (select 1 from public.tasks t where t.id = task_id and public.can_edit_workspace(t.workspace_id)))
  with check (exists (select 1 from public.tasks t where t.id = task_id and public.can_edit_workspace(t.workspace_id)));

drop policy if exists "tags_all" on public.tags;
create policy "tags_all" on public.tags
  for all using (public.is_workspace_member(workspace_id))
  with check (public.can_edit_workspace(workspace_id));

drop policy if exists "task_tags_all" on public.task_tags;
create policy "task_tags_all" on public.task_tags
  for all using (exists (select 1 from public.tasks t where t.id = task_id and public.is_workspace_member(t.workspace_id)))
  with check (exists (select 1 from public.tasks t where t.id = task_id and public.can_edit_workspace(t.workspace_id)));

drop policy if exists "recurring_tasks_select" on public.recurring_tasks;
create policy "recurring_tasks_select" on public.recurring_tasks for select using (public.is_workspace_member(workspace_id));
drop policy if exists "recurring_tasks_write" on public.recurring_tasks;
create policy "recurring_tasks_write" on public.recurring_tasks for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "task_templates_select" on public.task_templates;
create policy "task_templates_select" on public.task_templates for select using (public.is_workspace_member(workspace_id));
drop policy if exists "task_templates_write" on public.task_templates;
create policy "task_templates_write" on public.task_templates for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "folders_select" on public.folders;
create policy "folders_select" on public.folders for select using (public.is_workspace_member(workspace_id));
drop policy if exists "folders_write" on public.folders;
create policy "folders_write" on public.folders for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "notes_select" on public.notes;
create policy "notes_select" on public.notes for select using (public.is_workspace_member(workspace_id));
drop policy if exists "notes_write" on public.notes;
create policy "notes_write" on public.notes for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "calendar_events_select" on public.calendar_events;
create policy "calendar_events_select" on public.calendar_events for select using (public.is_workspace_member(workspace_id));
drop policy if exists "calendar_events_write" on public.calendar_events;
create policy "calendar_events_write" on public.calendar_events for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "reminders_select" on public.reminders;
create policy "reminders_select" on public.reminders for select using (public.is_workspace_member(workspace_id));
drop policy if exists "reminders_write" on public.reminders;
create policy "reminders_write" on public.reminders for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "attachments_select" on public.attachments;
create policy "attachments_select" on public.attachments for select using (public.is_workspace_member(workspace_id));
drop policy if exists "attachments_write" on public.attachments;
create policy "attachments_write" on public.attachments for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

drop policy if exists "comments_select" on public.comments;
create policy "comments_select" on public.comments for select using (public.is_workspace_member(workspace_id));
drop policy if exists "comments_insert" on public.comments;
create policy "comments_insert" on public.comments for insert with check (public.is_workspace_member(workspace_id) and author_id = auth.uid());
drop policy if exists "comments_delete" on public.comments;
create policy "comments_delete" on public.comments for delete using (author_id = auth.uid() or public.is_workspace_owner(workspace_id));

drop policy if exists "activity_logs_select" on public.activity_logs;
create policy "activity_logs_select" on public.activity_logs for select using (public.is_workspace_member(workspace_id));
drop policy if exists "activity_logs_insert" on public.activity_logs;
create policy "activity_logs_insert" on public.activity_logs for insert with check (public.is_workspace_member(workspace_id));

drop policy if exists "focus_sessions_self" on public.focus_sessions;
create policy "focus_sessions_self" on public.focus_sessions for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists "notifications_self" on public.notifications;
create policy "notifications_self" on public.notifications for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "integrations_select" on public.integrations;
create policy "integrations_select" on public.integrations for select using (public.is_workspace_member(workspace_id));
drop policy if exists "integrations_write" on public.integrations;
create policy "integrations_write" on public.integrations for all using (public.can_edit_workspace(workspace_id)) with check (public.can_edit_workspace(workspace_id));

-- 7. AI Catalog (public read for authenticated users) & Private AI user tables
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

drop policy if exists "ai_providers_read" on public.ai_providers;
create policy "ai_providers_read" on public.ai_providers for select to authenticated using (true);
drop policy if exists "ai_models_read" on public.ai_models;
create policy "ai_models_read" on public.ai_models for select to authenticated using (true);

-- Protect encrypted_api_key column at SQL level
revoke select (encrypted_api_key) on public.user_ai_connections from authenticated, anon;
drop policy if exists "user_ai_connections_self" on public.user_ai_connections;
create policy "user_ai_connections_self" on public.user_ai_connections
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on public.user_ai_connections_safe to authenticated;

drop policy if exists "ai_preferences_self" on public.ai_preferences;
create policy "ai_preferences_self" on public.ai_preferences for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_permissions_self" on public.ai_permissions;
create policy "ai_permissions_self" on public.ai_permissions for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_conversations_self" on public.ai_conversations;
create policy "ai_conversations_self" on public.ai_conversations for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_messages_self" on public.ai_messages;
create policy "ai_messages_self" on public.ai_messages for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_action_requests_self" on public.ai_action_requests;
create policy "ai_action_requests_self" on public.ai_action_requests for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_action_logs_self" on public.ai_action_logs;
create policy "ai_action_logs_self" on public.ai_action_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_usage_logs_self" on public.ai_usage_logs;
create policy "ai_usage_logs_self" on public.ai_usage_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "ai_inbox_captures_ws" on public.ai_inbox_captures;
create policy "ai_inbox_captures_ws" on public.ai_inbox_captures
  for all using (public.is_workspace_member(workspace_id) and owner_id = auth.uid())
  with check (public.can_edit_workspace(workspace_id) and owner_id = auth.uid());
drop policy if exists "ai_plans_self" on public.ai_plans;
create policy "ai_plans_self" on public.ai_plans for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 8. Personalization tables
drop policy if exists "user_preferences_self" on public.user_preferences;
create policy "user_preferences_self" on public.user_preferences for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "user_themes_self" on public.user_themes;
create policy "user_themes_self" on public.user_themes for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "workspace_themes_select" on public.workspace_themes;
create policy "workspace_themes_select" on public.workspace_themes for select using (public.is_workspace_member(workspace_id));
drop policy if exists "workspace_themes_write" on public.workspace_themes;
create policy "workspace_themes_write" on public.workspace_themes for all using (public.is_workspace_owner(workspace_id)) with check (public.is_workspace_owner(workspace_id));
drop policy if exists "dashboard_layouts_self" on public.dashboard_layouts;
create policy "dashboard_layouts_self" on public.dashboard_layouts for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "navigation_preferences_self" on public.navigation_preferences;
create policy "navigation_preferences_self" on public.navigation_preferences for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 9. Supabase Storage buckets & policies
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('taskora-files', 'taskora-files', false, 26214400, null),
  ('taskora-avatars', 'taskora-avatars', true, 5242880, array['image/png', 'image/jpeg', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

drop policy if exists "taskora_files_select" on storage.objects;
create policy "taskora_files_select" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'taskora-files'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.attachments a
        where a.storage_path = name and public.is_workspace_member(a.workspace_id)
      )
    )
  );

drop policy if exists "taskora_files_insert" on storage.objects;
create policy "taskora_files_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'taskora-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "taskora_files_update" on storage.objects;
create policy "taskora_files_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'taskora-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'taskora-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "taskora_files_delete" on storage.objects;
create policy "taskora_files_delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'taskora-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "taskora_avatars_read" on storage.objects;
create policy "taskora_avatars_read" on storage.objects
  for select using (bucket_id = 'taskora-avatars');

drop policy if exists "taskora_avatars_write" on storage.objects;
create policy "taskora_avatars_write" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'taskora-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "taskora_avatars_update" on storage.objects;
create policy "taskora_avatars_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'taskora-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'taskora-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "taskora_avatars_delete" on storage.objects;
create policy "taskora_avatars_delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'taskora-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

import { corsHeaders, getAuthedClients, jsonResponse } from '../_shared/supabase.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { user, adminClient } = await getAuthedClients(req);
    const { action, workspaceId, token } = await req.json();

    if (action === 'export_data') {
      const [profile, tasks, projects, notes, events, focus, prefs, theme] = await Promise.all([
        adminClient.from('profiles').select('*').eq('id', user.id).single(),
        adminClient.from('tasks').select('*').eq('owner_id', user.id),
        adminClient.from('projects').select('*').eq('owner_id', user.id),
        adminClient.from('notes').select('*').eq('owner_id', user.id),
        adminClient.from('calendar_events').select('*').eq('owner_id', user.id),
        adminClient.from('focus_sessions').select('*').eq('owner_id', user.id),
        adminClient.from('user_preferences').select('*').eq('user_id', user.id).single(),
        adminClient.from('user_themes').select('*').eq('user_id', user.id).single(),
      ]);

      return jsonResponse({
        exportedAt: new Date().toISOString(),
        profile: profile.data,
        tasks: tasks.data ?? [],
        projects: projects.data ?? [],
        notes: notes.data ?? [],
        calendar_events: events.data ?? [],
        focus_sessions: focus.data ?? [],
        preferences: prefs.data,
        theme: theme.data,
      });
    }

    if (action === 'accept_invite' && token) {
      const { data: invite } = await adminClient
        .from('workspace_invitations')
        .select('*')
        .eq('token', token)
        .eq('status', 'pending')
        .maybeSingle();

      if (!invite) return jsonResponse({ error: 'Invitation not found or expired' }, 404);
      if (invite.expires_at && new Date(invite.expires_at).getTime() < Date.now()) {
        await adminClient.from('workspace_invitations').update({ status: 'expired' }).eq('id', invite.id);
        return jsonResponse({ error: 'Invitation has expired' }, 410);
      }

      await adminClient.from('workspace_members').upsert(
        {
          workspace_id: invite.workspace_id,
          user_id: user.id,
          role: invite.role,
          expires_at: invite.role === 'guest' ? invite.expires_at : null,
        },
        { onConflict: 'workspace_id,user_id' }
      );
      await adminClient.from('workspace_invitations').update({ status: 'accepted' }).eq('id', invite.id);
      return jsonResponse({ joinedWorkspaceId: invite.workspace_id });
    }

    if (action === 'delete_account') {
      // Clean up owned storage objects first
      const [{ data: files }, { data: avatars }] = await Promise.all([
        adminClient.storage.from('taskora-files').list(user.id),
        adminClient.storage.from('taskora-avatars').list(user.id),
      ]);
      if (files?.length) {
        await adminClient.storage.from('taskora-files').remove(files.map((f) => `${user.id}/${f.name}`));
      }
      if (avatars?.length) {
        await adminClient.storage.from('taskora-avatars').remove(avatars.map((f) => `${user.id}/${f.name}`));
      }
      const { error: delErr } = await adminClient.auth.admin.deleteUser(user.id);
      if (delErr) throw delErr;
      return jsonResponse({ deleted: true });
    }

    if (action === 'join_share_link' && workspaceId && token) {
      const { data: ws } = await adminClient
        .from('workspaces')
        .select('id, shareable_link_enabled, shareable_token')
        .eq('id', workspaceId)
        .eq('shareable_token', token)
        .eq('shareable_link_enabled', true)
        .maybeSingle();
      if (!ws) return jsonResponse({ error: 'Share link is invalid or disabled' }, 404);
      await adminClient.from('workspace_members').upsert(
        { workspace_id: ws.id, user_id: user.id, role: 'viewer' },
        { onConflict: 'workspace_id,user_id' }
      );
      return jsonResponse({ joinedWorkspaceId: ws.id });
    }

    return jsonResponse({ error: 'Unknown action' }, 400);
  } catch (err) {
    const msg = err instanceof Error ? err.message : 'Unexpected error';
    return jsonResponse({ error: msg }, msg === 'Unauthorized' ? 401 : 500);
  }
});

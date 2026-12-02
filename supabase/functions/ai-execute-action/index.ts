import { corsHeaders, getAuthedClients, jsonResponse } from '../_shared/supabase.ts';

interface ProposedAction {
  id: string;
  action_type: 'create_task' | 'update_task' | 'delete_task' | 'create_project' | 'create_note' | 'create_event';
  target_type: string;
  target_id?: string | null;
  title: string;
  before_label?: string;
  after_label?: string;
  payload: Record<string, unknown>;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { user, adminClient } = await getAuthedClients(req);
    const { requestId, decision, selectedActionIds } = await req.json();

    if (!requestId) return jsonResponse({ error: 'requestId is required' }, 400);

    const { data: reqRow, error: reqErr } = await adminClient
      .from('ai_action_requests')
      .select('*')
      .eq('id', requestId)
      .eq('user_id', user.id)
      .single();

    if (reqErr || !reqRow) return jsonResponse({ error: 'Action request not found' }, 404);

    if (decision === 'reject') {
      await adminClient
        .from('ai_action_requests')
        .update({ status: 'rejected', resolved_at: new Date().toISOString() })
        .eq('id', requestId);
      return jsonResponse({ status: 'rejected', executedCount: 0 });
    }

    const { data: perms } = await adminClient.from('ai_permissions').select('*').eq('user_id', user.id).maybeSingle();
    if (perms?.action_mode === 'read_only') {
      return jsonResponse({ error: 'AI is in Read-only mode. Enable Approval or Trusted mode in AI Permissions.' }, 403);
    }

    const actions = (reqRow.actions_json as ProposedAction[]) ?? [];
    const allowedSet = selectedActionIds ? new Set<string>(selectedActionIds) : null;
    let executedCount = 0;

    for (const act of actions) {
      if (allowedSet && !allowedSet.has(act.id)) continue;

      let status: 'executed' | 'blocked' = 'executed';
      let beforeState: unknown = null;
      let afterState: unknown = null;

      if (act.action_type === 'create_task') {
        if (perms && !perms.can_create_tasks) {
          status = 'blocked';
        } else {
          const { data: created } = await adminClient
            .from('tasks')
            .insert({
              workspace_id: reqRow.workspace_id,
              owner_id: user.id,
              title: String(act.payload.title || act.title),
              description: String(act.payload.description || ''),
              priority: (act.payload.priority as string) || 'medium',
              due_date: (act.payload.due_date as string) || null,
              project_id: (act.payload.project_id as string) || null,
              estimated_minutes: Number(act.payload.estimated_minutes || 30),
            })
            .select('*')
            .single();
          afterState = created;
          executedCount++;
        }
      } else if (act.action_type === 'update_task' && act.target_id) {
        if (perms && !perms.can_edit_tasks) {
          status = 'blocked';
        } else {
          const { data: prev } = await adminClient.from('tasks').select('*').eq('id', act.target_id).eq('workspace_id', reqRow.workspace_id).maybeSingle();
          beforeState = prev;
          if (prev) {
            const patch: Record<string, unknown> = {};
            if (act.payload.due_date !== undefined) patch.due_date = act.payload.due_date;
            if (act.payload.priority !== undefined) patch.priority = act.payload.priority;
            if (act.payload.status !== undefined) patch.status = act.payload.status;
            if (act.payload.title !== undefined) patch.title = act.payload.title;
            if (act.payload.position !== undefined) patch.position = act.payload.position;
            const { data: updated } = await adminClient.from('tasks').update(patch).eq('id', act.target_id).select('*').single();
            afterState = updated;
            executedCount++;
          }
        }
      } else if (act.action_type === 'delete_task' && act.target_id) {
        if (!perms?.can_delete_tasks) {
          status = 'blocked';
        } else {
          const { data: prev } = await adminClient.from('tasks').select('*').eq('id', act.target_id).eq('workspace_id', reqRow.workspace_id).maybeSingle();
          beforeState = prev;
          if (prev) {
            await adminClient.from('tasks').delete().eq('id', act.target_id);
            executedCount++;
          }
        }
      } else if (act.action_type === 'create_project') {
        if (perms && !perms.can_edit_projects) {
          status = 'blocked';
        } else {
          const { data: created } = await adminClient
            .from('projects')
            .insert({
              workspace_id: reqRow.workspace_id,
              owner_id: user.id,
              name: String(act.payload.name || act.title),
              description: String(act.payload.description || ''),
              color: String(act.payload.color || '#C5F45B'),
            })
            .select('*')
            .single();
          afterState = created;
          executedCount++;
        }
      } else if (act.action_type === 'create_note') {
        if (perms && !perms.can_edit_notes) {
          status = 'blocked';
        } else {
          const { data: created } = await adminClient
            .from('notes')
            .insert({
              workspace_id: reqRow.workspace_id,
              owner_id: user.id,
              title: String(act.payload.title || act.title),
              content: String(act.payload.content || ''),
            })
            .select('*')
            .single();
          afterState = created;
          executedCount++;
        }
      } else if (act.action_type === 'create_event') {
        if (perms && !perms.can_manage_calendar) {
          status = 'blocked';
        } else {
          const { data: created } = await adminClient
            .from('calendar_events')
            .insert({
              workspace_id: reqRow.workspace_id,
              owner_id: user.id,
              title: String(act.payload.title || act.title),
              start_at: String(act.payload.start_at || new Date().toISOString()),
              end_at: String(act.payload.end_at || new Date(Date.now() + 3600000).toISOString()),
              event_type: 'task_block',
            })
            .select('*')
            .single();
          afterState = created;
          executedCount++;
        }
      }

      await adminClient.from('ai_action_logs').insert({
        user_id: user.id,
        workspace_id: reqRow.workspace_id,
        request_id: reqRow.id,
        provider_id: reqRow.provider_id,
        action_type: act.action_type,
        target_type: act.target_type,
        target_id: act.target_id || null,
        before_state: beforeState,
        after_state: afterState,
        status,
      });
    }

    await adminClient
      .from('ai_action_requests')
      .update({
        status: allowedSet && allowedSet.size < actions.length ? 'partially_approved' : 'approved',
        resolved_at: new Date().toISOString(),
      })
      .eq('id', requestId);

    await adminClient.from('activity_logs').insert({
      workspace_id: reqRow.workspace_id,
      actor_id: user.id,
      actor_type: 'ai',
      actor_name: reqRow.provider_id,
      action: 'approved_batch',
      entity_type: 'ai_action_request',
      entity_id: reqRow.id,
      entity_title: reqRow.title,
      summary: `Executed ${executedCount} AI-proposed changes via approval`,
    });

    return jsonResponse({ status: 'approved', executedCount });
  } catch (err) {
    const msg = err instanceof Error ? err.message : 'Unexpected error';
    return jsonResponse({ error: msg }, msg === 'Unauthorized' ? 401 : 500);
  }
});

import { corsHeaders, getAuthedClients, jsonResponse } from '../_shared/supabase.ts';
import { decryptApiKey } from '../_shared/crypto.ts';
import { getProviderAdapter, getServerDefaultKey, type AIResponse } from '../_shared/providers.ts';

interface ResolvedProvider {
  providerId: string;
  modelSlug: string;
  apiKey: string;
  baseUrl?: string | null;
}

async function resolveProviders(
  adminClient: ReturnType<typeof import('https://esm.sh/@supabase/supabase-js@2.49.1').createClient>,
  userId: string,
  requestedProviderId?: string,
  requestedModelSlug?: string,
): Promise<ResolvedProvider[]> {
  const { data: prefs } = await adminClient
    .from('ai_preferences')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();

  const { data: conns } = await adminClient
    .from('user_ai_connections')
    .select('*')
    .eq('user_id', userId);

  const { data: providers } = await adminClient.from('ai_providers').select('*');
  const providerMap = new Map((providers ?? []).map((p: { id: string; default_model_slug: string; base_url: string }) => [p.id, p]));
  const connMap = new Map((conns ?? []).map((c: { provider_id: string; encrypted_api_key?: string; selected_model_slug: string; custom_base_url?: string }) => [c.provider_id, c]));

  const orderedIds = Array.from(
    new Set(
      [
        requestedProviderId,
        prefs?.default_provider_id,
        prefs?.fallback_provider_id,
        'openrouter',
        'gemini',
        'groq',
        'mistral',
      ].filter(Boolean) as string[]
    )
  );

  // Expand taskora_default so OpenRouter is tried first, then Gemini, Groq, Mistral
  const expanded: string[] = [];
  for (const id of orderedIds) {
    if (id === 'taskora_default') {
      expanded.push('openrouter', 'gemini', 'groq', 'mistral');
    } else {
      expanded.push(id);
    }
  }

  const resolved: ResolvedProvider[] = [];
  for (const id of Array.from(new Set(expanded))) {
    const conn = connMap.get(id);
    const meta = providerMap.get(id);
    let apiKey: string | undefined;
    if (conn?.encrypted_api_key) {
      apiKey = await decryptApiKey(conn.encrypted_api_key);
    } else {
      apiKey = getServerDefaultKey(id);
    }
    if (apiKey) {
      let modelSlug = (id === requestedProviderId && requestedModelSlug) || conn?.selected_model_slug || meta?.default_model_slug || '';
      if (modelSlug === 'auto-free' || !modelSlug) {
        modelSlug = meta?.default_model_slug || (id === 'openrouter' ? 'openrouter/free' : '');
      }
      resolved.push({
        providerId: id,
        modelSlug,
        apiKey,
        baseUrl: conn?.custom_base_url || meta?.base_url,
      });
    }
  }
  return resolved;
}

async function runWithFallback(
  candidates: ResolvedProvider[],
  params: { systemPrompt: string; userPrompt: string; messages?: Array<{ role: 'user' | 'assistant'; content: string }>; jsonMode?: boolean }
): Promise<AIResponse> {
  if (candidates.length === 0) {
    throw new Error('NO_PROVIDER_CONFIGURED');
  }
  let lastErr: Error | null = null;
  for (const c of candidates) {
    try {
      const adapter = getProviderAdapter(c.providerId);
      return await adapter.complete({
        providerId: c.providerId,
        modelSlug: c.modelSlug,
        apiKey: c.apiKey,
        baseUrl: c.baseUrl,
        systemPrompt: params.systemPrompt,
        userPrompt: params.userPrompt,
        messages: params.messages,
        jsonMode: params.jsonMode,
      });
    } catch (err) {
      lastErr = err instanceof Error ? err : new Error(String(err));
    }
  }
  throw lastErr ?? new Error('All AI providers failed');
}

function safeParseJson<T>(raw: string, fallback: T): T {
  try {
    const cleaned = raw.replace(/^```json\s*/i, '').replace(/```\s*$/i, '').trim();
    return JSON.parse(cleaned) as T;
  } catch {
    const start = raw.indexOf('{');
    const end = raw.lastIndexOf('}');
    if (start !== -1 && end > start) {
      try {
        return JSON.parse(raw.slice(start, end + 1)) as T;
      } catch {
        return fallback;
      }
    }
    return fallback;
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { user, userClient, adminClient } = await getAuthedClients(req);
    const body = await req.json();
    const { mode, workspaceId, providerId, modelSlug } = body;

    if (workspaceId) {
      const { data: wsAccess } = await userClient
        .from('workspaces')
        .select('id')
        .eq('id', workspaceId)
        .maybeSingle();
      if (!wsAccess) {
        return jsonResponse({ error: 'Forbidden: you are not a member of this workspace.' }, 403);
      }
    }

    const { data: perms } = await adminClient.from('ai_permissions').select('*').eq('user_id', user.id).maybeSingle();
    const { data: prefs } = await adminClient.from('ai_preferences').select('*').eq('user_id', user.id).maybeSingle();

    const canRead = perms?.can_read_tasks !== false && prefs?.share_data_with_ai !== false;

    // Fetch workspace context if permitted
    let contextData = { projects: [] as unknown[], tasks: [] as unknown[], notes: [] as unknown[], events: [] as unknown[] };
    if (workspaceId && canRead) {
      const [pRes, tRes, nRes, eRes] = await Promise.all([
        adminClient.from('projects').select('id, name, status, target_date, color').eq('workspace_id', workspaceId).limit(30),
        adminClient.from('tasks').select('id, title, status, priority, due_date, estimated_minutes, project_id, is_completed').eq('workspace_id', workspaceId).order('due_date', { ascending: true }).limit(60),
        adminClient.from('notes').select('id, title, content, is_pinned').eq('workspace_id', workspaceId).limit(20),
        adminClient.from('calendar_events').select('id, title, start_at, end_at, event_type').eq('workspace_id', workspaceId).gte('start_at', new Date(Date.now() - 86400000).toISOString()).limit(30),
      ]);
      contextData = {
        projects: pRes.data ?? [],
        tasks: tRes.data ?? [],
        notes: nRes.data ?? [],
        events: eRes.data ?? [],
      };
    }

    const candidates = await resolveProviders(adminClient, user.id, providerId, modelSlug);

    if (mode === 'transcribe') {
      const audioBase64 = String(body.audioBase64 ?? '');
      if (!audioBase64) return jsonResponse({ error: 'audioBase64 is required' }, 400);
      const groqCand = candidates.find((c) => c.providerId === 'groq');
      const groqKey = groqCand?.apiKey || getServerDefaultKey('groq');
      if (!groqKey) {
        return jsonResponse({ error: 'Groq free-tier API key required for server audio transcription.' }, 422);
      }
      const bin = atob(audioBase64);
      const bytes = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
      const form = new FormData();
      form.append('file', new Blob([bytes], { type: body.mimeType || 'audio/webm' }), 'capture.webm');
      form.append('model', 'whisper-large-v3-turbo');
      const tRes = await fetch('https://api.groq.com/openai/v1/audio/transcriptions', {
        method: 'POST',
        headers: { Authorization: `Bearer ${groqKey}` },
        body: form,
      });
      if (!tRes.ok) throw new Error(`Groq Whisper (${tRes.status}): ${await tRes.text()}`);
      const tJson = await tRes.json();
      return jsonResponse({ transcript: tJson.text ?? '' });
    }

    if (mode === 'extract') {
      const rawText = String(body.text ?? '').trim();
      if (!rawText) return jsonResponse({ error: 'text is required' }, 400);

      const sys = `You extract actionable tasks from messy user notes or transcripts. Today is ${new Date().toISOString().slice(0, 10)}.
Return STRICT JSON: { "tasks": [ { "title": string, "due_date": "YYYY-MM-DD" | null, "due_label": string, "priority": "low"|"medium"|"high"|"urgent", "project_name": string, "subtasks": string[] } ] }.`;
      const res = await runWithFallback(candidates, {
        systemPrompt: sys,
        userPrompt: `Projects: ${JSON.stringify(contextData.projects)}\n\nCapture:\n${rawText}`,
        jsonMode: true,
      });

      const parsed = safeParseJson<{ tasks: unknown[] }>(res.text, { tasks: [] });
      await adminClient.from('ai_usage_logs').insert({
        user_id: user.id,
        provider_id: res.providerUsed,
        model_slug: res.modelUsed,
        feature: 'extract',
        prompt_tokens: res.promptTokens,
        completion_tokens: res.completionTokens,
        total_tokens: res.totalTokens,
        latency_ms: res.latencyMs,
      });

      return jsonResponse({ tasks: parsed.tasks ?? [], providerUsed: res.providerUsed, modelUsed: res.modelUsed });
    }

    if (mode === 'summarize_note') {
      const res = await runWithFallback(candidates, {
        systemPrompt: 'Summarize the note concisely in 1-2 sentences highlighting open action items.',
        userPrompt: `Title: ${body.title ?? ''}\n\n${body.content ?? ''}`,
      });
      await adminClient.from('ai_usage_logs').insert({
        user_id: user.id,
        provider_id: res.providerUsed,
        model_slug: res.modelUsed,
        feature: 'summarize_note',
        prompt_tokens: res.promptTokens,
        completion_tokens: res.completionTokens,
        total_tokens: res.totalTokens,
        latency_ms: res.latencyMs,
      });
      return jsonResponse({ summary: res.text.trim() });
    }

    if (mode === 'suggest_subtasks') {
      const res = await runWithFallback(candidates, {
        systemPrompt: 'Return STRICT JSON: { "subtasks": string[] } with 3-5 concise, actionable subtasks.',
        userPrompt: `Task: ${body.title ?? ''}\nDescription: ${body.description ?? ''}`,
        jsonMode: true,
      });
      const parsed = safeParseJson<{ subtasks: string[] }>(res.text, { subtasks: [] });
      return jsonResponse({ subtasks: parsed.subtasks ?? [] });
    }

    if (mode === 'plan') {
      const planType = body.planType || 'daily';
      const sys = `You are Taskora AI Planner. Analyze open tasks, deadlines, priorities, and calendar events for today (${new Date().toISOString().slice(0, 10)}).
Return STRICT JSON:
{
  "summary": string,
  "deadline_coverage_pct": number,
  "workload_pct": number,
  "blocks": [
    { "time": "09:30", "end_time": "10:15", "duration_minutes": 45, "task_id": string|null, "title": string, "project": string, "tag": string, "tag_tone": "er"|"wn"|"ac"|"default", "new_due_date": "YYYY-MM-DD"|null }
  ]
}`;
      const res = await runWithFallback(candidates, {
        systemPrompt: sys,
        userPrompt: `Plan type: ${planType}\nProjects: ${JSON.stringify(contextData.projects)}\nTasks: ${JSON.stringify(contextData.tasks)}\nEvents: ${JSON.stringify(contextData.events)}`,
        jsonMode: true,
      });
      const parsed = safeParseJson(res.text, {
        summary: 'Generated balanced schedule around existing events.',
        deadline_coverage_pct: 95,
        workload_pct: 72,
        blocks: [],
      });

      await adminClient.from('ai_usage_logs').insert({
        user_id: user.id,
        provider_id: res.providerUsed,
        model_slug: res.modelUsed,
        feature: 'plan',
        prompt_tokens: res.promptTokens,
        completion_tokens: res.completionTokens,
        total_tokens: res.totalTokens,
        latency_ms: res.latencyMs,
      });

      return jsonResponse({ plan: parsed, providerUsed: res.providerUsed, modelUsed: res.modelUsed });
    }

    if (mode === 'chat') {
      const userMessage = String(body.message ?? '').trim();
      const conversationId = body.conversationId;
      const contextType = body.contextType || 'chat';
      if (!userMessage) return jsonResponse({ error: 'message is required' }, 400);

      const sys = `You are Taskora AI Assistant (${contextType} mode). Today is ${new Date().toISOString().slice(0, 10)}.
User action permissions: ${JSON.stringify(perms ?? {})}.
If the user asks to create, update, reschedule, prioritize, or organize tasks/projects/notes/events, DO NOT execute anything directly — instead return proposed actions in JSON!
Return STRICT JSON:
{
  "reply": string,
  "context_summary": string,
  "proposed_summary": string | null,
  "proposed_actions": [
    { "id": string, "action_type": "create_task"|"update_task"|"create_project"|"create_note"|"create_event", "target_type": "task"|"project"|"note"|"event", "target_id": string|null, "title": string, "before_label": string, "after_label": string, "payload": object }
  ]
}`;

      const res = await runWithFallback(candidates, {
        systemPrompt: sys,
        messages: body.history ?? [],
        userPrompt: `Context (${contextData.projects.length} projects, ${contextData.tasks.length} tasks):\nProjects: ${JSON.stringify(contextData.projects)}\nTasks: ${JSON.stringify(contextData.tasks)}\nNotes: ${JSON.stringify(contextData.notes)}\n\nUser request: ${userMessage}`,
        jsonMode: true,
      });

      const parsed = safeParseJson<{
        reply: string;
        context_summary?: string;
        proposed_summary?: string | null;
        proposed_actions?: unknown[];
      }>(res.text, { reply: res.text, proposed_actions: [] });

      let actionRequest = null;
      if (parsed.proposed_actions && parsed.proposed_actions.length > 0 && workspaceId && perms?.action_mode !== 'read_only') {
        const { data: reqRow } = await adminClient
          .from('ai_action_requests')
          .insert({
            user_id: user.id,
            workspace_id: workspaceId,
            conversation_id: conversationId || null,
            provider_id: res.providerUsed,
            title: `${res.providerUsed} wants to make ${parsed.proposed_actions.length} changes`,
            summary: parsed.proposed_summary || `${parsed.proposed_actions.length} proposed changes`,
            actions_json: parsed.proposed_actions,
            status: 'pending',
          })
          .select('*')
          .single();
        actionRequest = reqRow;
      }

      await adminClient.from('ai_usage_logs').insert({
        user_id: user.id,
        provider_id: res.providerUsed,
        model_slug: res.modelUsed,
        feature: 'chat',
        prompt_tokens: res.promptTokens,
        completion_tokens: res.completionTokens,
        total_tokens: res.totalTokens,
        latency_ms: res.latencyMs,
      });

      return jsonResponse({
        reply: parsed.reply,
        contextSummary: parsed.context_summary || `Read ${contextData.projects.length} projects, ${contextData.tasks.length} tasks`,
        actionRequest,
        tokensUsed: res.totalTokens,
        providerUsed: res.providerUsed,
        modelUsed: res.modelUsed,
      });
    }

    return jsonResponse({ error: 'Unsupported mode' }, 400);
  } catch (err) {
    const msg = err instanceof Error ? err.message : 'Unexpected error';
    if (msg === 'NO_PROVIDER_CONFIGURED') {
      return jsonResponse(
        {
          error: 'NO_PROVIDER_CONFIGURED',
          message: 'No AI API key is configured. Add a free Gemini, Groq, or OpenRouter key in AI Connections.',
        },
        422
      );
    }
    return jsonResponse({ error: msg }, msg === 'Unauthorized' ? 401 : 500);
  }
});

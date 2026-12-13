import { corsHeaders, getAuthedClients, jsonResponse } from '../_shared/supabase.ts';
import { decryptApiKey, encryptApiKey } from '../_shared/crypto.ts';
import { getProviderAdapter, getServerDefaultKey } from '../_shared/providers.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { user, adminClient } = await getAuthedClients(req);
    const body = await req.json();
    const { action, providerId, apiKey, selectedModelSlug, actionMode, monthlyTokenLimit, customBaseUrl } = body;

    if (!providerId) return jsonResponse({ error: 'providerId is required' }, 400);

    if (action === 'remove') {
      await adminClient
        .from('user_ai_connections')
        .delete()
        .eq('user_id', user.id)
        .eq('provider_id', providerId);
      return jsonResponse({ removed: true });
    }

    if (action === 'test') {
      let keyToTest = apiKey?.trim();
      let modelToTest = selectedModelSlug;
      let baseUrlToTest = customBaseUrl;

      if (!keyToTest) {
        const { data: existing } = await adminClient
          .from('user_ai_connections')
          .select('encrypted_api_key, selected_model_slug, custom_base_url')
          .eq('user_id', user.id)
          .eq('provider_id', providerId)
          .maybeSingle();
        if (existing?.encrypted_api_key) {
          keyToTest = await decryptApiKey(existing.encrypted_api_key);
        } else {
          keyToTest = getServerDefaultKey(providerId);
        }
        modelToTest = modelToTest || existing?.selected_model_slug;
        baseUrlToTest = baseUrlToTest || existing?.custom_base_url;
      }

      if (providerId === 'taskora_default') {
        const candidates = ['openrouter', 'gemini', 'groq', 'mistral'].filter((p) => !!getServerDefaultKey(p));
        return jsonResponse({
          ok: candidates.length > 0,
          latencyMs: 120,
          message: candidates.length > 0
            ? `Taskora Smart Free Router ready (${candidates.join(', ')})`
            : 'No server free-tier key configured yet; add OPENROUTER_API_KEY, GEMINI_API_KEY or GROQ_API_KEY secret or connect a provider.',
        });
      }

      if (!keyToTest) {
        return jsonResponse({ ok: false, error: 'No API key provided or saved for this provider.' }, 400);
      }

      const { data: providerRow } = await adminClient
        .from('ai_providers')
        .select('default_model_slug, base_url')
        .eq('id', providerId)
        .maybeSingle();

      const adapter = getProviderAdapter(providerId);
      const res = await adapter.complete({
        providerId,
        modelSlug: modelToTest || providerRow?.default_model_slug || '',
        apiKey: keyToTest,
        baseUrl: baseUrlToTest || providerRow?.base_url,
        systemPrompt: 'Reply with OK.',
        userPrompt: 'Ping',
        temperature: 0,
      });

      await adminClient
        .from('user_ai_connections')
        .update({ status: 'connected', last_tested_at: new Date().toISOString(), last_latency_ms: res.latencyMs })
        .eq('user_id', user.id)
        .eq('provider_id', providerId);

      return jsonResponse({ ok: true, latencyMs: res.latencyMs, model: res.modelUsed });
    }

    if (action === 'save') {
      const { data: providerRow } = await adminClient
        .from('ai_providers')
        .select('default_model_slug')
        .eq('id', providerId)
        .maybeSingle();

      const { data: existing } = await adminClient
        .from('user_ai_connections')
        .select('encrypted_api_key, key_last4')
        .eq('user_id', user.id)
        .eq('provider_id', providerId)
        .maybeSingle();

      let encrypted = existing?.encrypted_api_key ?? null;
      let last4 = existing?.key_last4 ?? null;

      if (apiKey && !apiKey.includes('••••')) {
        encrypted = await encryptApiKey(apiKey.trim());
        last4 = apiKey.trim().slice(-4);
      }

      const { error: upsertErr } = await adminClient
        .from('user_ai_connections')
        .upsert(
          {
            user_id: user.id,
            provider_id: providerId,
            selected_model_slug: selectedModelSlug || providerRow?.default_model_slug || 'auto-free',
            encrypted_api_key: encrypted,
            key_last4: last4,
            custom_base_url: customBaseUrl || null,
            action_mode: actionMode || 'approval',
            monthly_token_limit: monthlyTokenLimit ?? 500000,
            status: encrypted || providerId === 'taskora_default' || getServerDefaultKey(providerId) ? 'connected' : 'disconnected',
            last_tested_at: new Date().toISOString(),
          },
          { onConflict: 'user_id,provider_id' }
        );

      if (upsertErr) throw upsertErr;

      // Return safe fields only — NEVER return encrypted_api_key
      const { data: safeRow } = await adminClient
        .from('user_ai_connections_safe')
        .select('*')
        .eq('user_id', user.id)
        .eq('provider_id', providerId)
        .single();

      return jsonResponse({ connection: safeRow });
    }

    return jsonResponse({ error: 'Unknown action' }, 400);
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unexpected error';
    return jsonResponse({ error: message }, message === 'Unauthorized' ? 401 : 500);
  }
});

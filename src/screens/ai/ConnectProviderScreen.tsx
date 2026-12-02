import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { LockIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { ActionMode } from '../../types/taskora';

export const ConnectProviderScreen: React.FC = () => {
  const { providerId = 'gemini' } = useParams<{ providerId?: string }>();
  const navigate = useNavigate();
  const { aiProviders, aiModels, aiConnections, invokeEdgeFunction, refreshAll } = useWorkspace();
  const { showToast } = useToast();

  const provider = aiProviders.find((p) => p.id === providerId) || aiProviders[0];
  const existing = aiConnections.find((c) => c.provider_id === providerId);
  const providerModels = aiModels.filter((m) => m.provider_id === providerId);

  const [apiKey, setApiKey] = useState(existing?.key_last4 ? `••••${existing.key_last4}` : '');
  const [selectedModel, setSelectedModel] = useState(existing?.selected_model_slug || provider?.default_model_slug || '');
  const [customBaseUrl, setCustomBaseUrl] = useState(existing?.custom_base_url || provider?.base_url || '');
  const [actionMode, setActionMode] = useState<ActionMode>(existing?.action_mode || 'approval');
  const [monthlyLimit, setMonthlyLimit] = useState(existing?.monthly_token_limit || 500000);
  const [testState, setTestState] = useState<{ ok: boolean; label: string; sub: string } | null>(
    existing?.last_tested_at
      ? { ok: existing.status === 'connected', label: 'Connection test passed', sub: `Responded in ${((existing.last_latency_ms || 900) / 1000).toFixed(1)} s` }
      : null
  );
  const [testing, setTesting] = useState(false);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (existing) {
      setApiKey(existing.key_last4 ? `••••${existing.key_last4}` : '');
      setSelectedModel(existing.selected_model_slug || provider?.default_model_slug || '');
      setCustomBaseUrl(existing.custom_base_url || provider?.base_url || '');
      setActionMode(existing.action_mode || 'approval');
      setMonthlyLimit(existing.monthly_token_limit || 500000);
      if (existing.last_tested_at) {
        setTestState({
          ok: existing.status === 'connected',
          label: existing.status === 'connected' ? 'Connection test passed' : 'Connection issue',
          sub: `Responded in ${((existing.last_latency_ms || 900) / 1000).toFixed(1)} s`,
        });
      }
    } else if (provider) {
      setSelectedModel((prev) => prev || provider.default_model_slug);
      setCustomBaseUrl((prev) => prev || provider.base_url || '');
    }
  }, [existing?.id, provider?.id]);

  const handleTest = async () => {
    setTesting(true);
    const { data, error } = await invokeEdgeFunction<{ ok: boolean; latencyMs?: number; message?: string; error?: string }>('ai-connect', {
      action: 'test',
      providerId,
      apiKey: apiKey.includes('••••') ? undefined : apiKey,
      selectedModelSlug: selectedModel,
      customBaseUrl,
    });
    setTesting(false);
    if (error || !data?.ok) {
      const msg = error || data?.error || data?.message || 'Connection failed';
      setTestState({ ok: false, label: 'Connection check failed', sub: msg });
      showToast(msg, 'er');
    } else {
      setTestState({
        ok: true,
        label: 'Connection test passed',
        sub: data.message || `Responded in ${((data.latencyMs ?? 500) / 1000).toFixed(2)} s`,
      });
      showToast('Connection test passed', 'ok');
    }
  };

  const handleSave = async () => {
    if (providerId !== 'taskora_default' && !apiKey.trim() && !existing?.has_key) {
      showToast('Paste an API key first to connect this provider', 'er');
      return;
    }
    setSaving(true);
    const { error } = await invokeEdgeFunction('ai-connect', {
      action: 'save',
      providerId,
      apiKey,
      selectedModelSlug: selectedModel,
      actionMode,
      monthlyTokenLimit: monthlyLimit,
      customBaseUrl: providerId === 'custom' ? customBaseUrl : null,
    });
    setSaving(false);
    if (error) {
      showToast(error, 'er');
      return;
    }
    await refreshAll();
    showToast(`${provider?.name || providerId} saved securely`, 'ok');
    navigate('/ai/connections');
  };

  const handleRemove = async () => {
    await invokeEdgeFunction('ai-connect', { action: 'remove', providerId });
    await refreshAll();
    showToast('Provider disconnected', 'info');
    navigate('/ai/connections');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/ai/connections" />
        <h2>Connect {provider?.name || providerId}</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="card" style={{ padding: 14, background: 'var(--s2)', border: 0 }}>
          <div className="row" style={{ alignItems: 'flex-start' }}>
            <LockIcon className="ic ac" />
            <p className="sm" style={{ color: 'var(--tx)' }}>
              Your API key is encrypted with AES-GCM on Taskora's server. It is never shown in plain text after saving and never exposed to the browser.
            </p>
          </div>
        </div>

        {providerId !== 'taskora_default' && (
          <div>
            <span className="fl">API key</span>
            <div className="inp">
              <input
                type="password"
                placeholder="Paste your provider API key…"
                value={apiKey}
                onChange={(e) => setApiKey(e.target.value)}
                style={{ letterSpacing: apiKey ? '0.08em' : undefined }}
              />
            </div>
          </div>
        )}

        {providerId === 'custom' && (
          <div>
            <span className="fl">Base URL (OpenAI-compatible)</span>
            <div className="inp">
              <input
                placeholder="https://your-endpoint.example.com/v1"
                value={customBaseUrl}
                onChange={(e) => setCustomBaseUrl(e.target.value)}
              />
            </div>
          </div>
        )}

        <div>
          <span className="fl">Default model</span>
          <div className="inp">
            <select
              value={selectedModel}
              onChange={(e) => setSelectedModel(e.target.value)}
              style={{ background: 'transparent', border: 0, color: 'var(--tx)', width: '100%', fontWeight: 700 }}
            >
              {providerModels.map((m) => (
                <option key={m.id} value={m.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>
                  {m.name} {m.is_free_tier ? '(Free tier)' : ''}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div>
          <span className="fl">Action mode</span>
          <div className="seg">
            {(
              [
                ['read_only', 'Read only'],
                ['approval', 'Approval'],
                ['trusted', 'Trusted'],
              ] as const
            ).map(([k, l]) => (
              <button key={k} type="button" className={actionMode === k ? 'on' : ''} onClick={() => setActionMode(k)}>
                {l}
              </button>
            ))}
          </div>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="row">
            <i className="dot" style={{ background: testState?.ok === false ? 'var(--er)' : testState?.ok ? 'var(--ok)' : 'var(--mu)' }} />
            <div className="sp">
              <div className="b">{testState?.label || 'Not tested yet'}</div>
              <div className="sm mu">{testState?.sub || 'Run a live ping to verify key & model'}</div>
            </div>
            <button
              type="button"
              className="sm ac b"
              style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
              onClick={handleTest}
              disabled={testing}
            >
              {testing ? 'Testing…' : testState ? 'Test again' : 'Test now'}
            </button>
          </div>
        </div>

        <div className="row">
          <div className="sp">
            <div className="b">Monthly token limit</div>
            <div className="sm mu">Warn me at 80%</div>
          </div>
          <select
            value={monthlyLimit}
            onChange={(e) => setMonthlyLimit(Number(e.target.value))}
            className="b"
            style={{ background: 'var(--s2)', border: '1px solid var(--line)', borderRadius: 10, padding: '6px 10px', color: 'var(--tx)' }}
          >
            <option value={100000}>100k</option>
            <option value={500000}>500k</option>
            <option value={1000000}>1M</option>
            <option value={5000000}>5M</option>
          </select>
        </div>
      </div>

      <div className="dock">
        {existing && (
          <button type="button" className="btn er" style={{ padding: '0 16px' }} onClick={handleRemove}>
            Remove
          </button>
        )}
        <button type="button" className="btn sp" onClick={handleSave} disabled={saving}>
          {saving ? 'Saving…' : 'Save connection'}
        </button>
      </div>
    </AppShell>
  );
};

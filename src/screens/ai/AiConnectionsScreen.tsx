import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { GeminiStarIcon, LogoChecksIcon, PlusIcon, ProviderOrbIcon, SparkleIcon } from '../../components/Icons';
import { BackButton, Switch } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { supabase } from '../../lib/supabase';

export const AiConnectionsScreen: React.FC = () => {
  const { user } = useAuth();
  const { aiProviders, aiModels, aiConnections, aiPreferences, updateAIPreferences } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'providers' | 'models' | 'preferences' | 'usage'>('providers');
  const [usageLogs, setUsageLogs] = useState<Array<{ id: string; provider_id: string; model_slug: string; feature: string; total_tokens: number; latency_ms: number; created_at: string }>>([]);

  useEffect(() => {
    if (!supabase || !user) return;
    supabase
      .from('ai_usage_logs')
      .select('id, provider_id, model_slug, feature, total_tokens, latency_ms, created_at')
      .eq('user_id', user.id)
      .order('created_at', { ascending: false })
      .limit(40)
      .then(({ data }) => {
        if (data) setUsageLogs(data);
      });
  }, [user]);

  const connMap = new Map(aiConnections.map((c) => [c.provider_id, c]));
  const connectedProviders = aiProviders.filter((p) => p.id === 'taskora_default' || connMap.get(p.id)?.status === 'connected');
  const availableProviders = aiProviders.filter((p) => p.id !== 'taskora_default' && connMap.get(p.id)?.status !== 'connected');

  const tokensByProvider = new Map<string, number>();
  for (const log of usageLogs) {
    tokensByProvider.set(log.provider_id, (tokensByProvider.get(log.provider_id) ?? 0) + (log.total_tokens || 0));
  }

  const renderIcon = (id: string) => {
    if (id === 'gemini') return <GeminiStarIcon />;
    if (id === 'taskora_default') return <LogoChecksIcon className="ic" />;
    if (id === 'anthropic' || id === 'groq') return <SparkleIcon />;
    return <ProviderOrbIcon />;
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>AI connections</h2>
        <Link className="ib" to="/ai/connect" aria-label="Connect provider">
          <PlusIcon />
        </Link>
      </div>

      <div className="bd">
        <div className="chips">
          <button type="button" className={`chip ${tab === 'providers' ? 'on' : ''}`} onClick={() => setTab('providers')}>Providers</button>
          <button type="button" className={`chip ${tab === 'models' ? 'on' : ''}`} onClick={() => setTab('models')}>Models</button>
          <button type="button" className={`chip ${tab === 'preferences' ? 'on' : ''}`} onClick={() => setTab('preferences')}>Preferences</button>
          <Link className="chip" to="/ai/permissions">Permissions</Link>
          <button type="button" className={`chip ${tab === 'usage' ? 'on' : ''}`} onClick={() => setTab('usage')}>Usage</button>
        </div>

        {tab === 'providers' && (
          <>
            {connectedProviders.map((p) => {
              const conn = connMap.get(p.id);
              const isDefault = aiPreferences?.default_provider_id === p.id;
              const tokens = tokensByProvider.get(p.id) ?? 0;
              return (
                <Link key={p.id} className="card" to={`/ai/connect/${p.id}`}>
                  <div className="row">
                    <div
                      className="ico"
                      style={isDefault ? { background: 'var(--ac)', color: 'var(--onac)' } : undefined}
                    >
                      {renderIcon(p.id)}
                    </div>
                    <div className="sp">
                      <div className="b">{p.name}</div>
                      <div className="sm mu">
                        {isDefault ? 'Default · ' : ''}
                        {conn?.selected_model_slug || p.default_model_slug}
                      </div>
                    </div>
                    <span className="tag ok">{p.is_free_tier ? 'Free tier' : 'Connected'}</span>
                  </div>
                  <div className="row sm mu" style={{ marginTop: 12, gap: 16 }}>
                    <span>{conn?.key_last4 ? `Key ••••${conn.key_last4}` : p.is_built_in ? 'Built-in router' : 'Server key'}</span>
                    <span>{(tokens / 1000).toFixed(1)}k tokens this month</span>
                  </div>
                </Link>
              );
            })}

            <div className="lab" style={{ marginTop: 4 }}>Available</div>
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                {availableProviders.map((p) => (
                  <Link key={p.id} className="li" to={`/ai/connect/${p.id}`}>
                    <div className="sp">
                      <div className="b">{p.name}</div>
                      <div className="sm mu">{p.description}</div>
                    </div>
                    <span className={`tag ${p.is_free_tier ? 'ac' : ''}`}>
                      {p.is_free_tier ? 'Free · Connect' : 'Connect'}
                    </span>
                  </Link>
                ))}
              </div>
            </div>
          </>
        )}

        {tab === 'models' && (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {aiModels.map((m) => (
                <div
                  key={m.id}
                  className="li"
                  style={{ cursor: 'pointer' }}
                  onClick={async () => {
                    await updateAIPreferences({ default_provider_id: m.provider_id, default_model_slug: m.id });
                    showToast(`Default model set to ${m.name}`, 'ok');
                  }}
                >
                  <div className="sp">
                    <div className="b">{m.name}</div>
                    <div className="sm mu">
                      {m.provider_id} · {m.rpm_limit ? `${m.rpm_limit} RPM / ${m.rpd_limit} RPD` : 'BYOK'}
                    </div>
                  </div>
                  {m.is_free_tier && <span className="tag ok">Free tier</span>}
                  {aiPreferences?.default_model_slug === m.id && <span className="tag ac">Active</span>}
                </div>
              ))}
            </div>
          </div>
        )}

        {tab === 'preferences' && aiPreferences && (
          <div className="col" style={{ gap: 12 }}>
            <div className="card" style={{ padding: '4px 16px' }}>
              <div className="list">
                <div className="li">
                  <span className="sp b">Default provider</span>
                  <select
                    value={aiPreferences.default_provider_id}
                    onChange={(e) => updateAIPreferences({ default_provider_id: e.target.value })}
                    style={{ background: 'transparent', border: 0, color: 'var(--ac)', fontWeight: 700 }}
                  >
                    {aiProviders.map((p) => (
                      <option key={p.id} value={p.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{p.name}</option>
                    ))}
                  </select>
                </div>
                <div className="li">
                  <span className="sp b">Fallback provider</span>
                  <select
                    value={aiPreferences.fallback_provider_id || 'groq'}
                    onChange={(e) => updateAIPreferences({ fallback_provider_id: e.target.value })}
                    style={{ background: 'transparent', border: 0, color: 'var(--tx)', fontWeight: 700 }}
                  >
                    {aiProviders.filter((p) => p.is_free_tier).map((p) => (
                      <option key={p.id} value={p.id} style={{ background: 'var(--s1)', color: 'var(--tx)' }}>{p.name}</option>
                    ))}
                  </select>
                </div>
                <div className="li">
                  <div className="sp">
                    <div className="b">Auto-extract inbox captures</div>
                    <div className="sm mu">Automatically parse new text/voice captures</div>
                  </div>
                  <Switch
                    checked={aiPreferences.auto_extract_inbox}
                    onChange={(v) => updateAIPreferences({ auto_extract_inbox: v })}
                  />
                </div>
                <div className="li">
                  <div className="sp">
                    <div className="b">Keep AI action audit log</div>
                  </div>
                  <Switch
                    checked={aiPreferences.keep_action_log}
                    onChange={(v) => updateAIPreferences({ keep_action_log: v })}
                  />
                </div>
              </div>
            </div>
          </div>
        )}

        {tab === 'usage' && (
          <div className="col" style={{ gap: 12 }}>
            <div className="grid2">
              <div className="card" style={{ padding: 14 }}>
                <div className="lab">Total requests</div>
                <div className="big" style={{ marginTop: 6 }}>{usageLogs.length}</div>
              </div>
              <div className="card" style={{ padding: 14 }}>
                <div className="lab">Tokens used</div>
                <div className="big ac" style={{ marginTop: 6 }}>
                  {usageLogs.reduce((acc, l) => acc + (l.total_tokens || 0), 0).toLocaleString()}
                </div>
              </div>
            </div>
            <div className="card" style={{ padding: '4px 16px' }}>
              {usageLogs.length === 0 ? (
                <div className="li"><span className="sm mu">No AI usage recorded yet.</span></div>
              ) : (
                <div className="list">
                  {usageLogs.slice(0, 12).map((l) => (
                    <div key={l.id} className="li">
                      <div className="sp">
                        <div className="b">{l.provider_id} · {l.feature}</div>
                        <div className="sm mu">{l.model_slug} · {l.latency_ms} ms</div>
                      </div>
                      <span className="tag">{l.total_tokens} tok</span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        )}
      </div>
    </AppShell>
  );
};

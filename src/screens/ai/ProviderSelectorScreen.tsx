import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { GeminiStarIcon, LogoChecksIcon, PlusIcon, ProviderOrbIcon, SparkleIcon } from '../../components/Icons';
import { Checkbox } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const ProviderSelectorScreen: React.FC = () => {
  const navigate = useNavigate();
  const { aiProviders, aiConnections, aiPreferences, updateAIPreferences } = useWorkspace();
  const { showToast } = useToast();

  const activeId = aiPreferences?.default_provider_id || 'taskora_default';
  const connMap = new Map(aiConnections.map((c) => [c.provider_id, c]));

  const selectProvider = async (providerId: string, defaultModel: string) => {
    const conn = connMap.get(providerId);
    if (providerId !== 'taskora_default' && conn?.status !== 'connected') {
      navigate(`/ai/connect/${providerId}`);
      return;
    }
    await updateAIPreferences({
      default_provider_id: providerId,
      default_model_slug: conn?.selected_model_slug || defaultModel,
    });
    showToast(`Switched AI provider`, 'ok');
    navigate(-1);
  };

  const renderIcon = (id: string) => {
    if (id === 'gemini') return <GeminiStarIcon />;
    if (id === 'taskora_default') return <LogoChecksIcon className="ic" />;
    if (id === 'anthropic' || id === 'groq') return <SparkleIcon />;
    return <ProviderOrbIcon />;
  };

  return (
    <AppShell>
      <div className="top">
        <span className="chip" style={{ height: 44, background: 'var(--s2)', color: 'var(--tx)' }}>
          {aiProviders.find((p) => p.id === activeId)?.name || 'Taskora AI'}
        </span>
      </div>

      <div className="scrim" onClick={() => navigate(-1)} />
      <div className="sheet">
        <div className="grab" />
        <div className="sec">
          <span className="h2">Select your AI provider</span>
          <Link className="ac b sm" to="/ai/connections">
            Manage
          </Link>
        </div>
        <p className="sm mu" style={{ marginTop: -6 }}>
          Switching keeps your conversation history.
        </p>

        <div className="list">
          {aiProviders.map((p) => {
            const conn = connMap.get(p.id);
            const isBuiltIn = p.id === 'taskora_default';
            const isConnected = isBuiltIn || conn?.status === 'connected';
            const isSelected = activeId === p.id;
            return (
              <div
                key={p.id}
                className="li"
                style={{ cursor: 'pointer' }}
                onClick={() => selectProvider(p.id, p.default_model_slug)}
              >
                <div
                  className="ico"
                  style={isSelected ? { background: 'var(--ac)', color: 'var(--onac)' } : undefined}
                >
                  {isConnected ? renderIcon(p.id) : <PlusIcon />}
                </div>
                <div className="sp">
                  <div className={`b ${!isConnected ? 'mu' : ''}`}>{p.name}</div>
                  <div className="sm mu">
                    {isBuiltIn
                      ? 'Built in · Free-tier smart router'
                      : isConnected
                      ? `${conn?.selected_model_slug || p.default_model_slug} · ${conn?.action_mode || 'approval'}`
                      : p.is_free_tier
                      ? 'Free tier available · Not connected'
                      : 'Not connected'}
                  </div>
                </div>
                {isConnected ? (
                  <Checkbox checked={isSelected} round onToggle={() => selectProvider(p.id, p.default_model_slug)} />
                ) : (
                  <span className="tag">Connect</span>
                )}
              </div>
            );
          })}
        </div>
      </div>
    </AppShell>
  );
};

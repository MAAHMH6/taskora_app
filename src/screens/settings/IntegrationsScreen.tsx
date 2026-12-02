import React, { useState } from 'react';
import { AppShell } from '../../components/AppShell';
import { BackButton, BottomSheet } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

const CATALOG = [
  { key: 'google_calendar', code: 'G', name: 'Google Calendar', desc: 'Two-way sync', category: 'calendar' },
  { key: 'outlook', code: 'O', name: 'Outlook Calendar', desc: 'Microsoft calendar sync', category: 'calendar' },
  { key: 'google_drive', code: 'D', name: 'Google Drive', desc: 'Attach documents', category: 'storage' },
  { key: 'dropbox', code: 'Db', name: 'Dropbox', desc: 'File management', category: 'storage' },
  { key: 'slack', code: 'S', name: 'Slack', desc: 'Task and project alerts', category: 'automation' },
  { key: 'whatsapp', code: 'W', name: 'WhatsApp', desc: 'Shared links and alerts', category: 'automation' },
  { key: 'zapier', code: 'Z', name: 'Zapier', desc: 'External workflows', category: 'automation' },
  { key: 'n8n', code: 'n8', name: 'n8n', desc: 'Custom automation', category: 'api' },
];

export const IntegrationsScreen: React.FC = () => {
  const { integrations, toggleIntegration } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'all' | 'calendar' | 'storage' | 'automation' | 'api'>('all');
  const [configItem, setConfigItem] = useState<(typeof CATALOG)[0] | null>(null);
  const [webhookUrl, setWebhookUrl] = useState('');

  const statusMap = new Map(integrations.map((i) => [i.provider_key, i.status]));
  const integrationMap = new Map(integrations.map((i) => [i.provider_key, i]));

  const filtered = CATALOG.filter((item) => {
    if (tab === 'all') return true;
    return item.category === tab;
  });

  const openConfig = (item: (typeof CATALOG)[0]) => {
    const existing = integrationMap.get(item.key);
    const savedUrl = typeof existing?.config?.webhookUrl === 'string' ? existing.config.webhookUrl : '';
    setWebhookUrl(savedUrl);
    setConfigItem(item);
  };

  const handleToggle = async (item: (typeof CATALOG)[0]) => {
    await toggleIntegration(item.key, item.name, item.category, { webhookUrl: webhookUrl.trim() });
    const wasConnected = statusMap.get(item.key) === 'connected';
    showToast(wasConnected ? `Disconnected ${item.name}` : `Connected ${item.name}`, 'ok');
    setConfigItem(null);
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Integrations</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd">
        <div className="chips">
          {(
            [
              ['all', 'Connected apps'],
              ['calendar', 'Calendar'],
              ['storage', 'Storage'],
              ['automation', 'Automation'],
              ['api', 'API & webhooks'],
            ] as const
          ).map(([k, l]) => (
            <button key={k} type="button" className={`chip ${tab === k ? 'on' : ''}`} onClick={() => setTab(k)}>
              {l}
            </button>
          ))}
        </div>

        <div className="card" style={{ padding: '4px 16px' }}>
          <div className="list">
            {filtered.map((item) => {
              const connected = statusMap.get(item.key) === 'connected';
              return (
                <div key={item.key} className="li">
                  <div className="ico" style={{ fontWeight: 800 }}>{item.code}</div>
                  <div className="sp">
                    <div className="b">{item.name}</div>
                    <div className="sm mu">{item.desc}</div>
                  </div>
                  <button
                    type="button"
                    className={connected ? 'tag ok' : 'btn s dark'}
                    style={{ border: 0, cursor: 'pointer' }}
                    onClick={() => openConfig(item)}
                  >
                    {connected ? 'Connected' : 'Connect'}
                  </button>
                </div>
              );
            })}
          </div>
        </div>
      </div>

      <BottomSheet open={Boolean(configItem)} onClose={() => setConfigItem(null)} title={configItem?.name}>
        {configItem && (
          <div className="col" style={{ gap: 12 }}>
            <p className="sm mu">{configItem.desc}. Configure webhook or sync endpoint for {configItem.name}.</p>
            <div className="inp">
              <input
                placeholder="Webhook / Calendar ICS URL (optional)"
                value={webhookUrl}
                onChange={(e) => setWebhookUrl(e.target.value)}
              />
            </div>
            <button
              type="button"
              className={statusMap.get(configItem.key) === 'connected' ? 'btn er' : 'btn'}
              onClick={() => handleToggle(configItem)}
            >
              {statusMap.get(configItem.key) === 'connected' ? 'Disconnect' : `Connect ${configItem.name}`}
            </button>
          </div>
        )}
      </BottomSheet>
    </AppShell>
  );
};

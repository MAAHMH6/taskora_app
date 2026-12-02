import React, { useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ImageIcon, PlusIcon, SparkleIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { parseCaptureLocally } from '../../lib/aiFallback';
import type { ExtractedTaskDraft } from '../../types/taskora';

export const TextCaptureScreen: React.FC = () => {
  const navigate = useNavigate();
  const { activeWorkspace, aiProviders, aiPreferences, createAICapture, invokeEdgeFunction, uploadFile } = useWorkspace();
  const { showToast } = useToast();
  const fileRef = useRef<HTMLInputElement>(null);

  const [text, setText] = useState('');
  const [attachedId, setAttachedId] = useState<string | null>(null);
  const [attachedName, setAttachedName] = useState<string | null>(null);
  const [extracting, setExtracting] = useState(false);

  const activeProviderId = aiPreferences?.default_provider_id || 'taskora_default';
  const activeProviderName = aiProviders.find((p) => p.id === activeProviderId)?.name || 'Taskora AI';

  const handleFile = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const att = await uploadFile(file);
      if (att) {
        setAttachedId(att.id);
        setAttachedName(att.file_name);
        showToast(`Attached ${att.file_name}`, 'ok');
      }
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Upload failed', 'er');
    } finally {
      e.target.value = '';
    }
  };

  const handleExtract = async () => {
    if (!text.trim()) {
      showToast('Enter some text or notes to extract tasks from', 'er');
      return;
    }
    setExtracting(true);
    try {
      const { data, error } = await invokeEdgeFunction<{ tasks: Array<Partial<ExtractedTaskDraft>>; providerUsed?: string }>(
        'ai-gateway',
        {
          mode: 'extract',
          workspaceId: activeWorkspace?.id,
          providerId: activeProviderId,
          text: text.trim(),
        }
      );

      let drafts: ExtractedTaskDraft[];
      let providerUsed = activeProviderId;

      if (!error && data?.tasks && data.tasks.length > 0) {
        providerUsed = data.providerUsed || activeProviderId;
        drafts = data.tasks.map((t, i) => ({
          id: `ext-${Date.now()}-${i}`,
          selected: true,
          title: t.title || 'Extracted task',
          due_date: t.due_date ?? null,
          due_label: t.due_label || (t.due_date ? t.due_date : 'Flexible'),
          priority: t.priority || 'medium',
          project_name: t.project_name || 'Personal',
          subtasks: t.subtasks ?? [],
        }));
      } else {
        drafts = parseCaptureLocally(text.trim());
        showToast(error ? 'AI provider unavailable — parsed with smart local extractor' : 'Tasks extracted for review', 'info');
      }

      const capture = await createAICapture({
        capture_type: 'text',
        raw_text: text.trim(),
        attachment_id: attachedId,
        status: 'ready_to_review',
        extracted_items: drafts,
        provider_id: providerUsed,
      });

      navigate(capture ? `/inbox/review/${capture.id}` : '/inbox');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Extraction failed', 'er');
    } finally {
      setExtracting(false);
    }
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/inbox" close label="Close" />
        <h2>Capture</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd">
        <div className="seg">
          <Link className="on" to="/inbox/text">Text</Link>
          <Link to="/inbox/voice">Voice</Link>
        </div>

        <div className="inp ta" style={{ minHeight: 230 }}>
          <textarea
            rows={8}
            placeholder="Write or paste tasks, meeting notes, or reminders… e.g. I need to finish my website by Thursday, study Google Cloud tomorrow, and call three schools next week."
            value={text}
            onChange={(e) => setText(e.target.value)}
            style={{ fontSize: 17, lineHeight: 1.5, fontWeight: 500, resize: 'vertical' }}
          />
        </div>

        <input ref={fileRef} type="file" hidden onChange={handleFile} />
        <div className="row" style={{ flexWrap: 'wrap' }}>
          <button type="button" className="chip" onClick={() => fileRef.current?.click()}>
            <PlusIcon className="ic sm" />
            Add file
          </button>
          <button type="button" className="chip" onClick={() => fileRef.current?.click()}>
            <ImageIcon className="ic sm" />
            Photo
          </button>
          {attachedName && (
            <button
              type="button"
              className="tag ac"
              style={{ border: 0, cursor: 'pointer' }}
              onClick={() => {
                setAttachedId(null);
                setAttachedName(null);
              }}
            >
              {attachedName} ×
            </button>
          )}
        </div>

        <div className="card" style={{ background: 'var(--s2)', border: 0 }}>
          <div className="row">
            <SparkleIcon className="ic ac" />
            <p className="sm" style={{ color: 'var(--tx)' }}>
              AI will find separate tasks, dates, deadlines, projects and priorities. You review everything before it is saved.
            </p>
          </div>
        </div>

        <div className="row">
          <span className="sm mu">Extract using</span>
          <Link className="chip on" to="/ai/providers">
            {activeProviderName}
          </Link>
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleExtract} disabled={extracting}>
          <SparkleIcon />
          {extracting ? 'Extracting tasks…' : 'Extract with AI'}
        </button>
      </div>
    </AppShell>
  );
};

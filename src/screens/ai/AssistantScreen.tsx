import React, { useEffect, useRef, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import {
  ArrowUpIcon,
  ChevronDownIcon,
  ChevronRightIcon,
  ClockIcon,
  PlusIcon,
  ShieldIcon,
  SparkleIcon,
  TrashIcon,
} from '../../components/Icons';
import { BackButton, BottomSheet, formatShortDate } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { supabase } from '../../lib/supabase';
import type { AIActionRequest, AIConversation, AIMessage } from '../../types/taskora';

export const AssistantScreen: React.FC = () => {
  const [params] = useSearchParams();
  const taskIdParam = params.get('taskId');
  const { user } = useAuth();
  const {
    activeWorkspace,
    projects,
    tasks,
    aiProviders,
    aiPreferences,
    aiPermissions,
    aiConversations,
    aiActionRequests,
    invokeEdgeFunction,
    refreshAll,
  } = useWorkspace();
  const { showToast } = useToast();

  const [mode, setMode] = useState<'chat' | 'task' | 'project' | 'notes'>(taskIdParam ? 'task' : 'chat');
  const [activeConvId, setActiveConvId] = useState<string | null>(aiConversations[0]?.id ?? null);
  const [messages, setMessages] = useState<AIMessage[]>([]);
  const [input, setInput] = useState(() => {
    if (taskIdParam) {
      const t = tasks.find((x) => x.id === taskIdParam);
      return t ? `Help me break down and plan "${t.title}"` : '';
    }
    return '';
  });
  const [sending, setSending] = useState(false);
  const [historyOpen, setHistoryOpen] = useState(false);
  const bottomRef = useRef<HTMLDivElement>(null);

  const activeProviderId = aiPreferences?.default_provider_id || 'taskora_default';
  const activeProvider = aiProviders.find((p) => p.id === activeProviderId);

  useEffect(() => {
    if (!activeConvId && aiConversations.length > 0) {
      setActiveConvId(aiConversations[0].id);
    }
  }, [aiConversations, activeConvId]);

  useEffect(() => {
    if (taskIdParam && !input) {
      const t = tasks.find((x) => x.id === taskIdParam);
      if (t) setInput(`Help me break down and plan "${t.title}"`);
    }
  }, [taskIdParam, tasks]);

  useEffect(() => {
    if (!supabase || !activeConvId) {
      setMessages([]);
      return;
    }
    supabase
      .from('ai_messages')
      .select('*')
      .eq('conversation_id', activeConvId)
      .order('created_at', { ascending: true })
      .then(({ data }) => {
        if (data) setMessages(data as AIMessage[]);
      });
  }, [activeConvId]);

  useEffect(() => {
    bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages.length]);

  const startNewConversation = async (): Promise<string | null> => {
    if (!supabase || !user || !activeWorkspace) return null;
    const { data, error } = await supabase
      .from('ai_conversations')
      .insert({
        user_id: user.id,
        workspace_id: activeWorkspace.id,
        title: `${mode.toUpperCase()} · ${new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}`,
        context_type: mode,
        context_entity_id: taskIdParam || null,
        provider_id: activeProviderId,
        model_slug: aiPreferences?.default_model_slug || 'auto-free',
      })
      .select('*')
      .single();
    if (error || !data) return null;
    await refreshAll();
    setActiveConvId((data as AIConversation).id);
    return (data as AIConversation).id;
  };

  const deleteConversation = async (convId: string) => {
    if (!supabase) return;
    await supabase.from('ai_conversations').delete().eq('id', convId);
    if (activeConvId === convId) {
      setActiveConvId(null);
      setMessages([]);
    }
    await refreshAll();
    showToast('Conversation deleted', 'ok');
  };

  const handleSend = async (e?: React.FormEvent) => {
    e?.preventDefault();
    const text = input.trim();
    if (!text || sending || !supabase || !user || !activeWorkspace) return;

    setSending(true);
    setInput('');

    let convId = activeConvId;
    if (!convId) {
      convId = await startNewConversation();
    }
    if (!convId) {
      setSending(false);
      showToast('Could not start conversation', 'er');
      return;
    }

    const { data: userMsg } = await supabase
      .from('ai_messages')
      .insert({ conversation_id: convId, user_id: user.id, role: 'user', content: text })
      .select('*')
      .single();

    if (userMsg) setMessages((prev) => [...prev, userMsg as AIMessage]);

    const history = messages.slice(-8).map((m) => ({
      role: m.role === 'assistant' ? ('assistant' as const) : ('user' as const),
      content: m.content,
    }));

    const { data: aiRes, error } = await invokeEdgeFunction<{
      reply: string;
      contextSummary?: string;
      actionRequest?: AIActionRequest | null;
      tokensUsed?: number;
    }>('ai-gateway', {
      mode: 'chat',
      workspaceId: activeWorkspace.id,
      conversationId: convId,
      contextType: mode,
      providerId: activeProviderId,
      modelSlug: aiPreferences?.default_model_slug,
      message: text,
      history,
    });

    let assistantReply = aiRes?.reply;
    let contextSummary = aiRes?.contextSummary || `Read ${projects.length} projects, ${tasks.length} tasks`;
    let actionReqId = aiRes?.actionRequest?.id ?? null;

    if (error || !assistantReply) {
      assistantReply = error?.includes('NO_PROVIDER')
        ? 'No AI API key is configured yet. Open AI Connections (free-tier Gemini, Groq, or OpenRouter supported) to connect a provider and unlock live responses.'
        : `Workspace snapshot: ${projects.length} projects and ${tasks.filter((t) => !t.is_completed).length} open tasks. (${error || 'Connect an AI key in AI Connections for live reasoning.'})`;
    }

    const { data: aiMsg } = await supabase
      .from('ai_messages')
      .insert({
        conversation_id: convId,
        user_id: user.id,
        role: 'assistant',
        content: assistantReply,
        context_summary: contextSummary,
        action_request_id: actionReqId,
        tokens_used: aiRes?.tokensUsed ?? 0,
      })
      .select('*')
      .single();

    if (aiMsg) setMessages((prev) => [...prev, aiMsg as AIMessage]);
    if (aiRes?.actionRequest) await refreshAll();
    setSending(false);
  };

  const modeLabel =
    aiPermissions?.action_mode === 'read_only'
      ? 'Read only'
      : aiPermissions?.action_mode === 'trusted'
      ? 'Trusted mode'
      : 'Approval required';

  const requestMap = new Map(aiActionRequests.map((r) => [r.id, r]));

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/dashboard" />
        <Link className="chip" to="/ai/providers" style={{ background: 'var(--s2)', color: 'var(--tx)', height: 44, padding: '0 14px' }}>
          <span className="ico" style={{ width: 26, height: 26, borderRadius: 9, background: 'var(--ac)', color: 'var(--onac)' }}>
            <SparkleIcon className="ic sm" />
          </span>
          <span className="ell" style={{ maxWidth: 120 }}>{activeProvider?.name || 'Taskora AI'}</span>
          <ChevronDownIcon />
        </Link>
        <span className="sp" />
        <button type="button" className="ib" aria-label="History" onClick={() => setHistoryOpen(true)}>
          <ClockIcon />
        </button>
        <Link className="ib" to="/ai/permissions" aria-label="Permissions">
          <ShieldIcon />
        </Link>
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <div className="chips">
          <button type="button" className={`chip ${mode === 'chat' ? 'on' : ''}`} onClick={() => setMode('chat')}>Chat</button>
          <button type="button" className={`chip ${mode === 'task' ? 'on' : ''}`} onClick={() => setMode('task')}>Task commands</button>
          <button type="button" className={`chip ${mode === 'project' ? 'on' : ''}`} onClick={() => setMode('project')}>Project</button>
          <button type="button" className={`chip ${mode === 'notes' ? 'on' : ''}`} onClick={() => setMode('notes')}>Notes</button>
        </div>

        <div className="row" style={{ justifyContent: 'center' }}>
          <span className="tag ac">{modeLabel}</span>
          <span className="sm mu">
            {aiPermissions?.action_mode === 'read_only' ? 'AI cannot edit data' : 'Changes wait for your OK'}
          </span>
        </div>

        {messages.length === 0 ? (
          <div className="card" style={{ background: 'var(--s2)', border: 0 }}>
            <div className="row" style={{ marginBottom: 8 }}>
              <SparkleIcon className="ic ac" />
              <span className="b">Ask {activeProvider?.name || 'Taskora AI'} anything</span>
            </div>
            <p className="sm mu">
              Try: "Review my projects, prioritize overdue tasks, and suggest a plan for today."
            </p>
            <div className="chips" style={{ marginTop: 12 }}>
              <button
                type="button"
                className="chip"
                onClick={() => setInput('Review my open tasks and suggest which 3 I should finish today.')}
              >
                Prioritize today
              </button>
              <button
                type="button"
                className="chip"
                onClick={() => setInput('Create tasks to prepare my weekly project review.')}
              >
                Create tasks
              </button>
            </div>
          </div>
        ) : (
          messages.map((m) => {
            const req = m.action_request_id ? requestMap.get(m.action_request_id) : null;
            return (
              <React.Fragment key={m.id}>
                <div className={`msg ${m.role === 'user' ? 'me' : 'ai'}`}>
                  {m.role === 'assistant' && m.context_summary && (
                    <div className="row sm mu" style={{ marginBottom: 6 }}>
                      <SparkleIcon className="ic sm ac" />
                      <span>{m.context_summary}</span>
                    </div>
                  )}
                  {m.content}
                </div>
                {req && (
                  <Link
                    className="card"
                    to={`/ai/approve/${req.id}`}
                    style={{ borderColor: 'color-mix(in srgb, var(--ac) 50%, transparent)', padding: 14 }}
                  >
                    <div className="row">
                      <span className="tag ac">
                        {req.actions_json.length} proposed changes ({req.status})
                      </span>
                      <span className="sp" />
                      <ChevronRightIcon className="ic sm ac" />
                    </div>
                    <div className="sm" style={{ marginTop: 8, color: 'var(--tx)' }}>{req.summary}</div>
                    <div className="b ac sm" style={{ marginTop: 8 }}>
                      {req.status === 'pending' ? 'Review and approve' : 'View change log'}
                    </div>
                  </Link>
                )}
              </React.Fragment>
            );
          })
        )}
        {sending && (
          <div className="msg ai">
            <div className="ai-thinking-dots" aria-label="AI is thinking">
              <span />
              <span />
              <span />
            </div>
          </div>
        )}
        <div ref={bottomRef} />
      </div>

      <form className="dock" onSubmit={handleSend}>
        <div className="inp sp" style={{ minHeight: 48, borderRadius: 24 }}>
          <input
            type="text"
            placeholder={`Ask ${activeProvider?.name || 'AI'} to manage your work…`}
            value={input}
            onChange={(e) => setInput(e.target.value)}
          />
        </div>
        <button
          type="submit"
          className="ib"
          aria-label="Send"
          disabled={sending}
          style={{ width: 48, height: 48, borderRadius: '50%', background: 'var(--ac)', color: 'var(--onac)' }}
        >
          <ArrowUpIcon />
        </button>
      </form>

      <BottomSheet
        open={historyOpen}
        onClose={() => setHistoryOpen(false)}
        title="Conversation history"
        rightAction={
          <button
            type="button"
            className="btn s"
            onClick={async () => {
              await startNewConversation();
              setHistoryOpen(false);
            }}
          >
            <PlusIcon className="ic sm" />
            New chat
          </button>
        }
      >
        {aiConversations.length === 0 ? (
          <div className="sm mu">No conversations yet.</div>
        ) : (
          <div className="list">
            {aiConversations.map((c) => (
              <div key={c.id} className="li">
                <div
                  className="sp"
                  style={{ cursor: 'pointer' }}
                  onClick={() => {
                    setActiveConvId(c.id);
                    setHistoryOpen(false);
                  }}
                >
                  <div className="b">{c.title}</div>
                  <div className="sm mu">{c.provider_id} · {formatShortDate(c.updated_at)}</div>
                </div>
                <button
                  type="button"
                  className="ib"
                  style={{ width: 34, height: 34 }}
                  aria-label="Delete conversation"
                  onClick={() => deleteConversation(c.id)}
                >
                  <TrashIcon className="ic sm" />
                </button>
              </div>
            ))}
          </div>
        )}
      </BottomSheet>
    </AppShell>
  );
};

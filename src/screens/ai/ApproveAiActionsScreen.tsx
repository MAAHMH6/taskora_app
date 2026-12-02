import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { SparkleIcon, WarningIcon } from '../../components/Icons';
import { BackButton, Checkbox, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const ApproveAiActionsScreen: React.FC = () => {
  const { id } = useParams<{ id?: string }>();
  const navigate = useNavigate();
  const { aiActionRequests, invokeEdgeFunction, refreshAll } = useWorkspace();
  const { showToast } = useToast();

  const request = id
    ? aiActionRequests.find((r) => r.id === id)
    : aiActionRequests.find((r) => r.status === 'pending') ?? aiActionRequests[0];

  const actions = request?.actions_json ?? [];
  const [selectedIds, setSelectedIds] = useState<Set<string>>(() => new Set(actions.map((a) => a.id)));
  const [executing, setExecuting] = useState(false);

  useEffect(() => {
    setSelectedIds(new Set((request?.actions_json ?? []).map((a) => a.id)));
  }, [request?.id]);

  const grouped = useMemo(() => {
    const map = new Map<string, typeof actions>();
    for (const a of actions) {
      const list = map.get(a.action_type) ?? [];
      list.push(a);
      map.set(a.action_type, list);
    }
    return Array.from(map.entries());
  }, [actions]);

  const toggleItem = (actionId: string) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(actionId)) next.delete(actionId);
      else next.add(actionId);
      return next;
    });
  };

  const handleDecision = async (decision: 'approve' | 'reject') => {
    if (!request) return;
    setExecuting(true);
    const { data, error } = await invokeEdgeFunction<{ executedCount: number; status: string }>('ai-execute-action', {
      requestId: request.id,
      decision,
      selectedActionIds: Array.from(selectedIds),
    });
    setExecuting(false);

    if (error) {
      showToast(error, 'er');
      return;
    }
    await refreshAll();
    if (decision === 'reject') {
      showToast('Proposed changes rejected', 'info');
      navigate('/assistant');
    } else {
      showToast(`Applied ${data?.executedCount ?? selectedIds.size} changes`, 'ok');
      navigate('/tasks');
    }
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/assistant" />
        <h2>Review changes</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 12 }}>
        {!request ? (
          <EmptyState title="No pending AI actions" subtitle="When AI proposes edits, reschedules, or new tasks, they appear here for approval." />
        ) : (
          <>
            <div className="card" style={{ padding: 14 }}>
              <div className="row">
                <div className="ico" style={{ background: 'var(--ac)', color: 'var(--onac)' }}>
                  <SparkleIcon />
                </div>
                <div className="sp">
                  <div className="b">{request.title}</div>
                  <div className="sm mu">Validated against your permissions · {request.status}</div>
                </div>
              </div>
            </div>

            {grouped.map(([groupType, groupItems]) => (
              <React.Fragment key={groupType}>
                <div className="lab">{groupType.replace('_', ' ')} · {groupItems.length}</div>
                <div className="card" style={{ padding: '4px 14px' }}>
                  <div className="list">
                    {groupItems.map((act) => (
                      <div key={act.id} className="li">
                        <Checkbox checked={selectedIds.has(act.id)} onToggle={() => toggleItem(act.id)} />
                        <div className="sp">
                          <div className="b ell">{act.title}</div>
                          {(act.before_label || act.after_label) && (
                            <div className="sm">
                              {act.before_label && (
                                <span className="er" style={{ textDecoration: 'line-through' }}>
                                  {act.before_label}
                                </span>
                              )}
                              {act.before_label && act.after_label && ' → '}
                              {act.after_label && <span className="ok b">{act.after_label}</span>}
                            </div>
                          )}
                        </div>
                        <span className="tag">{act.action_type}</span>
                      </div>
                    ))}
                  </div>
                </div>
              </React.Fragment>
            ))}

            <div className="card" style={{ padding: '12px 14px', background: 'var(--s2)', border: 0 }}>
              <div className="row">
                <WarningIcon className="ic sm wn" />
                <p className="sm" style={{ color: 'var(--tx)' }}>
                  No deletions executed without explicit permission. Every action is recorded in the AI audit log.
                </p>
              </div>
            </div>
          </>
        )}
      </div>

      {request && request.status === 'pending' && (
        <div className="dock">
          <button type="button" className="btn dark" onClick={() => handleDecision('reject')} disabled={executing}>
            Reject
          </button>
          <button type="button" className="btn sp" onClick={() => handleDecision('approve')} disabled={executing || selectedIds.size === 0}>
            {executing ? 'Applying…' : `Approve ${selectedIds.size} changes`}
          </button>
        </div>
      )}
    </AppShell>
  );
};

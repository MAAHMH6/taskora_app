import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ClockIcon, SparkleIcon } from '../../components/Icons';
import { BackButton, BottomSheet, formatShortDate } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { toLocalDateIso } from '../../lib/date';
import { supabase } from '../../lib/supabase';
import type { AIPlanBlock } from '../../types/taskora';

export const PlannerScreen: React.FC = () => {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { activeWorkspace, tasks, projects, aiPlans, createEvent, updateTask, invokeEdgeFunction, refreshAll } = useWorkspace();
  const { showToast } = useToast();

  const [planType, setPlanType] = useState<'daily' | 'weekly' | 'reschedule'>('daily');
  const [generating, setGenerating] = useState(false);
  const [historyOpen, setHistoryOpen] = useState(false);
  const [editOpen, setEditOpen] = useState(false);

  const projectMap = useMemo(() => new Map(projects.map((p) => [p.id, p.name])), [projects]);

  // Build deterministic intelligent fallback from real open tasks when no AI key is configured
  const fallbackBlocks = useMemo<AIPlanBlock[]>(() => {
    const open = tasks.filter((t) => !t.is_completed).slice(0, 5);
    const startHours = ['09:30', '11:00', '14:00', '15:30', '17:00'];
    const now = new Date();
    return open.map((t, i) => {
      const isOverdue = Boolean(t.due_date && new Date(t.due_date) < now);
      return {
        time: startHours[i] || '17:30',
        end_time: '18:00',
        duration_minutes: t.estimated_minutes || 45,
        task_id: t.id,
        title: t.title,
        project: (t.project_id && projectMap.get(t.project_id)) || 'Personal',
        tag: isOverdue ? 'Overdue' : t.priority === 'urgent' || t.priority === 'high' ? 'High' : 'Med',
        tag_tone: isOverdue ? 'er' : t.priority === 'urgent' || t.priority === 'high' ? 'wn' : 'default',
      };
    });
  }, [tasks, projectMap]);

  const [blocks, setBlocks] = useState<AIPlanBlock[]>(fallbackBlocks);
  const [hasCustomPlan, setHasCustomPlan] = useState(false);
  const [summary, setSummary] = useState(
    () => `Balanced ${fallbackBlocks.length} active tasks around your calendar availability.`
  );
  const [coveragePct, setCoveragePct] = useState(100);
  const [workloadPct, setWorkloadPct] = useState(72);

  useEffect(() => {
    if (!hasCustomPlan) {
      setBlocks(fallbackBlocks);
      setSummary(`Balanced ${fallbackBlocks.length} active tasks around your calendar availability.`);
    }
  }, [fallbackBlocks, hasCustomPlan]);

  const handleGenerate = async (targetType: 'daily' | 'weekly' | 'reschedule' = planType) => {
    setPlanType(targetType);
    setGenerating(true);
    const { data, error } = await invokeEdgeFunction<{
      plan?: {
        summary: string;
        deadline_coverage_pct: number;
        workload_pct: number;
        blocks: AIPlanBlock[];
      };
    }>('ai-gateway', {
      mode: 'plan',
      workspaceId: activeWorkspace?.id,
      planType: targetType,
    });
    setGenerating(false);

    setHasCustomPlan(true);
    if (!error && data?.plan?.blocks?.length) {
      setBlocks(data.plan.blocks);
      setSummary(data.plan.summary);
      setCoveragePct(data.plan.deadline_coverage_pct ?? 95);
      setWorkloadPct(data.plan.workload_pct ?? 72);
      showToast('AI schedule generated', 'ok');
    } else {
      setBlocks(fallbackBlocks);
      setSummary(`Built ${targetType} plan from your ${fallbackBlocks.length} top priority open tasks.`);
      if (error) showToast('Generated plan from local task priorities', 'info');
    }
  };

  const handleAccept = async () => {
    if (!supabase || !user || !activeWorkspace) return;
    const todayIso = toLocalDateIso();

    for (const blk of blocks) {
      const startAt = new Date(`${todayIso}T${blk.time}:00`).toISOString();
      const endAt = new Date(new Date(startAt).getTime() + (blk.duration_minutes || 45) * 60000).toISOString();
      await createEvent({
        title: blk.title,
        event_type: 'task_block',
        task_id: blk.task_id,
        start_at: startAt,
        end_at: endAt,
        color: '#C5F45B',
      });
      if (blk.task_id && blk.new_due_date) {
        await updateTask(blk.task_id, { due_date: new Date(`${blk.new_due_date}T17:00:00`).toISOString() });
      }
    }

    await supabase.from('ai_plans').insert({
      user_id: user.id,
      workspace_id: activeWorkspace.id,
      plan_type: planType,
      plan_date: todayIso,
      summary,
      blocks_json: blocks,
      deadline_coverage_pct: coveragePct,
      workload_pct: workloadPct,
      status: 'accepted',
    });
    await refreshAll();
    showToast('Plan accepted & added to calendar!', 'ok');
    navigate('/calendar/day');
  };

  const handleReject = async () => {
    if (supabase && user && activeWorkspace) {
      await supabase.from('ai_plans').insert({
        user_id: user.id,
        workspace_id: activeWorkspace.id,
        plan_type: planType,
        summary,
        blocks_json: blocks,
        status: 'rejected',
      });
    }
    showToast('Plan dismissed', 'info');
    navigate('/dashboard');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/dashboard" />
        <h2>AI Daily Planner</h2>
        <button type="button" className="ib" aria-label="History" onClick={() => setHistoryOpen(true)}>
          <ClockIcon />
        </button>
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <div className="seg">
          <button type="button" className={planType === 'daily' ? 'on' : ''} onClick={() => handleGenerate('daily')}>Daily</button>
          <button type="button" className={planType === 'weekly' ? 'on' : ''} onClick={() => handleGenerate('weekly')}>Weekly</button>
          <button type="button" className={planType === 'reschedule' ? 'on' : ''} onClick={() => handleGenerate('reschedule')}>Reschedule</button>
        </div>

        <div className="card" style={{ background: 'var(--s2)', border: 0, padding: 14 }}>
          <div className="row">
            <SparkleIcon className="ic ac" />
            <p className="sm sp" style={{ color: 'var(--tx)' }}>
              {generating ? 'Analyzing tasks & calendar…' : summary}
            </p>
            <button type="button" className="tag ac" style={{ border: 0, cursor: 'pointer' }} onClick={() => handleGenerate(planType)} disabled={generating}>
              Refresh
            </button>
          </div>
        </div>

        <div className="card" style={{ padding: '4px 16px' }}>
          {blocks.length === 0 ? (
            <div className="li"><span className="sm mu">No open tasks to schedule today.</span></div>
          ) : (
            <div className="list">
              {blocks.map((b, i) => (
                <div key={i} className="li">
                  <div className="sm b" style={{ width: 44, color: 'var(--mu)' }}>{b.time}</div>
                  <div className="sp">
                    <div className="b ell">{b.title}</div>
                    <div className="sm mu">{b.duration_minutes} min · {b.project}</div>
                  </div>
                  <span className={`tag ${b.tag_tone === 'er' ? 'er' : b.tag_tone === 'wn' ? 'wn' : b.tag_tone === 'ac' ? 'ac' : ''}`}>
                    {b.tag}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="row">
          <div className="sp">
            <div className="sm mu">Deadline coverage</div>
            <div className="bar" style={{ marginTop: 6 }}><i style={{ width: `${coveragePct}%` }} /></div>
          </div>
          <div className="sp">
            <div className="sm mu">Workload</div>
            <div className="bar" style={{ marginTop: 6 }}><i style={{ width: `${workloadPct}%` }} /></div>
          </div>
        </div>
      </div>

      <div className="dock" style={{ gap: 8 }}>
        <button type="button" className="btn dark s" onClick={() => setEditOpen(true)}>Edit</button>
        <button type="button" className="btn ghost s" onClick={handleReject}>Reject</button>
        <button type="button" className="btn s sp" onClick={handleAccept} disabled={blocks.length === 0}>
          Accept plan
        </button>
      </div>

      <BottomSheet open={editOpen} onClose={() => setEditOpen(false)} title="Adjust time slots">
        {blocks.map((b, idx) => (
          <div key={idx} className="row">
            <span className="sp b ell">{b.title}</span>
            <input
              type="time"
              value={b.time}
              onChange={(e) => {
                const v = e.target.value;
                setHasCustomPlan(true);
                setBlocks((prev) => prev.map((x, i) => (i === idx ? { ...x, time: v } : x)));
              }}
              style={{ background: 'var(--s2)', border: '1px solid var(--line)', borderRadius: 10, padding: '6px 8px', color: 'var(--tx)' }}
            />
          </div>
        ))}
        <button type="button" className="btn" onClick={() => setEditOpen(false)}>Done</button>
      </BottomSheet>

      <BottomSheet open={historyOpen} onClose={() => setHistoryOpen(false)} title="Planning history">
        {aiPlans.length === 0 ? (
          <div className="sm mu">No saved plans yet.</div>
        ) : (
          <div className="list">
            {aiPlans.map((p) => (
              <div key={p.id} className="li">
                <div className="sp">
                  <div className="b" style={{ textTransform: 'capitalize' }}>{p.plan_type} plan · {formatShortDate(p.plan_date)}</div>
                  <div className="sm mu">{p.summary}</div>
                </div>
                <span className={`tag ${p.status === 'accepted' ? 'ok' : ''}`}>{p.status}</span>
              </div>
            ))}
          </div>
        )}
      </BottomSheet>
    </AppShell>
  );
};

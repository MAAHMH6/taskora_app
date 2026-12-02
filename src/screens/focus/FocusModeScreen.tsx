import React, { useEffect, useRef, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ChartIcon, CheckIcon, PauseIcon, PlayIcon, ResetIcon } from '../../components/Icons';
import { BackButton, BottomSheet } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { playUiSound } from '../../lib/sound';

export const FocusModeScreen: React.FC = () => {
  const [params] = useSearchParams();
  const navigate = useNavigate();
  const { tasks, saveFocusSession } = useWorkspace();
  const { showToast } = useToast();

  const openTasks = tasks.filter((t) => !t.is_completed);
  const taskIdParam = params.get('taskId');
  const initialTaskId = taskIdParam || openTasks[0]?.id || null;

  const [mode, setMode] = useState<'pomodoro' | 'custom' | 'stopwatch'>('pomodoro');
  const [taskId, setTaskId] = useState<string | null>(initialTaskId);
  const [presetMinutes, setPresetMinutes] = useState(25);
  const [secondsLeft, setSecondsLeft] = useState(25 * 60);
  const [elapsedSeconds, setElapsedSeconds] = useState(0);
  const [running, setRunning] = useState(false);
  const [sessionIndex, setSessionIndex] = useState(1);
  const [taskPickerOpen, setTaskPickerOpen] = useState(false);

  const startedAtRef = useRef<string>(new Date().toISOString());
  const selectedTask = tasks.find((t) => t.id === taskId);

  useEffect(() => {
    if (taskIdParam) {
      setTaskId(taskIdParam);
    } else if (!taskId && openTasks.length > 0) {
      setTaskId(openTasks[0].id);
    }
  }, [taskIdParam, openTasks.length]);

  useEffect(() => {
    if (!running) return;
    const timer = window.setInterval(() => {
      setElapsedSeconds((e) => e + 1);
      if (mode !== 'stopwatch') {
        setSecondsLeft((prev) => {
          if (prev <= 1) {
            setRunning(false);
            playUiSound('focus_done');
            showToast('Focus session completed!', 'ok');
            return 0;
          }
          return prev - 1;
        });
      }
    }, 1000);
    return () => clearInterval(timer);
  }, [running, mode, showToast]);

  const switchMode = (nextMode: 'pomodoro' | 'custom' | 'stopwatch') => {
    setRunning(false);
    setMode(nextMode);
    setElapsedSeconds(0);
    if (nextMode === 'pomodoro') {
      setPresetMinutes(25);
      setSecondsLeft(25 * 60);
    } else if (nextMode === 'custom') {
      setPresetMinutes(45);
      setSecondsLeft(45 * 60);
    } else {
      setSecondsLeft(0);
    }
  };

  const applyPreset = (mins: number) => {
    setRunning(false);
    setPresetMinutes(mins);
    setSecondsLeft(mins * 60);
    setElapsedSeconds(0);
  };

  const handleReset = () => {
    setRunning(false);
    setElapsedSeconds(0);
    setSecondsLeft(mode === 'stopwatch' ? 0 : presetMinutes * 60);
    startedAtRef.current = new Date().toISOString();
  };

  const handleFinish = async () => {
    setRunning(false);
    const actualMins = Math.max(1, Math.round(elapsedSeconds / 60));
    try {
      await saveFocusSession({
        task_id: taskId,
        task_title: selectedTask?.title || 'Deep Focus',
        mode,
        planned_minutes: mode === 'stopwatch' ? actualMins : presetMinutes,
        actual_minutes: actualMins,
        completed_sessions: sessionIndex,
        target_sessions: 4,
        started_at: startedAtRef.current,
        ended_at: new Date().toISOString(),
        status: 'completed',
      });
      setSessionIndex((s) => (s >= 4 ? 1 : s + 1));
      playUiSound('focus_done');
      showToast(`Logged ${actualMins} min focus session`, 'ok');
      navigate('/focus/history');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Failed to save session', 'er');
    }
  };

  const displaySeconds = mode === 'stopwatch' ? elapsedSeconds : secondsLeft;
  const mm = String(Math.floor(displaySeconds / 60)).padStart(2, '0');
  const ss = String(displaySeconds % 60).padStart(2, '0');
  const totalSec = presetMinutes * 60;
  const progressPct =
    mode === 'stopwatch'
      ? Math.min(100, Math.round(((elapsedSeconds % 3600) / 3600) * 100))
      : Math.round(((totalSec - secondsLeft) / Math.max(totalSec, 1)) * 100);

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/dashboard" close label="Close" />
        <h2>Focus mode</h2>
        <Link className="ib" to="/focus/history" aria-label="History">
          <ChartIcon />
        </Link>
      </div>

      <div className="bd" style={{ alignItems: 'center', gap: 20 }}>
        <div className="seg" style={{ alignSelf: 'stretch' }}>
          <button type="button" className={mode === 'pomodoro' ? 'on' : ''} onClick={() => switchMode('pomodoro')}>Pomodoro</button>
          <button type="button" className={mode === 'custom' ? 'on' : ''} onClick={() => switchMode('custom')}>Custom</button>
          <button type="button" className={mode === 'stopwatch' ? 'on' : ''} onClick={() => switchMode('stopwatch')}>Stopwatch</button>
        </div>

        <div
          className="card"
          style={{ alignSelf: 'stretch', padding: '12px 14px', cursor: 'pointer' }}
          onClick={() => setTaskPickerOpen(true)}
        >
          <div className="row">
            <i className="dot" />
            <div className="sp">
              <div className="sm mu">Linked task</div>
              <div className="b ell">{selectedTask?.title || 'Deep Focus (no task)'}</div>
            </div>
            <span className="sm ac b">Change</span>
          </div>
        </div>

        <div className="ring" style={{ '--p': progressPct, width: 250, height: 250, marginTop: 6 } as React.CSSProperties}>
          <i style={{ width: 218, height: 218, background: 'var(--bg)', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
            <span style={{ fontSize: 58, fontWeight: 800, letterSpacing: '-0.03em', lineHeight: 1 }}>
              {mm}:{ss}
            </span>
            <span className="sm mu b" style={{ marginTop: 6 }}>
              {mode === 'stopwatch' ? 'Stopwatch active' : `Session ${sessionIndex} of 4`}
            </span>
          </i>
        </div>

        {mode !== 'stopwatch' && (
          <div className="row" style={{ gap: 8, flexWrap: 'wrap', justifyContent: 'center' }}>
            {[
              { label: 'Focus 25', mins: 25 },
              { label: 'Short break 5', mins: 5 },
              { label: 'Long break 15', mins: 15 },
              ...(mode === 'custom' ? [{ label: 'Deep 45', mins: 45 }] : []),
            ].map((p) => (
              <button
                key={p.label}
                type="button"
                className={`tag ${presetMinutes === p.mins ? 'ac' : ''}`}
                style={{ border: 0, cursor: 'pointer', padding: '6px 12px' }}
                onClick={() => applyPreset(p.mins)}
              >
                {p.label}
              </button>
            ))}
          </div>
        )}
      </div>

      <div className="dock" style={{ justifyContent: 'center', gap: 16 }}>
        <button
          type="button"
          className="ib"
          aria-label="Reset"
          style={{ width: 56, height: 56, borderRadius: '50%' }}
          onClick={handleReset}
        >
          <ResetIcon />
        </button>
        <button
          type="button"
          className="ib"
          aria-label={running ? 'Pause' : 'Start'}
          style={{ width: 76, height: 76, borderRadius: '50%', background: 'var(--ac)', color: 'var(--onac)' }}
          onClick={() => {
            if (!running && elapsedSeconds === 0) startedAtRef.current = new Date().toISOString();
            setRunning((r) => !r);
          }}
        >
          {running ? <PauseIcon className="ic lg" /> : <PlayIcon className="ic lg" />}
        </button>
        <button
          type="button"
          className="ib"
          aria-label="Finish"
          style={{ width: 56, height: 56, borderRadius: '50%' }}
          onClick={handleFinish}
        >
          <CheckIcon className="ic" />
        </button>
      </div>

      <BottomSheet open={taskPickerOpen} onClose={() => setTaskPickerOpen(false)} title="Link task to focus session">
        <div className="list">
          <div className="li" style={{ cursor: 'pointer' }} onClick={() => { setTaskId(null); setTaskPickerOpen(false); }}>
            <span className="b sp">Deep Focus (no specific task)</span>
          </div>
          {openTasks.map((t) => (
            <div key={t.id} className="li" style={{ cursor: 'pointer' }} onClick={() => { setTaskId(t.id); setTaskPickerOpen(false); }}>
              <span className="b sp ell">{t.title}</span>
              <span className="sm mu">{t.estimated_minutes}m</span>
            </div>
          ))}
        </div>
      </BottomSheet>
    </AppShell>
  );
};

import React, { useEffect, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { MicIcon, PauseIcon, PlayIcon } from '../../components/Icons';
import { BackButton } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import { parseCaptureLocally } from '../../lib/aiFallback';
import type { ExtractedTaskDraft } from '../../types/taskora';

export const VoiceCaptureScreen: React.FC = () => {
  const navigate = useNavigate();
  const { activeWorkspace, aiPreferences, createAICapture, invokeEdgeFunction } = useWorkspace();
  const { showToast } = useToast();

  const [recording, setRecording] = useState(false);
  const [seconds, setSeconds] = useState(0);
  const [transcript, setTranscript] = useState('');
  const [processing, setProcessing] = useState(false);

  const timerRef = useRef<number | null>(null);
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const audioChunksRef = useRef<Blob[]>([]);
  const recognitionRef = useRef<{ stop: () => void } | null>(null);

  useEffect(() => {
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
      try {
        recognitionRef.current?.stop();
      } catch {
        // ignore if already stopped
      }
      if (mediaRecorderRef.current) {
        if (mediaRecorderRef.current.state === 'recording') {
          mediaRecorderRef.current.stop();
        }
        mediaRecorderRef.current.stream?.getTracks().forEach((t) => t.stop());
      }
    };
  }, []);

  const startRecording = async () => {
    setRecording(true);
    timerRef.current = window.setInterval(() => setSeconds((s) => s + 1), 1000);

    // Web Speech API live transcription when available
    const SpeechRec = (window as unknown as { SpeechRecognition?: new () => unknown; webkitSpeechRecognition?: new () => unknown }).SpeechRecognition ||
      (window as unknown as { webkitSpeechRecognition?: new () => unknown }).webkitSpeechRecognition;

    if (SpeechRec) {
      try {
        const rec = new SpeechRec() as {
          continuous: boolean;
          interimResults: boolean;
          lang: string;
          onresult: (ev: { results: ArrayLike<{ 0: { transcript: string } }> }) => void;
          start: () => void;
          stop: () => void;
        };
        rec.continuous = true;
        rec.interimResults = true;
        rec.lang = 'en-US';
        rec.onresult = (ev) => {
          const text = Array.from(ev.results)
            .map((r) => r[0].transcript)
            .join(' ');
          setTranscript(text);
        };
        rec.start();
        recognitionRef.current = rec;
      } catch {
        // fallback to audio recorder or manual edit
      }
    }

    if (navigator.mediaDevices?.getUserMedia) {
      try {
        const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
        const mr = new MediaRecorder(stream);
        audioChunksRef.current = [];
        mr.ondataavailable = (e) => {
          if (e.data.size > 0) audioChunksRef.current.push(e.data);
        };
        mr.start();
        mediaRecorderRef.current = mr;
      } catch {
        showToast('Microphone permission unavailable — you can still type in the transcript box', 'info');
      }
    }
  };

  const pauseRecording = () => {
    setRecording(false);
    if (timerRef.current) {
      clearInterval(timerRef.current);
      timerRef.current = null;
    }
    recognitionRef.current?.stop();
    if (mediaRecorderRef.current && mediaRecorderRef.current.state === 'recording') {
      mediaRecorderRef.current.stop();
      mediaRecorderRef.current.stream.getTracks().forEach((t) => t.stop());
    }
  };

  const handleStopAndExtract = async () => {
    pauseRecording();
    let finalTranscript = transcript.trim();

    if (!finalTranscript && audioChunksRef.current.length > 0) {
      setProcessing(true);
      const blob = new Blob(audioChunksRef.current, { type: 'audio/webm' });
      const base64 = await new Promise<string>((resolve) => {
        const reader = new FileReader();
        reader.onloadend = () => {
          const result = String(reader.result || '');
          resolve(result.includes(',') ? result.split(',')[1] : '');
        };
        reader.readAsDataURL(blob);
      });
      if (base64) {
        const { data: tData, error: tErr } = await invokeEdgeFunction<{ transcript: string }>('ai-gateway', {
          mode: 'transcribe',
          audioBase64: base64,
          mimeType: 'audio/webm',
        });
        if (tErr) {
          showToast(tErr, 'er');
        } else if (tData?.transcript) {
          finalTranscript = tData.transcript;
        }
      }
    }

    if (!finalTranscript) {
      setProcessing(false);
      showToast('Record audio or type a transcript first', 'er');
      return;
    }

    setProcessing(true);
    try {
      const providerId = aiPreferences?.default_provider_id || 'taskora_default';
      const { data, error } = await invokeEdgeFunction<{ tasks: Array<Partial<ExtractedTaskDraft>>; providerUsed?: string }>(
        'ai-gateway',
        {
          mode: 'extract',
          workspaceId: activeWorkspace?.id,
          providerId,
          text: finalTranscript,
        }
      );

      const drafts: ExtractedTaskDraft[] =
        !error && data?.tasks?.length
          ? data.tasks.map((t, i) => ({
              id: `v-${Date.now()}-${i}`,
              selected: true,
              title: t.title || 'Voice task',
              due_date: t.due_date ?? null,
              due_label: t.due_label || 'Flexible',
              priority: t.priority || 'medium',
              project_name: t.project_name || 'Personal',
              subtasks: t.subtasks ?? [],
            }))
          : parseCaptureLocally(finalTranscript);

      const cap = await createAICapture({
        capture_type: 'voice',
        raw_text: finalTranscript,
        status: 'ready_to_review',
        extracted_items: drafts,
        provider_id: data?.providerUsed || providerId,
      });

      navigate(cap ? `/inbox/review/${cap.id}` : '/inbox');
    } finally {
      setProcessing(false);
    }
  };

  const mm = String(Math.floor(seconds / 60)).padStart(2, '0');
  const ss = String(seconds % 60).padStart(2, '0');
  const waveHeights = [14, 26, 38, 22, 32, 16, 34, 20, 12, 10];

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/inbox" close label="Close" />
        <h2>Capture</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd">
        <div className="seg">
          <Link to="/inbox/text">Text</Link>
          <Link className="on" to="/inbox/voice">Voice</Link>
        </div>

        <div className="col" style={{ alignItems: 'center', gap: 20, paddingTop: 22 }}>
          <button
            type="button"
            aria-label={recording ? 'Recording active' : 'Start recording'}
            onClick={() => (recording ? pauseRecording() : startRecording())}
            style={{
              width: 210,
              height: 210,
              borderRadius: '50%',
              background: 'color-mix(in srgb, var(--ac) 8%, transparent)',
              display: 'grid',
              placeItems: 'center',
              border: 0,
              cursor: 'pointer',
            }}
          >
            <div
              style={{
                width: 150,
                height: 150,
                borderRadius: '50%',
                background: 'color-mix(in srgb, var(--ac) 16%, transparent)',
                display: 'grid',
                placeItems: 'center',
              }}
            >
              <div
                style={{
                  width: 96,
                  height: 96,
                  borderRadius: '50%',
                  background: 'var(--ac)',
                  color: 'var(--onac)',
                  display: 'grid',
                  placeItems: 'center',
                }}
              >
                <MicIcon className="ic" style={{ width: 40, height: 40 }} />
              </div>
            </div>
          </button>

          <div className="big">{mm}:{ss}</div>

          <div className="row" style={{ gap: 5, height: 40 }}>
            {waveHeights.map((h, i) => (
              <i
                key={i}
                style={{
                  width: 5,
                  height: recording ? Math.max(10, ((h + seconds * 7 + i * 5) % 36) + 6) : h,
                  borderRadius: 9,
                  background: recording || i < 8 ? 'var(--ac)' : '#444',
                  transition: 'height 0.2s ease',
                }}
              />
            ))}
          </div>
        </div>

        <div className="card">
          <div className="lab" style={{ marginBottom: 6 }}>Live transcript</div>
          <textarea
            rows={3}
            placeholder="Tap the microphone above to start speaking, or type/edit transcript here…"
            value={transcript}
            onChange={(e) => setTranscript(e.target.value)}
            style={{
              width: '100%',
              background: 'transparent',
              border: 0,
              outline: 'none',
              color: 'var(--tx)',
              fontSize: 15,
              lineHeight: 1.5,
              resize: 'none',
            }}
          />
        </div>
      </div>

      <div className="dock" style={{ gap: 12 }}>
        <button
          type="button"
          className="ib"
          aria-label={recording ? 'Pause' : 'Record'}
          style={{ width: 52, height: 52 }}
          onClick={() => (recording ? pauseRecording() : startRecording())}
        >
          {recording ? <PauseIcon /> : <PlayIcon />}
        </button>
        <button type="button" className="btn sp" onClick={handleStopAndExtract} disabled={processing}>
          {processing ? 'Extracting tasks…' : 'Stop & extract tasks'}
        </button>
      </div>
    </AppShell>
  );
};

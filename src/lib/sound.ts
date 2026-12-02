export type SoundEffect =
  | 'task_add'
  | 'task_complete'
  | 'tab_switch'
  | 'notify'
  | 'focus_done'
  | 'error';

const SOUND_STORAGE_KEY = 'taskora_sound_enabled';

let audioCtx: AudioContext | null = null;

export function isSoundEnabled(): boolean {
  if (typeof window === 'undefined') return false;
  try {
    const val = window.localStorage.getItem(SOUND_STORAGE_KEY);
    return val === null ? true : val === 'true';
  } catch {
    return true;
  }
}

export function setSoundEnabled(enabled: boolean): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.setItem(SOUND_STORAGE_KEY, String(enabled));
  } catch {
    // ignore storage errors
  }
}

function getAudioContext(): AudioContext | null {
  if (typeof window === 'undefined') return null;
  const Ctx =
    window.AudioContext ||
    (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
  if (!Ctx) return null;
  if (!audioCtx) {
    try {
      audioCtx = new Ctx();
    } catch {
      return null;
    }
  }
  if (audioCtx.state === 'suspended') {
    audioCtx.resume().catch(() => {});
  }
  return audioCtx;
}

function scheduleTone(
  ctx: AudioContext,
  freq: number,
  startOffset: number,
  duration: number,
  gainPeak: number,
  type: OscillatorType = 'sine',
  endFreq?: number
) {
  const now = ctx.currentTime + startOffset;
  const osc = ctx.createOscillator();
  const gain = ctx.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(freq, now);
  if (endFreq) {
    osc.frequency.exponentialRampToValueAtTime(endFreq, now + duration);
  }

  gain.gain.setValueAtTime(0.0001, now);
  gain.gain.exponentialRampToValueAtTime(gainPeak, now + 0.015);
  gain.gain.exponentialRampToValueAtTime(0.0001, now + duration);

  osc.connect(gain);
  gain.connect(ctx.destination);
  osc.start(now);
  osc.stop(now + duration + 0.02);
}

export function playUiSound(effect: SoundEffect): void {
  if (!isSoundEnabled()) return;
  const ctx = getAudioContext();
  if (!ctx) return;

  try {
    switch (effect) {
      case 'task_add':
        scheduleTone(ctx, 523.25, 0, 0.11, 0.06, 'triangle');
        scheduleTone(ctx, 659.25, 0.07, 0.14, 0.055, 'triangle');
        break;
      case 'task_complete':
        scheduleTone(ctx, 587.33, 0, 0.1, 0.065, 'sine');
        scheduleTone(ctx, 783.99, 0.065, 0.12, 0.065, 'sine');
        scheduleTone(ctx, 1046.5, 0.13, 0.22, 0.055, 'sine');
        break;
      case 'tab_switch':
        scheduleTone(ctx, 420, 0, 0.045, 0.02, 'sine', 520);
        break;
      case 'notify':
        scheduleTone(ctx, 740, 0, 0.13, 0.055, 'sine');
        scheduleTone(ctx, 987.77, 0.11, 0.2, 0.05, 'sine');
        break;
      case 'focus_done':
        scheduleTone(ctx, 523.25, 0, 0.25, 0.06, 'sine');
        scheduleTone(ctx, 659.25, 0.12, 0.28, 0.06, 'sine');
        scheduleTone(ctx, 783.99, 0.24, 0.35, 0.06, 'sine');
        scheduleTone(ctx, 1046.5, 0.36, 0.5, 0.05, 'sine');
        break;
      case 'error':
        scheduleTone(ctx, 220, 0, 0.09, 0.045, 'triangle', 175);
        scheduleTone(ctx, 175, 0.09, 0.11, 0.04, 'triangle', 150);
        break;
    }
  } catch {
    // ignore Web Audio restrictions
  }
}

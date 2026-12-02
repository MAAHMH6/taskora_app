import React, { useEffect, useRef, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { BackIcon, CheckIcon, ChevronRightIcon, LogoChecksIcon, SparkleIcon } from '../../components/Icons';
import { useAuth } from '../../context/AuthContext';
import { playUiSound } from '../../lib/sound';

const SLIDE_COUNT = 3;

export const WelcomeScreen: React.FC = () => {
  const { user, configured } = useAuth();
  const [slide, setSlide] = useState(0);
  const [isHovered, setIsHovered] = useState(false);

  const touchStartX = useRef<number | null>(null);
  const wheelLockRef = useRef(0);
  const hoverScrollTimerRef = useRef<number | null>(null);

  useEffect(() => {
    if (isHovered) return;
    const timer = window.setInterval(() => {
      setSlide((prev) => (prev + 1) % SLIDE_COUNT);
    }, 4200);
    return () => clearInterval(timer);
  }, [isHovered]);

  useEffect(() => {
    return () => {
      if (hoverScrollTimerRef.current) window.clearTimeout(hoverScrollTimerRef.current);
    };
  }, []);

  if (user) {
    return <Navigate to="/dashboard" replace />;
  }

  const goToSlide = (nextIndex: number) => {
    const normalized = ((nextIndex % SLIDE_COUNT) + SLIDE_COUNT) % SLIDE_COUNT;
    if (normalized !== slide) {
      playUiSound('tab_switch');
      setSlide(normalized);
    }
  };

  const handleWheel = (e: React.WheelEvent) => {
    const primaryDelta = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.shiftKey ? e.deltaY : 0;
    if (Math.abs(primaryDelta) < 12) return;
    const now = Date.now();
    if (now - wheelLockRef.current < 380) return;
    wheelLockRef.current = now;
    goToSlide(primaryDelta > 0 ? slide + 1 : slide - 1);
  };

  const handleMouseEnter = () => {
    setIsHovered(true);
    // Hovering the hero triggers a gentle sideways nudge to the next slide once
    if (hoverScrollTimerRef.current) window.clearTimeout(hoverScrollTimerRef.current);
    hoverScrollTimerRef.current = window.setTimeout(() => {
      setSlide((prev) => (prev + 1) % SLIDE_COUNT);
    }, 650);
  };

  const handleMouseLeave = () => {
    setIsHovered(false);
    if (hoverScrollTimerRef.current) {
      window.clearTimeout(hoverScrollTimerRef.current);
      hoverScrollTimerRef.current = null;
    }
  };

  return (
    <AppShell showSidebar={false} phStyle={{ padding: '0 24px 36px' }}>
      <div className="row" style={{ paddingTop: 48 }}>
        <div
          style={{
            width: 48,
            height: 48,
            borderRadius: 16,
            background: 'var(--ac)',
            color: 'var(--onac)',
            display: 'grid',
            placeItems: 'center',
          }}
        >
          <LogoChecksIcon className="ic lg" />
        </div>
        <span style={{ fontSize: 22, fontWeight: 800, letterSpacing: '0.04em' }}>TASKORA</span>
      </div>

      {!configured && (
        <div className="card" style={{ marginTop: 16, padding: 12, borderColor: 'var(--wn)' }}>
          <div className="sm b wn">Supabase not configured</div>
          <div className="sm mu" style={{ marginTop: 4 }}>
            Add <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_ANON_KEY</code> to <code>.env.local</code> to enable auth and sync.
          </div>
        </div>
      )}

      <div
        className="welcome-carousel"
        style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'space-between', marginTop: 24, minHeight: 264 }}
        onMouseEnter={handleMouseEnter}
        onMouseLeave={handleMouseLeave}
        onWheel={handleWheel}
        onTouchStart={(e) => {
          touchStartX.current = e.touches[0]?.clientX ?? null;
        }}
        onTouchEnd={(e) => {
          if (touchStartX.current === null) return;
          const dx = (e.changedTouches[0]?.clientX ?? 0) - touchStartX.current;
          touchStartX.current = null;
          if (Math.abs(dx) > 40) {
            goToSlide(dx < 0 ? slide + 1 : slide - 1);
          }
        }}
      >
        <div className="ambient-orb" style={{ top: -20, right: -40 }} />

        <div
          className="welcome-track"
          style={{ transform: `translateX(-${slide * 100}%)`, minHeight: 225 }}
        >
          {/* Slide 1 */}
          <div className="welcome-slide" style={{ position: 'relative', minHeight: 220 }}>
            <div
              className="card welcome-float-card tilt-left"
              style={{ position: 'absolute', left: 2, right: 34, top: 2, transform: 'rotate(-4deg)', opacity: 0.6 }}
            >
              <div className="row">
                <div className="cb" />
                <span className="b">Call three schools</span>
              </div>
            </div>
            <div
              className="card welcome-float-card tilt-right"
              style={{ position: 'absolute', left: 34, right: 2, top: 60, transform: 'rotate(3deg)', opacity: 0.9 }}
            >
              <div className="row">
                <div className="cb on">
                  <CheckIcon className="ic sm" />
                </div>
                <span className="b">Study Google Cloud</span>
                <span className="sp" />
                <span className="tag ac">Tomorrow</span>
              </div>
            </div>
            <div
              className="card welcome-float-card lift-center"
              style={{ position: 'absolute', left: 8, right: 8, top: 126, background: 'var(--s2)' }}
            >
              <div className="row" style={{ marginBottom: 12 }}>
                <div className="ico">
                  <SparkleIcon />
                </div>
                <div className="sp">
                  <div className="b">AI Assistant</div>
                  <div className="sm mu">3 changes ready to approve</div>
                </div>
              </div>
              <div className="row" style={{ gap: 6, flexWrap: 'wrap' }}>
                <span className="tag ac">Move overdue to this week</span>
                <span className="tag">+2</span>
              </div>
            </div>
          </div>

          {/* Slide 2 */}
          <div className="welcome-slide" style={{ display: 'flex', alignItems: 'center' }}>
            <div className="card hi welcome-float-card lift-center" style={{ width: '100%', display: 'flex', gap: 16, alignItems: 'center' }}>
              <div className="ring" style={{ '--p': 68 } as React.CSSProperties}>
                <i style={{ background: 'var(--ac)', color: 'var(--onac)' }}>68%</i>
              </div>
              <div className="sp">
                <div className="lab" style={{ color: 'var(--muted-on-hi)' }}>Smart planning</div>
                <div style={{ fontSize: 19, fontWeight: 800, lineHeight: 1.2, margin: '4px 0' }}>
                  Daily schedule built around your deadlines
                </div>
                <div className="sm" style={{ opacity: 0.8 }}>Pomodoro, time tracking &amp; calendar</div>
              </div>
            </div>
          </div>

          {/* Slide 3 */}
          <div className="welcome-slide" style={{ display: 'flex', alignItems: 'center' }}>
            <div className="card welcome-float-card lift-center" style={{ width: '100%', background: 'var(--s2)' }}>
              <div className="lab ac" style={{ marginBottom: 8 }}>Multi-Provider AI</div>
              <div className="h2" style={{ marginBottom: 8 }}>Gemini, Groq, OpenRouter, Claude &amp; OpenAI</div>
              <p className="sm mu">
                Bring your own keys encrypted server-side, or use free-tier providers with full action approval controls.
              </p>
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', gap: 10, justifyContent: 'center', alignItems: 'center', marginTop: 14 }}>
          <button
            type="button"
            aria-label="Previous slide"
            onClick={() => goToSlide(slide - 1)}
            style={{
              width: 28,
              height: 28,
              borderRadius: '50%',
              background: 'var(--s2)',
              border: '1px solid var(--line)',
              color: 'var(--mu)',
              display: 'grid',
              placeItems: 'center',
              cursor: 'pointer',
              opacity: isHovered ? 1 : 0.65,
              transition: 'opacity 0.18s ease, transform 0.14s ease',
            }}
          >
            <BackIcon className="ic sm" />
          </button>

          {[0, 1, 2].map((idx) => (
            <button
              key={idx}
              type="button"
              aria-label={`Slide ${idx + 1}`}
              onClick={() => goToSlide(idx)}
              style={{
                height: 8,
                width: slide === idx ? 28 : 8,
                borderRadius: 9,
                background: slide === idx ? 'var(--ac)' : '#444',
                border: 0,
                padding: 0,
                cursor: 'pointer',
                transition: 'width 0.24s cubic-bezier(0.22, 1, 0.36, 1), background 0.2s ease',
              }}
            />
          ))}

          <button
            type="button"
            aria-label="Next slide"
            onClick={() => goToSlide(slide + 1)}
            style={{
              width: 28,
              height: 28,
              borderRadius: '50%',
              background: 'var(--s2)',
              border: '1px solid var(--line)',
              color: 'var(--mu)',
              display: 'grid',
              placeItems: 'center',
              cursor: 'pointer',
              opacity: isHovered ? 1 : 0.65,
              transition: 'opacity 0.18s ease, transform 0.14s ease',
            }}
          >
            <ChevronRightIcon className="ic sm" />
          </button>
        </div>
      </div>

      <h1 style={{ fontSize: 40, lineHeight: 1.05, fontWeight: 800, letterSpacing: '-0.035em', color: 'var(--ac)', marginTop: 22 }}>
        Your work.
        <br />
        Your flow.
      </h1>
      <p className="mu" style={{ fontSize: 16, marginTop: 12, marginBottom: 28 }}>
        One intelligent workspace for everything you need to get done.
      </p>
      <div className="col" style={{ gap: 12 }}>
        <Link className="btn" to="/sign-up">
          Create account
        </Link>
        <Link className="btn ghost" to="/sign-in">
          Sign in
        </Link>
      </div>
    </AppShell>
  );
};

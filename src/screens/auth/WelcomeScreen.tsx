import React, { useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { CheckIcon, LogoChecksIcon, SparkleIcon } from '../../components/Icons';
import { useAuth } from '../../context/AuthContext';

export const WelcomeScreen: React.FC = () => {
  const { user, configured } = useAuth();
  const [slide, setSlide] = useState(0);

  if (user) {
    return <Navigate to="/dashboard" replace />;
  }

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

      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'space-between', marginTop: 28, minHeight: 250 }}>
        <div style={{ position: 'relative', minHeight: 215 }}>
          {slide === 0 && (
            <>
              <div className="card" style={{ position: 'absolute', left: 0, right: 34, top: 0, transform: 'rotate(-4deg)', opacity: 0.55 }}>
                <div className="row">
                  <div className="cb" />
                  <span className="b">Call three schools</span>
                </div>
              </div>
              <div className="card" style={{ position: 'absolute', left: 34, right: 0, top: 58, transform: 'rotate(3deg)', opacity: 0.85 }}>
                <div className="row">
                  <div className="cb on">
                    <CheckIcon className="ic sm" />
                  </div>
                  <span className="b">Study Google Cloud</span>
                  <span className="sp" />
                  <span className="tag ac">Tomorrow</span>
                </div>
              </div>
              <div className="card" style={{ position: 'absolute', left: 8, right: 8, top: 124, background: 'var(--s2)' }}>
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
            </>
          )}

          {slide === 1 && (
            <div className="card hi" style={{ marginTop: 18, display: 'flex', gap: 16, alignItems: 'center' }}>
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
          )}

          {slide === 2 && (
            <div className="card" style={{ marginTop: 18, background: 'var(--s2)' }}>
              <div className="lab ac" style={{ marginBottom: 8 }}>Multi-Provider AI</div>
              <div className="h2" style={{ marginBottom: 8 }}>Gemini, Groq, OpenRouter, Claude &amp; OpenAI</div>
              <p className="sm mu">
                Bring your own keys encrypted server-side, or use free-tier providers with full action approval controls.
              </p>
            </div>
          )}
        </div>

        <div style={{ display: 'flex', gap: 8, justifyContent: 'center', marginTop: 16 }}>
          {[0, 1, 2].map((idx) => (
            <button
              key={idx}
              type="button"
              aria-label={`Slide ${idx + 1}`}
              onClick={() => setSlide(idx)}
              style={{
                height: 8,
                width: slide === idx ? 28 : 8,
                borderRadius: 9,
                background: slide === idx ? 'var(--ac)' : '#444',
                border: 0,
                padding: 0,
                cursor: 'pointer',
                transition: 'width 0.2s ease',
              }}
            />
          ))}
        </div>
      </div>

      <h1 style={{ fontSize: 40, lineHeight: 1.05, fontWeight: 800, letterSpacing: '-0.035em', color: 'var(--ac)', marginTop: 24 }}>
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

import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { LockIcon, MailIcon } from '../../components/Icons';
import { BackButton, BottomSheet } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { playUiSound } from '../../lib/sound';

export const SignInScreen: React.FC = () => {
  const navigate = useNavigate();
  const { signIn, signInWithOAuth, resetPassword } = useAuth();
  const { showToast } = useToast();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPw, setShowPw] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [resetOpen, setResetOpen] = useState(false);
  const [resetEmail, setResetEmail] = useState('');
  const [resetLoading, setResetLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    if (!email.trim() || !password) {
      playUiSound('error');
      setErrorMsg('Please enter your email and password.');
      return;
    }
    setSubmitting(true);
    const { error } = await signIn(email, password);
    setSubmitting(false);
    if (error) {
      playUiSound('error');
      setErrorMsg(error);
    } else {
      showToast('Signed in successfully', 'ok');
      navigate('/dashboard');
    }
  };

  const handleOAuth = async (provider: 'google' | 'apple') => {
    const { error } = await signInWithOAuth(provider);
    if (error) setErrorMsg(error);
  };

  const handleReset = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!resetEmail.trim()) return;
    setResetLoading(true);
    const { error } = await resetPassword(resetEmail);
    setResetLoading(false);
    if (error) {
      showToast(error, 'er');
    } else {
      showToast('Password reset link sent to your email', 'ok');
      setResetOpen(false);
    }
  };

  return (
    <AppShell showSidebar={false}>
      <div className="top">
        <BackButton to="/welcome" />
      </div>
      <form className="bd" style={{ gap: 20, paddingTop: 12 }} onSubmit={handleSubmit}>
        <div>
          <h1 style={{ fontSize: 34, fontWeight: 800, letterSpacing: '-0.03em' }}>Welcome back</h1>
          <p className="mu" style={{ marginTop: 8, fontSize: 15 }}>
            Sign in to pick up where you left off.
          </p>
        </div>

        {errorMsg && (
          <div className="card shake" style={{ padding: 12, borderColor: 'var(--er)', color: 'var(--er)', fontSize: 13, fontWeight: 700 }}>
            {errorMsg}
          </div>
        )}

        <div>
          <label className="fl" htmlFor="signin-email">Email</label>
          <div className="inp">
            <MailIcon />
            <input
              id="signin-email"
              type="email"
              autoComplete="email"
              placeholder="alex@levelhubai.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </div>
        </div>

        <div>
          <label className="fl" htmlFor="signin-password">Password</label>
          <div className="inp">
            <LockIcon />
            <input
              id="signin-password"
              type={showPw ? 'text' : 'password'}
              autoComplete="current-password"
              placeholder="••••••••••"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
            />
            <button
              type="button"
              className="b ac sm"
              style={{ background: 'transparent', border: 0, cursor: 'pointer', flexShrink: 0 }}
              onClick={() => setShowPw((v) => !v)}
            >
              {showPw ? 'Hide' : 'Show'}
            </button>
          </div>
        </div>

        <button
          type="button"
          className="b ac"
          style={{ alignSelf: 'flex-end', fontSize: 13, background: 'transparent', border: 0, cursor: 'pointer' }}
          onClick={() => {
            setResetEmail(email);
            setResetOpen(true);
          }}
        >
          Forgot password?
        </button>

        <button type="submit" className="btn" disabled={submitting}>
          {submitting ? 'Signing in…' : 'Sign in'}
        </button>

        <div className="row mu sm">
          <i style={{ flex: 1, height: 1, background: 'var(--line)' }} />
          or continue with
          <i style={{ flex: 1, height: 1, background: 'var(--line)' }} />
        </div>

        <div className="grid2">
          <button type="button" className="btn dark" onClick={() => handleOAuth('google')}>
            Google
          </button>
          <button type="button" className="btn dark" onClick={() => handleOAuth('apple')}>
            Apple
          </button>
        </div>

        <p className="mu" style={{ textAlign: 'center', marginTop: 'auto', paddingBottom: 24 }}>
          New to Taskora?{' '}
          <Link className="b ac" to="/sign-up">
            Create account
          </Link>
        </p>
      </form>

      <BottomSheet open={resetOpen} onClose={() => setResetOpen(false)} title="Reset password">
        <form className="col" style={{ gap: 14 }} onSubmit={handleReset}>
          <p className="sm mu">Enter your account email and we will send you a password recovery link.</p>
          <div className="inp">
            <MailIcon />
            <input
              type="email"
              required
              placeholder="you@example.com"
              value={resetEmail}
              onChange={(e) => setResetEmail(e.target.value)}
            />
          </div>
          <button type="submit" className="btn" disabled={resetLoading}>
            {resetLoading ? 'Sending…' : 'Send reset link'}
          </button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

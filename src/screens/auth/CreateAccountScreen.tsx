import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { LockIcon, MailIcon, UserIcon } from '../../components/Icons';
import { BackButton, Checkbox } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';
import { playUiSound } from '../../lib/sound';

function computePasswordStrength(pw: string): { score: number; label: string; colorClass: string } {
  let score = 0;
  if (pw.length >= 6) score++;
  if (pw.length >= 10) score++;
  if (/[A-Z]/.test(pw) && /[0-9]/.test(pw)) score++;
  if (/[^A-Za-z0-9]/.test(pw)) score++;
  if (score <= 1) return { score: 1, label: 'Weak', colorClass: 'er' };
  if (score === 2) return { score: 2, label: 'Fair', colorClass: 'wn' };
  if (score === 3) return { score: 3, label: 'Good', colorClass: 'ok' };
  return { score: 4, label: 'Strong', colorClass: 'ok' };
}

export const CreateAccountScreen: React.FC = () => {
  const navigate = useNavigate();
  const { signUp } = useAuth();
  const { showToast } = useToast();

  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [agreed, setAgreed] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [verificationNotice, setVerificationNotice] = useState(false);

  const strength = useMemo(() => computePasswordStrength(password), [password]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    if (!fullName.trim() || !email.trim() || password.length < 6) {
      playUiSound('error');
      setErrorMsg('Enter your name, valid email, and a password of at least 6 characters.');
      return;
    }
    if (!agreed) {
      playUiSound('error');
      setErrorMsg('Please agree to the Terms and Privacy Policy to continue.');
      return;
    }
    setSubmitting(true);
    const { error, needsVerification } = await signUp(fullName, email, password);
    setSubmitting(false);

    if (error) {
      playUiSound('error');
      setErrorMsg(error);
      return;
    }
    if (needsVerification) {
      setVerificationNotice(true);
      showToast('Check your email to verify your account', 'ok');
    } else {
      showToast('Workspace created!', 'ok');
      navigate('/setup');
    }
  };

  return (
    <AppShell showSidebar={false}>
      <div className="top">
        <BackButton to="/welcome" />
      </div>
      <form className="bd" style={{ gap: 18, paddingTop: 12 }} onSubmit={handleSubmit}>
        <div>
          <h1 style={{ fontSize: 34, fontWeight: 800, letterSpacing: '-0.03em' }}>Create your workspace</h1>
          <p className="mu" style={{ marginTop: 8, fontSize: 15 }}>
            Free to start. Your data stays yours.
          </p>
        </div>

        {errorMsg && (
          <div className="card shake" style={{ padding: 12, borderColor: 'var(--er)', color: 'var(--er)', fontSize: 13, fontWeight: 700 }}>
            {errorMsg}
          </div>
        )}

        {verificationNotice && (
          <div className="card" style={{ padding: 14, borderColor: 'var(--ac)' }}>
            <div className="b ac">Verify your email</div>
            <p className="sm mu" style={{ marginTop: 6 }}>
              We sent a confirmation link to <b style={{ color: 'var(--tx)' }}>{email}</b>. Click it to activate your workspace, then sign in.
            </p>
            <Link className="btn s" style={{ marginTop: 12 }} to="/sign-in">
              Go to Sign in
            </Link>
          </div>
        )}

        <div>
          <label className="fl" htmlFor="signup-name">Full name</label>
          <div className="inp">
            <UserIcon />
            <input
              id="signup-name"
              type="text"
              autoComplete="name"
              placeholder="Alex Morgan"
              value={fullName}
              onChange={(e) => setFullName(e.target.value)}
            />
          </div>
        </div>

        <div>
          <label className="fl" htmlFor="signup-email">Email</label>
          <div className="inp">
            <MailIcon />
            <input
              id="signup-email"
              type="email"
              autoComplete="email"
              placeholder="alex@levelhubai.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </div>
        </div>

        <div>
          <label className="fl" htmlFor="signup-password">Password</label>
          <div className="inp">
            <LockIcon />
            <input
              id="signup-password"
              type="password"
              autoComplete="new-password"
              placeholder="••••••••••"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
            />
          </div>
          <div className="row" style={{ gap: 6, marginTop: 10 }}>
            {[1, 2, 3, 4].map((bar) => (
              <i key={bar} className="bar sp">
                <i style={{ width: password.length > 0 && strength.score >= bar ? '100%' : '0%' }} />
              </i>
            ))}
            <span className={`sm ${strength.colorClass} b`}>{password ? strength.label : 'Enter password'}</span>
          </div>
        </div>

        <div className="row" style={{ alignItems: 'flex-start' }}>
          <Checkbox checked={agreed} onToggle={() => setAgreed((v) => !v)} ariaLabel="Agree to terms" />
          <p className="mu sm" style={{ fontSize: 13 }}>
            I agree to the <span className="ac b">Terms</span> and <span className="ac b">Privacy Policy</span>, including how AI providers I connect may process my data.
          </p>
        </div>

        <button type="submit" className="btn" disabled={submitting}>
          {submitting ? 'Creating account…' : 'Create account'}
        </button>

        <p className="mu" style={{ textAlign: 'center', marginTop: 'auto', paddingBottom: 24 }}>
          Already have an account?{' '}
          <Link className="b ac" to="/sign-in">
            Sign in
          </Link>
        </p>
      </form>
    </AppShell>
  );
};

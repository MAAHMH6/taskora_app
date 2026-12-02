import React, { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ChevronRightIcon } from '../../components/Icons';
import { BackButton, BottomSheet, getInitials } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';

export const ProfileScreen: React.FC = () => {
  const navigate = useNavigate();
  const { profile, user, updateProfile, uploadAvatar, updatePassword } = useAuth();
  const { showToast } = useToast();
  const fileRef = useRef<HTMLInputElement>(null);

  const [fullName, setFullName] = useState(profile?.full_name || '');
  const [bio, setBio] = useState(profile?.bio || '');
  const [language, setLanguage] = useState(profile?.language || 'English');
  const [timezone, setTimezone] = useState(profile?.timezone || 'Automatic');
  const [saving, setSaving] = useState(false);

  const [pwOpen, setPwOpen] = useState(false);
  const [newPassword, setNewPassword] = useState('');

  useEffect(() => {
    if (profile) {
      setFullName(profile.full_name);
      setBio(profile.bio || '');
      setLanguage(profile.language || 'English');
      setTimezone(profile.timezone || 'Automatic');
    }
  }, [profile]);

  const handlePhotoChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const { error } = await uploadAvatar(file);
    if (error) showToast(error, 'er');
    else showToast('Profile photo updated', 'ok');
  };

  const handleSave = async () => {
    setSaving(true);
    const { error } = await updateProfile({ full_name: fullName.trim(), bio: bio.trim(), language, timezone });
    setSaving(false);
    if (error) showToast(error, 'er');
    else {
      showToast('Profile saved', 'ok');
      navigate('/settings');
    }
  };

  const handlePasswordSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (newPassword.length < 6) {
      showToast('Password must be at least 6 characters', 'er');
      return;
    }
    const { error } = await updatePassword(newPassword);
    if (error) showToast(error, 'er');
    else {
      showToast('Password updated', 'ok');
      setNewPassword('');
      setPwOpen(false);
    }
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/settings" />
        <h2>Profile</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="col" style={{ alignItems: 'center', gap: 10, padding: '6px 0' }}>
          <span className="av" style={{ width: 92, height: 92, fontSize: 30, background: 'var(--ac)', color: 'var(--onac)', border: 0 }}>
            {profile?.avatar_url ? (
              <img src={profile.avatar_url} alt={profile.full_name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
            ) : (
              getInitials(fullName || profile?.full_name)
            )}
          </span>
          <input ref={fileRef} type="file" accept="image/*" hidden onChange={handlePhotoChange} />
          <button
            type="button"
            className="b ac"
            style={{ background: 'transparent', border: 0, cursor: 'pointer' }}
            onClick={() => fileRef.current?.click()}
          >
            Change photo
          </button>
        </div>

        <div>
          <span className="fl">Name</span>
          <div className="inp">
            <input value={fullName} onChange={(e) => setFullName(e.target.value)} />
          </div>
        </div>

        <div>
          <span className="fl">Bio</span>
          <div className="inp ta" style={{ minHeight: 84 }}>
            <textarea rows={3} placeholder="Tell us about your work…" value={bio} onChange={(e) => setBio(e.target.value)} />
          </div>
        </div>

        <div>
          <span className="fl">Email</span>
          <div className="inp">
            <input value={profile?.email || user?.email || ''} readOnly style={{ color: 'var(--mu)' }} />
          </div>
        </div>

        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <div className="li" style={{ cursor: 'pointer' }} onClick={() => setPwOpen(true)}>
              <span className="sp b">Change password</span>
              <ChevronRightIcon />
            </div>
            <div className="li">
              <span className="sp b">Language</span>
              <select value={language} onChange={(e) => setLanguage(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--mu)', fontWeight: 700 }}>
                <option value="English" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>English</option>
                <option value="Spanish" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Spanish</option>
                <option value="French" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>French</option>
                <option value="German" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>German</option>
              </select>
            </div>
            <div className="li">
              <span className="sp b">Time zone</span>
              <select value={timezone} onChange={(e) => setTimezone(e.target.value)} style={{ background: 'transparent', border: 0, color: 'var(--mu)', fontWeight: 700 }}>
                <option value="Automatic" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Automatic</option>
                <option value="UTC" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>UTC</option>
                <option value="America/New_York" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Eastern (US)</option>
                <option value="Europe/London" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>London</option>
                <option value="Asia/Dubai" style={{ background: 'var(--s1)', color: 'var(--tx)' }}>Dubai</option>
              </select>
            </div>
          </div>
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={handleSave} disabled={saving}>
          {saving ? 'Saving…' : 'Save changes'}
        </button>
      </div>

      <BottomSheet open={pwOpen} onClose={() => setPwOpen(false)} title="Change password">
        <form className="col" style={{ gap: 12 }} onSubmit={handlePasswordSubmit}>
          <div className="inp">
            <input type="password" placeholder="New password (min 6 chars)" value={newPassword} onChange={(e) => setNewPassword(e.target.value)} required />
          </div>
          <button type="submit" className="btn">Update password</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

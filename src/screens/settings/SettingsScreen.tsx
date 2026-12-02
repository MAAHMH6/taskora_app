import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import {
  BellIcon,
  CardIcon,
  ChevronRightIcon,
  DashboardGridIcon,
  DownloadIcon,
  PaletteIcon,
  PlugIcon,
  ShieldIcon,
  SparkleIcon,
  UserIcon,
} from '../../components/Icons';
import { BackButton, getInitials } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';

export const SettingsScreen: React.FC = () => {
  const navigate = useNavigate();
  const { profile, user, signOut } = useAuth();

  const handleSignOut = async () => {
    await signOut();
    navigate('/sign-in');
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/more" />
        <h2>Settings</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 12 }}>
        <Link className="card" to="/profile" style={{ padding: 14 }}>
          <div className="row">
            <span className="av" style={{ width: 52, height: 52, fontSize: 17, background: 'var(--ac)', color: 'var(--onac)' }}>
              {getInitials(profile?.full_name)}
            </span>
            <div className="sp">
              <div className="b" style={{ fontSize: 16 }}>{profile?.full_name || 'Account'}</div>
              <div className="sm mu">{profile?.email || user?.email}</div>
            </div>
            <ChevronRightIcon />
          </div>
        </Link>

        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <Link className="li" to="/profile"><UserIcon className="ic mu" /><span className="sp b">Account</span><ChevronRightIcon /></Link>
            <Link className="li" to="/appearance"><PaletteIcon className="ic mu" /><span className="sp b">Appearance &amp; personalization</span><ChevronRightIcon /></Link>
            <Link className="li" to="/workspace"><DashboardGridIcon className="ic mu" /><span className="sp b">Workspace preferences</span><ChevronRightIcon /></Link>
            <Link className="li" to="/ai/connections"><SparkleIcon className="ic mu" /><span className="sp b">AI providers &amp; permissions</span><ChevronRightIcon /></Link>
            <Link className="li" to="/integrations"><PlugIcon className="ic mu" /><span className="sp b">Integrations</span><ChevronRightIcon /></Link>
            <Link className="li" to="/notifications"><BellIcon className="ic mu" /><span className="sp b">Notifications</span><ChevronRightIcon /></Link>
            <Link className="li" to="/privacy"><ShieldIcon className="ic mu" /><span className="sp b">Privacy &amp; security</span><ChevronRightIcon /></Link>
            <Link className="li" to="/privacy"><DownloadIcon className="ic mu" /><span className="sp b">Data export &amp; backup</span><ChevronRightIcon /></Link>
            <Link className="li" to="/subscription">
              <CardIcon className="ic mu" />
              <span className="sp b">Subscription</span>
              <span className="tag" style={{ textTransform: 'capitalize' }}>{profile?.subscription_tier || 'Free'}</span>
            </Link>
          </div>
        </div>

        <button type="button" className="btn dark" onClick={handleSignOut}>
          Sign out
        </button>
      </div>
    </AppShell>
  );
};

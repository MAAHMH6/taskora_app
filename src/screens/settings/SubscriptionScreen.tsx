import React, { useState } from 'react';
import { AppShell } from '../../components/AppShell';
import { CheckIcon, ChevronRightIcon } from '../../components/Icons';
import { BackButton, BottomSheet } from '../../components/UI';
import { useAuth } from '../../context/AuthContext';
import { useToast } from '../../context/ToastContext';

export const SubscriptionScreen: React.FC = () => {
  const { profile, updateProfile } = useAuth();
  const { showToast } = useToast();
  const [upgradeOpen, setUpgradeOpen] = useState(false);

  const isPro = profile?.subscription_tier === 'pro';

  const handlePlanSwitch = async (tier: 'free' | 'pro') => {
    const { error } = await updateProfile({ subscription_tier: tier });
    if (error) showToast(error, 'er');
    else showToast(tier === 'pro' ? 'Upgraded to Taskora Pro!' : 'Switched to Free plan', 'ok');
    setUpgradeOpen(false);
  };

  return (
    <AppShell>
      <div className="top">
        <BackButton to="/settings" />
        <h2>Subscription</h2>
        <span style={{ width: 44 }} />
      </div>

      <div className="bd" style={{ gap: 14 }}>
        <div className="card" style={{ padding: 16 }}>
          <div className="sec">
            <span className="lab">Current plan</span>
            <span className="tag" style={{ textTransform: 'capitalize' }}>{profile?.subscription_tier || 'Free'}</span>
          </div>
          <div className="big" style={{ marginTop: 8 }}>{isPro ? 'Pro' : 'Free'}</div>
          <p className="sm mu" style={{ marginTop: 6 }}>
            {isPro
              ? 'Unlimited projects · All AI providers · 50 GB storage'
              : '3 projects · Free-tier AI providers · 5 GB storage'}
          </p>
        </div>

        <div className="card hi" style={{ padding: 18 }}>
          <div className="sec">
            <span className="lab" style={{ color: 'var(--muted-on-hi)' }}>Recommended</span>
            <span className="tag" style={{ background: 'var(--onac)', color: 'var(--ac)' }}>Pro</span>
          </div>
          <div className="big" style={{ marginTop: 8 }}>$9 / month</div>
          <div className="col" style={{ gap: 8, marginTop: 14, fontWeight: 700 }}>
            <div className="row" style={{ gap: 8 }}><CheckIcon />Unlimited projects and AI providers</div>
            <div className="row" style={{ gap: 8 }}><CheckIcon />AI Daily Planner and analytics</div>
            <div className="row" style={{ gap: 8 }}><CheckIcon />Team workspaces and guest access</div>
            <div className="row" style={{ gap: 8 }}><CheckIcon />Custom themes, 50 GB storage</div>
          </div>
        </div>

        <div className="card" style={{ padding: '2px 16px' }}>
          <div className="list">
            <div className="li" style={{ cursor: 'pointer' }} onClick={() => showToast('No invoices recorded yet', 'info')}>
              <span className="sp b">Billing history</span>
              <ChevronRightIcon />
            </div>
            <div className="li">
              <span className="sp b">Payment method</span>
              <span className="mu">None</span>
            </div>
          </div>
        </div>
      </div>

      <div className="dock">
        <button type="button" className="btn sp" onClick={() => setUpgradeOpen(true)}>
          {isPro ? 'Manage Pro plan' : 'Upgrade to Pro'}
        </button>
      </div>

      <BottomSheet open={upgradeOpen} onClose={() => setUpgradeOpen(false)} title={isPro ? 'Manage subscription' : 'Upgrade to Pro'}>
        <p className="sm mu">
          Payment checkout requires a Stripe/billing integration key. You can preview Pro plan tier switching in your profile below.
        </p>
        {isPro ? (
          <button type="button" className="btn dark" onClick={() => handlePlanSwitch('free')}>Switch to Free tier</button>
        ) : (
          <button type="button" className="btn" onClick={() => handlePlanSwitch('pro')}>Activate Pro preview</button>
        )}
      </BottomSheet>
    </AppShell>
  );
};

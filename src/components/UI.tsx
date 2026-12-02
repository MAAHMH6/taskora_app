import React, { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { BackIcon, CheckIcon, CloseIcon } from './Icons';

export const BackButton: React.FC<{ to?: string; close?: boolean; label?: string }> = ({
  to,
  close = false,
  label = 'Back',
}) => {
  const navigate = useNavigate();
  return (
    <button
      type="button"
      className="ib"
      aria-label={label}
      onClick={() => (to ? navigate(to) : navigate(-1))}
    >
      {close ? <CloseIcon /> : <BackIcon />}
    </button>
  );
};

export const Checkbox: React.FC<{
  checked: boolean;
  round?: boolean;
  size?: number;
  onToggle?: (e: React.MouseEvent) => void;
  ariaLabel?: string;
}> = ({ checked, round = false, size, onToggle, ariaLabel = 'Toggle check' }) => (
  <button
    type="button"
    aria-label={ariaLabel}
    aria-pressed={checked}
    className={`cb ${checked ? 'on' : ''} ${round ? 'r' : ''}`}
    style={size ? { width: size, height: size } : undefined}
    onClick={(e) => {
      e.stopPropagation();
      onToggle?.(e);
    }}
  >
    {checked && <CheckIcon className="ic sm" />}
  </button>
);

export const Switch: React.FC<{
  checked: boolean;
  onChange: (next: boolean) => void;
  ariaLabel?: string;
}> = ({ checked, onChange, ariaLabel = 'Toggle setting' }) => (
  <button
    type="button"
    role="switch"
    aria-checked={checked}
    aria-label={ariaLabel}
    className={`sw ${checked ? 'on' : ''}`}
    onClick={(e) => {
      e.stopPropagation();
      onChange(!checked);
    }}
  />
);

export const BottomSheet: React.FC<{
  open: boolean;
  onClose: () => void;
  title?: string;
  rightAction?: React.ReactNode;
  children: React.ReactNode;
}> = ({ open, onClose, title, rightAction, children }) => {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  if (!open) return null;
  return (
    <>
      <div className="scrim" onClick={onClose} />
      <div className="sheet" role="dialog" aria-modal="true">
        <div className="grab" />
        {(title || rightAction) && (
          <div className="sec">
            {title ? <span className="h2">{title}</span> : <span />}
            {rightAction}
          </div>
        )}
        {children}
      </div>
    </>
  );
};

export const EmptyState: React.FC<{
  title: string;
  subtitle?: string;
  action?: React.ReactNode;
}> = ({ title, subtitle, action }) => (
  <div className="card" style={{ textAlign: 'center', padding: '24px 18px' }}>
    <div className="b" style={{ fontSize: 15 }}>{title}</div>
    {subtitle && <p className="sm mu" style={{ marginTop: 6 }}>{subtitle}</p>}
    {action && <div style={{ marginTop: 14, display: 'flex', justifyContent: 'center' }}>{action}</div>}
  </div>
);

export function formatShortDate(iso?: string | null): string {
  if (!iso) return 'No date';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' });
}

export function getInitials(name?: string | null): string {
  if (!name) return 'U';
  return name
    .split(/\s+/)
    .filter(Boolean)
    .map((n) => n[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();
}

export const UserAvatar: React.FC<{
  name?: string | null;
  avatarUrl?: string | null;
  size?: number;
  fontSize?: number;
  accent?: boolean;
}> = ({ name, avatarUrl, size = 32, fontSize = 12, accent = true }) => (
  <span
    className="av"
    style={{
      width: size,
      height: size,
      fontSize,
      background: accent ? 'var(--ac)' : 'var(--s3)',
      color: accent ? 'var(--onac)' : 'var(--tx)',
      border: 0,
    }}
  >
    {avatarUrl ? (
      <img src={avatarUrl} alt={name || 'User'} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
    ) : (
      getInitials(name)
    )}
  </span>
);

export function priorityTagClass(priority: string): string {
  if (priority === 'urgent') return 'tag er';
  if (priority === 'high') return 'tag wn';
  if (priority === 'low') return 'tag bl';
  return 'tag';
}

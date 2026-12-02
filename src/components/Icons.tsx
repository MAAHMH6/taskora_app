import React from 'react';

interface IconProps {
  className?: string;
  style?: React.CSSProperties;
}

export const LogoChecksIcon: React.FC<IconProps> = ({ className = 'ic lg', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="m3 13 4 4 7-9M12 17l1 1 8-10" />
  </svg>
);

export const CheckIcon: React.FC<IconProps> = ({ className = 'ic sm', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="m5 12 4 4 10-10" />
  </svg>
);

export const SparkleIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
  </svg>
);

export const SparklePlusIcon: React.FC<IconProps> = ({ className = 'ic lg', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
    <path d="M19 16v4M17 18h4" />
  </svg>
);

export const BackIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="m15 6-6 6 6 6" />
  </svg>
);

export const ChevronRightIcon: React.FC<IconProps> = ({ className = 'ic sm mu', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="m9 6 6 6-6 6" />
  </svg>
);

export const ChevronDownIcon: React.FC<IconProps> = ({ className = 'ic sm mu', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="m6 9 6 6 6-6" />
  </svg>
);

export const CloseIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M6 6l12 12M18 6 6 18" />
  </svg>
);

export const PlusIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 5v14M5 12h14" />
  </svg>
);

export const MailIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="3" y="5" width="18" height="14" rx="3" />
    <path d="m3 8 9 6 9-6" />
  </svg>
);

export const LockIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="5" y="11" width="14" height="10" rx="2" />
    <path d="M8 11V8a4 4 0 0 1 8 0v3" />
  </svg>
);

export const UserIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="8" r="4" />
    <path d="M4 21a8 8 0 0 1 16 0" />
  </svg>
);

export const UsersIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="9" cy="8" r="3.5" />
    <path d="M2.5 20a6.5 6.5 0 0 1 13 0M16 4.5a3.5 3.5 0 0 1 0 7" />
  </svg>
);

export const UserPlusIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="9" cy="8" r="4" />
    <path d="M2 21a7 7 0 0 1 14 0M19 8v6M16 11h6" />
  </svg>
);

export const BellIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4z" />
    <path d="M10 21h4" />
  </svg>
);

export const MicIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="9" y="3" width="6" height="12" rx="3" />
    <path d="M5 11a7 7 0 0 0 14 0M12 18v3" />
  </svg>
);

export const NoteIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M6 3h8l4 4v14H6z" />
    <path d="M14 3v4h4M9 12h6M9 16h6" />
  </svg>
);

export const FileDocIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M6 3h8l4 4v14H6z" />
    <path d="M14 3v4h4" />
  </svg>
);

export const SearchIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="11" cy="11" r="7" />
    <path d="m20 20-4-4" />
  </svg>
);

export const FilterIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 7h10M18 7h2M4 17h2M10 17h10" />
    <circle cx="16" cy="7" r="2" />
    <circle cx="8" cy="17" r="2" />
  </svg>
);

export const FolderIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
  </svg>
);

export const CalendarIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="3" y="5" width="18" height="16" rx="3" />
    <path d="M3 10h18M8 3v4M16 3v4" />
  </svg>
);

export const ClockIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="9" />
    <path d="M12 7v5l3 2" />
  </svg>
);

export const RepeatIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 11V9a3 3 0 0 1 3-3h12l-3-3M20 13v2a3 3 0 0 1-3 3H5l3 3" />
  </svg>
);

export const MoreDotsIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="5" cy="12" r="1.2" />
    <circle cx="12" cy="12" r="1.2" />
    <circle cx="19" cy="12" r="1.2" />
  </svg>
);

export const EditIcon: React.FC<IconProps> = ({ className = 'ic sm mu', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 20h4L19 9l-4-4L4 16z" />
  </svg>
);

export const PlayIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M8 5l11 7-11 7z" />
  </svg>
);

export const PauseIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M9 5v14M15 5v14" />
  </svg>
);

export const ResetIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 12a8 8 0 1 0 3-6.2M4 4v4h4" />
  </svg>
);

export const UploadIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 16V4M7 9l5-5 5 5M5 20h14" />
  </svg>
);

export const DownloadIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 4v11M7 11l5 5 5-5M5 20h14" />
  </svg>
);

export const PinIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 17v5M8 3h8l-1 7 3 4H6l3-4z" />
  </svg>
);

export const ShieldIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z" />
  </svg>
);

export const WarningIcon: React.FC<IconProps> = ({ className = 'ic sm', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 4 3 20h18zM12 10v4M12 17h.01" />
  </svg>
);

export const ChartIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 20V10M10 20V4M16 20v-8M22 20H2" />
  </svg>
);

export const TargetIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="9" />
    <circle cx="12" cy="12" r="4" />
  </svg>
);

export const ArrowUpIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 19V5M6 11l6-6 6 6" />
  </svg>
);

export const DashboardGridIcon: React.FC<IconProps> = ({ className = 'ic lg', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="3" y="3" width="7" height="7" rx="1.5" />
    <rect x="14" y="3" width="7" height="7" rx="1.5" />
    <rect x="3" y="14" width="7" height="7" rx="1.5" />
    <rect x="14" y="14" width="7" height="7" rx="1.5" />
  </svg>
);

export const TasksCircleIcon: React.FC<IconProps> = ({ className = 'ic lg', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="9" />
    <path d="m8 12 3 3 5-6" />
  </svg>
);

export const MenuLinesIcon: React.FC<IconProps> = ({ className = 'ic lg', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 7h16M4 12h16M4 17h10" />
  </svg>
);

export const InboxIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M3 13l3-8h12l3 8v6H3z" />
    <path d="M3 13h5l1 3h6l1-3h5" />
  </svg>
);

export const ActivityPulseIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M3 12h4l3-8 4 16 3-8h4" />
  </svg>
);

export const PlugIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0zM12 17v4" />
  </svg>
);

export const LinkIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1-1" />
  </svg>
);

export const PaletteIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 3a9 9 0 1 0 0 18c1.5 0 2-1 1.5-2s0-2.5 1.5-2.5H17a4 4 0 0 0 4-4C21 6.5 17 3 12 3z" />
  </svg>
);

export const CardIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="3" y="5" width="18" height="14" rx="2" />
    <path d="M3 10h18" />
  </svg>
);

export const TrashIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13" />
  </svg>
);

export const ImageIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <rect x="3" y="5" width="18" height="14" rx="3" />
    <circle cx="9" cy="10" r="1.5" />
    <path d="m4 17 5-4 4 3 3-2 4 3" />
  </svg>
);

export const FlagIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M5 21V4M5 4h11l-2 4 2 4H5" />
  </svg>
);

export const ProviderOrbIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="8" />
    <path d="M12 4v16M4 12h16" />
  </svg>
);

export const GeminiStarIcon: React.FC<IconProps> = ({ className = 'ic', style }) => (
  <svg className={className} style={style} viewBox="0 0 24 24" aria-hidden="true">
    <path d="M12 3c1 5 4 8 9 9-5 1-8 4-9 9-1-5-4-8-9-9 5-1 8-4 9-9z" />
  </svg>
);

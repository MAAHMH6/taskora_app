import React, { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { ChevronRightIcon, FileDocIcon, MenuLinesIcon, MicIcon, PlusIcon, SearchIcon, SparkleIcon } from '../../components/Icons';
import { BackButton, EmptyState, formatShortDate } from '../../components/UI';
import { useWorkspace } from '../../context/WorkspaceContext';

export const AiInboxScreen: React.FC = () => {
  const navigate = useNavigate();
  const { aiCaptures } = useWorkspace();
  const [tab, setTab] = useState<'all' | 'text' | 'voice' | 'review' | 'unprocessed'>('all');
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');

  const reviewCount = aiCaptures.filter((c) => c.status === 'ready_to_review').length;

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return aiCaptures.filter((c) => {
      if (q && !c.raw_text.toLowerCase().includes(q)) return false;
      if (tab === 'text') return c.capture_type === 'text';
      if (tab === 'voice') return c.capture_type === 'voice';
      if (tab === 'review') return c.status === 'ready_to_review';
      if (tab === 'unprocessed') return c.status === 'unprocessed';
      return c.status !== 'discarded';
    });
  }, [aiCaptures, tab, query]);

  const highlightCapture = filtered.find((c) => c.status === 'ready_to_review');
  const otherCaptures = filtered.filter((c) => c.id !== highlightCapture?.id);

  return (
    <AppShell tab="home">
      <div className="top">
        <BackButton to="/dashboard" />
        <h1 style={{ marginLeft: 4 }}>AI Inbox</h1>
        <button type="button" className="ib" aria-label="Search" onClick={() => setSearchOpen((v) => !v)}>
          <SearchIcon />
        </button>
      </div>

      <div className="bd" style={{ paddingBottom: 168 }}>
        {searchOpen && (
          <div className="inp" style={{ minHeight: 46 }}>
            <SearchIcon className="ic sm mu" />
            <input placeholder="Search captures…" value={query} onChange={(e) => setQuery(e.target.value)} autoFocus />
          </div>
        )}

        <div className="chips">
          <button type="button" className={`chip ${tab === 'all' ? 'on' : ''}`} onClick={() => setTab('all')}>All captures</button>
          <button type="button" className={`chip ${tab === 'text' ? 'on' : ''}`} onClick={() => setTab('text')}>Text</button>
          <button type="button" className={`chip ${tab === 'voice' ? 'on' : ''}`} onClick={() => setTab('voice')}>Voice</button>
          <button type="button" className={`chip ${tab === 'review' ? 'on' : ''}`} onClick={() => setTab('review')}>
            Review {reviewCount > 0 && <b className="tag ac">{reviewCount}</b>}
          </button>
          <button type="button" className={`chip ${tab === 'unprocessed' ? 'on' : ''}`} onClick={() => setTab('unprocessed')}>Unprocessed</button>
        </div>

        {highlightCapture && (
          <Link
            className="card"
            to={`/inbox/review/${highlightCapture.id}`}
            style={{ borderColor: 'color-mix(in srgb, var(--ac) 50%, transparent)' }}
          >
            <div className="row">
              <span className="tag ac">Ready to review</span>
              <span className="sp" />
              <span className="sm mu">{formatShortDate(highlightCapture.created_at)}</span>
            </div>
            <p style={{ margin: '10px 0', fontWeight: 600 }}>"{highlightCapture.raw_text}"</p>
            <div className="row">
              <SparkleIcon className="ic sm ac" />
              <span className="sm b ac">{highlightCapture.extracted_items?.length ?? 0} tasks found</span>
              <span className="sp" />
              <ChevronRightIcon />
            </div>
          </Link>
        )}

        {filtered.length === 0 ? (
          <EmptyState
            title="AI Inbox is empty"
            subtitle="Type or speak messy thoughts below and AI will extract structured tasks for your review."
          />
        ) : (
          otherCaptures.map((c) => (
            <div
              key={c.id}
              className="card"
              style={{ cursor: 'pointer' }}
              onClick={() => navigate(`/inbox/review/${c.id}`)}
            >
              <div className="row">
                <div className="ico">
                  {c.capture_type === 'voice' ? <MicIcon /> : c.capture_type === 'file' ? <FileDocIcon /> : <MenuLinesIcon className="ic" />}
                </div>
                <div className="sp">
                  <div className="b ell">{c.raw_text || 'Captured item'}</div>
                  <div className="sm mu">
                    {c.capture_type.toUpperCase()} · {formatShortDate(c.created_at)}
                  </div>
                </div>
                <span className={`tag ${c.status === 'saved' ? 'ok' : c.status === 'ready_to_review' ? 'ac' : ''}`}>
                  {c.status === 'saved' ? 'Saved' : c.status === 'ready_to_review' ? 'Review' : 'Unprocessed'}
                </span>
              </div>
            </div>
          ))
        )}
      </div>

      <div
        className="tabwrap"
        style={{
          bottom: 88,
          height: 'auto',
          padding: '0 20px 14px',
          display: 'flex',
          gap: 10,
          pointerEvents: 'auto',
        }}
      >
        <Link className="btn sp" to="/inbox/text">
          <PlusIcon />
          Type
        </Link>
        <Link className="btn dark sp" to="/inbox/voice" style={{ border: '1px solid var(--line)' }}>
          <MicIcon />
          Speak
        </Link>
      </div>
    </AppShell>
  );
};

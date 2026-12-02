import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { FolderIcon, PinIcon, PlusIcon, SearchIcon, SparkleIcon } from '../../components/Icons';
import { BottomSheet, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';

export const NotesScreen: React.FC = () => {
  const { notes, folders, projects, createFolder } = useWorkspace();
  const { showToast } = useToast();

  const [tab, setTab] = useState<'all' | 'folders' | 'pinned' | 'archived' | 'note2task'>('all');
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [selectedFolderId, setSelectedFolderId] = useState<string | null>(null);
  const [newFolderOpen, setNewFolderOpen] = useState(false);
  const [folderName, setFolderName] = useState('');

  const projectMap = useMemo(() => new Map(projects.map((p) => [p.id, p])), [projects]);

  const filteredNotes = useMemo(() => {
    const q = query.trim().toLowerCase();
    return notes.filter((n) => {
      if (q && !n.title.toLowerCase().includes(q) && !n.content.toLowerCase().includes(q)) return false;
      if (tab === 'archived') return n.is_archived;
      if (n.is_archived) return false;
      if (tab === 'pinned') return n.is_pinned;
      if (tab === 'folders' && selectedFolderId) return n.folder_id === selectedFolderId;
      if (tab === 'note2task') return (n.checklist_items ?? []).some((c) => !c.checked) || n.content.length > 0;
      return true;
    });
  }, [notes, query, tab, selectedFolderId]);

  const pinnedNotes = filteredNotes.filter((n) => n.is_pinned);
  const otherNotes = tab === 'pinned' ? filteredNotes : filteredNotes.filter((n) => !n.is_pinned);

  const handleCreateFolder = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!folderName.trim()) return;
    await createFolder(folderName.trim());
    setFolderName('');
    setNewFolderOpen(false);
    showToast('Folder created', 'ok');
  };

  return (
    <AppShell tab="more">
      <div className="top">
        <h1>Notes</h1>
        <button type="button" className="ib" aria-label="Search" onClick={() => setSearchOpen((v) => !v)}>
          <SearchIcon />
        </button>
      </div>

      <div className="bd pb">
        {searchOpen && (
          <div className="inp" style={{ minHeight: 46 }}>
            <SearchIcon className="ic sm mu" />
            <input placeholder="Search notes…" value={query} onChange={(e) => setQuery(e.target.value)} autoFocus />
          </div>
        )}

        <div className="chips">
          <button type="button" className={`chip ${tab === 'all' ? 'on' : ''}`} onClick={() => { setTab('all'); setSelectedFolderId(null); }}>All notes</button>
          <button type="button" className={`chip ${tab === 'folders' ? 'on' : ''}`} onClick={() => setTab('folders')}>Folders</button>
          <button type="button" className={`chip ${tab === 'pinned' ? 'on' : ''}`} onClick={() => setTab('pinned')}>Pinned</button>
          <button type="button" className={`chip ${tab === 'archived' ? 'on' : ''}`} onClick={() => setTab('archived')}>Archived</button>
          <button type="button" className={`chip ${tab === 'note2task' ? 'on' : ''}`} onClick={() => setTab('note2task')}>
            <SparkleIcon className="ic sm" />
            Note-to-task
          </button>
        </div>

        {tab === 'folders' && (
          <div className="card" style={{ padding: 14 }}>
            <div className="sec" style={{ marginBottom: 10 }}>
              <span className="lab">Folders</span>
              <button type="button" className="sm ac b" style={{ background: 'transparent', border: 0, cursor: 'pointer' }} onClick={() => setNewFolderOpen(true)}>
                + New folder
              </button>
            </div>
            <div className="chips">
              <button type="button" className={`chip ${selectedFolderId === null ? 'on' : ''}`} onClick={() => setSelectedFolderId(null)}>All</button>
              {folders.map((f) => (
                <button key={f.id} type="button" className={`chip ${selectedFolderId === f.id ? 'on' : ''}`} onClick={() => setSelectedFolderId(f.id)}>
                  <FolderIcon className="ic sm" />
                  {f.name}
                </button>
              ))}
            </div>
          </div>
        )}

        {pinnedNotes.length > 0 && tab !== 'archived' && (
          <>
            <div className="lab">Pinned</div>
            {pinnedNotes.map((n) => {
              const proj = n.project_id ? projectMap.get(n.project_id) : null;
              return (
                <Link key={n.id} className="card" to={`/notes/${n.id}`} style={{ borderColor: 'color-mix(in srgb, var(--ac) 40%, transparent)' }}>
                  <div className="row">
                    <PinIcon className="ic sm ac" />
                    <span className="h2 sp ell">{n.title}</span>
                    {proj && <span className="tag ac">{proj.name}</span>}
                  </div>
                  <p className="mu sm" style={{ marginTop: 6 }}>
                    {n.content || `${(n.checklist_items ?? []).length} checklist items`}
                  </p>
                </Link>
              );
            })}
          </>
        )}

        <div className="lab">{tab === 'archived' ? 'Archived' : 'Recent'}</div>
        {otherNotes.length === 0 && pinnedNotes.length === 0 ? (
          <EmptyState
            title="No notes yet"
            subtitle="Capture ideas, meeting notes, or checklists and convert them to tasks with AI."
            action={<Link className="btn s" to="/notes/new">Create note</Link>}
          />
        ) : (
          <div className="grid2">
            {otherNotes.map((n) => {
              const proj = n.project_id ? projectMap.get(n.project_id) : null;
              return (
                <Link key={n.id} className="card" to={`/notes/${n.id}`} style={{ padding: 14 }}>
                  <div className="b ell">{n.title}</div>
                  <p className="mu sm" style={{ margin: '6px 0 10px', minHeight: 34 }}>
                    {(n.content || 'Checklist note').slice(0, 58)}
                  </p>
                  <span className="tag bl">{proj?.name || 'Personal'}</span>
                </Link>
              );
            })}
          </div>
        )}
      </div>

      <Link className="fab" to="/notes/new" aria-label="New note">
        <PlusIcon className="ic lg" />
      </Link>

      <BottomSheet open={newFolderOpen} onClose={() => setNewFolderOpen(false)} title="New folder">
        <form className="col" style={{ gap: 12 }} onSubmit={handleCreateFolder}>
          <div className="inp">
            <input placeholder="Folder name" value={folderName} onChange={(e) => setFolderName(e.target.value)} required />
          </div>
          <button type="submit" className="btn">Create folder</button>
        </form>
      </BottomSheet>
    </AppShell>
  );
};

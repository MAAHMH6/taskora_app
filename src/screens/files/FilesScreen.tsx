import React, { useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { AppShell } from '../../components/AppShell';
import { DownloadIcon, FileDocIcon, ImageIcon, MoreDotsIcon, SearchIcon, TrashIcon, UploadIcon } from '../../components/Icons';
import { BottomSheet, EmptyState } from '../../components/UI';
import { useToast } from '../../context/ToastContext';
import { useWorkspace } from '../../context/WorkspaceContext';
import type { Attachment } from '../../types/taskora';

export const FilesScreen: React.FC = () => {
  const { attachments, projects, tasks, uploadFile, deleteAttachment, getSignedFileUrl } = useWorkspace();
  const { showToast } = useToast();
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [tab, setTab] = useState<'all' | 'recent' | 'project' | 'task'>('all');
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [uploading, setUploading] = useState(false);
  const [selectedFile, setSelectedFile] = useState<Attachment | null>(null);
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);

  const projectMap = useMemo(() => new Map(projects.map((p) => [p.id, p.name])), [projects]);
  const taskMap = useMemo(() => new Map(tasks.map((t) => [t.id, t.title])), [tasks]);

  const totalBytes = attachments.reduce((acc, a) => acc + (a.size_bytes || 0), 0);
  const totalGb = (totalBytes / (1024 * 1024 * 1024)).toFixed(2);
  const pct = Math.min(100, Math.max(attachments.length > 0 ? 2 : 0, Math.round((totalBytes / (5 * 1024 * 1024 * 1024)) * 100)));

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return attachments.filter((a) => {
      if (q && !a.file_name.toLowerCase().includes(q)) return false;
      if (tab === 'project') return Boolean(a.project_id);
      if (tab === 'task') return Boolean(a.task_id);
      if (tab === 'recent') return Date.now() - new Date(a.created_at).getTime() < 7 * 86400000;
      return true;
    });
  }, [attachments, query, tab]);

  const handleUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    try {
      await uploadFile(file);
      showToast(`Uploaded ${file.name}`, 'ok');
    } catch (err) {
      showToast(err instanceof Error ? err.message : 'Upload failed', 'er');
    } finally {
      setUploading(false);
      e.target.value = '';
    }
  };

  const openActions = async (att: Attachment) => {
    setSelectedFile(att);
    const url = await getSignedFileUrl(att.storage_path);
    setPreviewUrl(url);
  };

  const formatSize = (bytes: number) => {
    if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
    return `${Math.max(1, Math.round(bytes / 1024))} KB`;
  };

  return (
    <AppShell tab="more">
      <div className="top">
        <h1>Files</h1>
        <button type="button" className="ib" aria-label="Search" onClick={() => setSearchOpen((v) => !v)}>
          <SearchIcon />
        </button>
      </div>

      <div className="bd pb">
        {searchOpen && (
          <div className="inp" style={{ minHeight: 46 }}>
            <SearchIcon className="ic sm mu" />
            <input placeholder="Search files…" value={query} onChange={(e) => setQuery(e.target.value)} autoFocus />
          </div>
        )}

        <div className="chips">
          <button type="button" className={`chip ${tab === 'all' ? 'on' : ''}`} onClick={() => setTab('all')}>All files</button>
          <button type="button" className={`chip ${tab === 'recent' ? 'on' : ''}`} onClick={() => setTab('recent')}>Recent</button>
          <button type="button" className={`chip ${tab === 'project' ? 'on' : ''}`} onClick={() => setTab('project')}>Project attachments</button>
          <button type="button" className={`chip ${tab === 'task' ? 'on' : ''}`} onClick={() => setTab('task')}>Task attachments</button>
        </div>

        <div className="card" style={{ padding: 14 }}>
          <div className="sec">
            <span className="b">Storage</span>
            <span className="sm mu">{totalGb} GB of 5 GB</span>
          </div>
          <div className="bar" style={{ marginTop: 10 }}>
            <i style={{ width: `${pct}%` }} />
          </div>
        </div>

        {filtered.length === 0 ? (
          <EmptyState
            title="No files uploaded yet"
            subtitle="Upload documents, screenshots, or project attachments securely to Supabase Storage."
            action={
              <button type="button" className="btn s" onClick={() => fileInputRef.current?.click()}>
                Upload file
              </button>
            }
          />
        ) : (
          <div className="card" style={{ padding: '4px 16px' }}>
            <div className="list">
              {filtered.map((att) => {
                const isImage = att.mime_type.startsWith('image/');
                const contextLabel = (att.task_id && taskMap.get(att.task_id)) || (att.project_id && projectMap.get(att.project_id)) || 'Workspace';
                return (
                  <div key={att.id} className="li" style={{ cursor: 'pointer' }} onClick={() => openActions(att)}>
                    <div className="ico">{isImage ? <ImageIcon /> : <FileDocIcon />}</div>
                    <div className="sp">
                      <div className="b ell">{att.file_name}</div>
                      <div className="sm mu">{contextLabel} · {formatSize(att.size_bytes)}</div>
                    </div>
                    <MoreDotsIcon className="ic sm mu" />
                  </div>
                );
              })}
            </div>
          </div>
        )}

        <div className="row">
          <span className="sm mu">Import from</span>
          <Link className="chip" to="/integrations">Google Drive</Link>
          <Link className="chip" to="/integrations">Dropbox</Link>
        </div>
      </div>

      <input ref={fileInputRef} type="file" hidden onChange={handleUpload} />
      <button
        type="button"
        className="fab"
        aria-label="Upload file"
        disabled={uploading}
        onClick={() => fileInputRef.current?.click()}
      >
        <UploadIcon className="ic lg" />
      </button>

      <BottomSheet open={Boolean(selectedFile)} onClose={() => { setSelectedFile(null); setPreviewUrl(null); }} title={selectedFile?.file_name}>
        {selectedFile && previewUrl && selectedFile.mime_type.startsWith('image/') && (
          <img src={previewUrl} alt={selectedFile.file_name} style={{ width: '100%', maxHeight: 240, objectFit: 'contain', borderRadius: 12, background: 'var(--s2)' }} />
        )}
        {previewUrl && (
          <a className="btn" href={previewUrl} download={selectedFile?.file_name} target="_blank" rel="noreferrer">
            <DownloadIcon />
            Download / Open
          </a>
        )}
        <button
          type="button"
          className="btn er"
          onClick={async () => {
            if (selectedFile) {
              await deleteAttachment(selectedFile);
              setSelectedFile(null);
              showToast('File deleted', 'ok');
            }
          }}
        >
          <TrashIcon />
          Delete file
        </button>
      </BottomSheet>
    </AppShell>
  );
};

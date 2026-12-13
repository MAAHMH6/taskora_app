import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models.dart';
import '../state/ops_store.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/attachments_section.dart';
import '../widgets/common.dart';

// ------------------------------------------------------------------ AI Inbox
class AiInboxScreen extends StatefulWidget {
  const AiInboxScreen({super.key});
  @override
  State<AiInboxScreen> createState() => _AiInboxScreenState();
}

class _AiInboxScreenState extends State<AiInboxScreen> {
  String _tab = 'all';
  String _query = '';
  bool _search = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final reviewCount = ws.aiCaptures.where((c) => c.status == 'ready_to_review').length;
    final q = _query.trim().toLowerCase();

    final filtered = ws.aiCaptures.where((c) {
      if (q.isNotEmpty && !c.rawText.toLowerCase().contains(q)) return false;
      if (_tab == 'text') return c.captureType == 'text';
      if (_tab == 'voice') return c.captureType == 'voice';
      if (_tab == 'review') return c.status == 'ready_to_review';
      return c.status != 'discarded';
    }).toList();

    return AppScaffold(
      back: true,
      backTo: '/dashboard',
      title: 'AI Inbox',
      onRefresh: ws.refreshAll,
      actions: [TIconButton(Icons.search_rounded, onTap: () => setState(() => _search = !_search))],
      dock: Row(children: [
        Expanded(flex: 2, child: TButton('Capture', icon: Icons.auto_awesome_rounded, onPressed: () => pushTo(context, '/inbox/text'))),
        const SizedBox(width: 10),
        Expanded(child: TButton('Speak', icon: Icons.mic_rounded, kind: BtnKind.dark, onPressed: () => pushTo(context, '/inbox/voice'))),
      ]),
      children: [
        if (_search) TInput(hint: 'Search captures…', icon: Icons.search_rounded, autofocus: true, onChanged: (v) => setState(() => _query = v)),
        ChipRow(children: [
          TChip('All', selected: _tab == 'all', onTap: () => setState(() => _tab = 'all')),
          TChip('Text', selected: _tab == 'text', onTap: () => setState(() => _tab = 'text')),
          TChip('Voice', selected: _tab == 'voice', onTap: () => setState(() => _tab = 'voice')),
          TChip('Review', selected: _tab == 'review', count: reviewCount, onTap: () => setState(() => _tab = 'review')),
        ]),
        if (filtered.isEmpty)
          const EmptyState(title: 'AI Inbox is empty', subtitle: 'Type or dictate messy notes below and AI will extract structured tasks.')
        else
          for (final c in filtered)
            TCard(
              borderColor: c.status == 'ready_to_review' ? p.ac.withValues(alpha: 0.5) : p.line,
              onTap: () => pushTo(context, '/inbox/review/${c.id}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Tag(c.status == 'saved' ? 'Saved' : c.status == 'ready_to_review' ? 'Ready to review' : 'Unprocessed', tone: c.status == 'saved' ? 'ok' : c.status == 'ready_to_review' ? 'ac' : 'default'),
                  const Spacer(),
                  Text(fmtShortDate(c.createdAt), style: TText.sm(p)),
                ]),
                const SizedBox(height: 8),
                Text(c.rawText.isEmpty ? 'Captured item' : c.rawText, maxLines: 3, overflow: TextOverflow.ellipsis, style: TText.b(p)),
                const SizedBox(height: 6),
                Text('${c.drafts.length} tasks found', style: TText.sm(p).copyWith(color: p.ac)),
              ]),
            ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Unified Capture (Conversation + Voice)
class TextCaptureScreen extends StatefulWidget {
  const TextCaptureScreen({super.key, this.autoListen = false});
  final bool autoListen;
  @override
  State<TextCaptureScreen> createState() => _TextCaptureScreenState();
}

class _TextCaptureScreenState extends State<TextCaptureScreen> {
  final _text = TextEditingController();
  final _speech = SpeechToText();
  bool _recording = false;
  bool _speechReady = false;
  String _baseText = '';
  int _secs = 0;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.autoListen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleRec());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speech.stop();
    _text.dispose();
    super.dispose();
  }

  Future<void> _toggleRec() async {
    if (_recording) {
      _timer?.cancel();
      await _speech.stop();
      if (mounted) setState(() => _recording = false);
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted && _recording) {
            _timer?.cancel();
            setState(() => _recording = false);
          }
        },
        onError: (e) {
          if (mounted) {
            _timer?.cancel();
            setState(() => _recording = false);
            showToast('Mic: ${e.errorMsg}', tone: 'wn');
          }
        },
      );
    }
    if (!_speechReady) {
      showToast('Speech mic unavailable — type or paste conversation below', tone: 'wn');
      return;
    }
    _baseText = _text.text.trim();
    setState(() {
      _recording = true;
      _secs = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secs++);
    });
    await _speech.listen(
      onResult: (res) {
        if (!mounted) return;
        final spoken = res.recognizedWords.trim();
        if (spoken.isEmpty) return;
        final combined = _baseText.isEmpty ? spoken : '$_baseText $spoken';
        _text.text = combined;
        _text.selection = TextSelection.fromPosition(TextPosition(offset: combined.length));
      },
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation),
    );
  }

  Future<void> _saveAsNote() async {
    _timer?.cancel();
    await _speech.stop();
    if (mounted) setState(() => _recording = false);
    final raw = _text.text.trim();
    if (raw.isEmpty) {
      showToast('Capture a conversation or note first', tone: 'er');
      return;
    }
    setState(() => _busy = true);
    try {
      final firstLine = raw.split('\n').first.trim();
      final title = firstLine.length > 42 ? '${firstLine.substring(0, 42)}…' : firstLine;
      await context.read<WorkspaceStore>().saveNote(title: title, content: raw);
      showToast('Saved to Notes', tone: 'ok');
      if (mounted) goTo(context, '/notes');
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _extract() async {
    _timer?.cancel();
    await _speech.stop();
    if (mounted) setState(() => _recording = false);
    final raw = _text.text.trim();
    if (raw.isEmpty) {
      showToast('Speak or enter a conversation first', tone: 'er');
      return;
    }
    setState(() => _busy = true);
    try {
      final ws = context.read<WorkspaceStore>();
      final (data, err) = await ws.invokeFn('ai-gateway', {'mode': 'extract', 'workspaceId': ws.wsId, 'providerId': ws.activeProviderId, 'text': raw});
      List<TaskDraft> drafts;
      var used = ws.activeProviderId;
      final rawList = asMapList(data?['tasks']);
      if (err == null && rawList.isNotEmpty) {
        used = asStr(data?['providerUsed'], used);
        drafts = [for (var i = 0; i < rawList.length; i++) TaskDraft.fromJson(rawList[i], i)];
      } else {
        drafts = parseCaptureLocally(raw);
        showToast(err != null ? 'Extracted with smart local parser' : 'Tasks extracted for review', tone: 'info');
      }
      final cap = await ws.createAICapture(
        captureType: _secs > 0 || widget.autoListen ? 'voice' : 'text',
        rawText: raw,
        status: 'ready_to_review',
        drafts: drafts,
        providerId: used,
      );
      if (!mounted) return;
      pushTo(context, cap != null ? '/inbox/review/${cap.id}' : '/inbox');
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final mm = (_secs ~/ 60).toString().padLeft(2, '0');
    final ss = (_secs % 60).toString().padLeft(2, '0');
    return AppScaffold(
      back: true,
      backTo: '/inbox',
      title: 'Capture',
      dock: Row(children: [
        Expanded(child: TButton('Save Note', kind: BtnKind.dark, icon: Icons.note_add_outlined, onPressed: _busy ? null : _saveAsNote)),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: TButton(_busy ? 'Extracting…' : 'Extract tasks', icon: Icons.auto_awesome_rounded, loading: _busy, onPressed: _extract)),
      ]),
      children: [
        TCard(
          glass: true,
          borderColor: _recording ? p.er.withValues(alpha: 0.6) : null,
          onTap: _toggleRec,
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: _recording ? p.er : p.ac, shape: BoxShape.circle),
              child: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, color: _recording ? Colors.white : p.onac, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_recording ? 'Listening to conversation · $mm:$ss' : 'Capture live conversation', style: TText.b(p)),
                Text(_recording ? 'Tap to stop mic and review' : 'Tap mic to speak, or type/paste below', style: TText.sm(p)),
              ]),
            ),
            Tag(_recording ? 'LIVE' : 'MIC', tone: _recording ? 'er' : 'ac'),
          ]),
        ),
        TInput(
          controller: _text,
          label: 'Conversation & Notes',
          hint: 'Speak, type, or paste a conversation… e.g. "We need to finalize the Q2 pitch by Thursday and follow up with Sara tomorrow."',
          minLines: 8,
          maxLines: 14,
          autofocus: !widget.autoListen,
        ),
        Text('Using ${ws.activeProviderName}', style: TText.sm(p)),
      ],
    );
  }
}

class VoiceCaptureScreen extends StatelessWidget {
  const VoiceCaptureScreen({super.key});
  @override
  Widget build(BuildContext context) => const TextCaptureScreen(autoListen: true);
}

// ------------------------------------------------------------------ Extraction Review
class ExtractionReviewScreen extends StatefulWidget {
  const ExtractionReviewScreen({super.key, this.captureId});
  final String? captureId;
  @override
  State<ExtractionReviewScreen> createState() => _ExtractionReviewScreenState();
}

class _ExtractionReviewScreenState extends State<ExtractionReviewScreen> {
  List<TaskDraft> _drafts = [];
  String? _loadedId;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ws = context.read<WorkspaceStore>();
    final cap = widget.captureId != null ? ws.aiCaptures.where((c) => c.id == widget.captureId).firstOrNull : ws.aiCaptures.where((c) => c.status == 'ready_to_review').firstOrNull;
    if (cap != null && cap.id != _loadedId) {
      _loadedId = cap.id;
      _drafts = cap.drafts.map((d) => TaskDraft(id: d.id, selected: d.selected, title: d.title, dueDate: d.dueDate, dueLabel: d.dueLabel, priority: d.priority, projectName: d.projectName, subtasks: List.of(d.subtasks))).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final cap = widget.captureId != null ? ws.aiCaptures.where((c) => c.id == widget.captureId).firstOrNull : ws.aiCaptures.where((c) => c.status == 'ready_to_review').firstOrNull;
    final selected = _drafts.where((d) => d.selected).length;

    return AppScaffold(
      back: true,
      backTo: '/inbox',
      title: 'Review before saving',
      dock: _drafts.isEmpty
          ? null
          : Row(children: [
              Expanded(child: TButton('Discard', kind: BtnKind.dark, onPressed: () async {
                if (cap != null) await ws.updateAICapture(cap.id, {'status': 'discarded'});
                if (context.mounted) goBack(context, '/inbox');
              })),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TButton(_saving ? 'Saving…' : 'Save $selected tasks', loading: _saving, onPressed: () async {
                  final chosen = _drafts.where((d) => d.selected).toList();
                  if (chosen.isEmpty) {
                    showToast('Select at least one task', tone: 'info');
                    return;
                  }
                  setState(() => _saving = true);
                  try {
                    for (final item in chosen) {
                      final proj = ws.projects.where((pr) => pr.name.toLowerCase() == item.projectName.toLowerCase()).firstOrNull;
                      final dt = item.dueDate != null ? DateTime.tryParse(item.dueDate!) : null;
                      await ws.createTask(title: item.title, priority: item.priority, dueDate: dt == null ? null : DateTime(dt.year, dt.month, dt.day, 17), projectId: proj?.id, subtasks: item.subtasks);
                    }
                    if (cap != null) await ws.updateAICapture(cap.id, {'status': 'saved', 'extracted_items': _drafts.map((d) => d.toJson()).toList()});
                    showToast('Saved ${chosen.length} tasks', tone: 'ok');
                    if (context.mounted) goTo(context, '/tasks');
                  } catch (e) {
                    showToast(e.toString(), tone: 'er');
                  } finally {
                    if (mounted) setState(() => _saving = false);
                  }
                }),
              ),
            ]),
      children: [
        if (_drafts.isEmpty)
          const EmptyState(title: 'Nothing to review', subtitle: 'Capture text or voice in AI Inbox to extract tasks.')
        else ...[
          Text('Found ${_drafts.length} tasks. Nothing is saved until you confirm.', style: TText.sm(p)),
          for (final item in _drafts)
            TCard(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TCheck(checked: item.selected, onTap: () => setState(() => item.selected = !item.selected)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, style: TText.b(p)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Tag(item.dueLabel, tone: 'bl'),
                      Tag(capitalize(item.priority), tone: priorityTone(item.priority)),
                      Tag(item.projectName, tone: 'ac'),
                    ]),
                  ]),
                ),
                IconButton(
                  icon: Icon(Icons.edit_outlined, color: p.mu, size: 20),
                  onPressed: () {
                    final c = TextEditingController(text: item.title);
                    showTSheet(context, title: 'Edit extracted task', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TInput(controller: c, label: 'Title'),
                      const SizedBox(height: 14),
                      TButton('Update', onPressed: () {
                        setState(() => item.title = c.text.trim().isEmpty ? item.title : c.text.trim());
                        Navigator.pop(ctx);
                      }),
                    ]));
                  },
                ),
              ]),
            ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ Notes
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _query = '';
  bool _search = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final q = _query.trim().toLowerCase();
    final list = ws.notes.where((n) => q.isEmpty || n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q)).toList();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Notes',
      onRefresh: ws.refreshAll,
      actions: [TIconButton(Icons.search_rounded, onTap: () => setState(() => _search = !_search))],
      fab: TFab(onTap: () => pushTo(context, '/notes/new')),
      children: [
        if (_search) TInput(hint: 'Search notes…', icon: Icons.search_rounded, autofocus: true, onChanged: (v) => setState(() => _query = v)),
        if (list.isEmpty)
          EmptyState(title: 'No notes yet', subtitle: 'Capture ideas, meeting notes, and summaries.', icon: Icons.note_alt_outlined, action: TButton('New note', small: true, expand: false, onPressed: () => pushTo(context, '/notes/new')))
        else
          for (final n in list)
            TCard(
              onTap: () => pushTo(context, '/notes/${n.id}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (n.isPinned) ...[Icon(Icons.push_pin_rounded, size: 15, color: p.ac), const SizedBox(width: 6)],
                  Expanded(
                    child: Text(
                      context.watch<OpsStore>().emojiForNote(n.id).isEmpty
                          ? n.title
                          : '${context.watch<OpsStore>().emojiForNote(n.id)} ${n.title}',
                      style: TText.b(p),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(fmtShortDate(n.updatedAt), style: TText.sm(p)),
                ]),
                if (n.content.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(n.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: TText.sm(p))),
              ]),
            ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Note Editor
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.noteId});
  final String? noteId;
  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _pinned = false;
  String _emoji = '';
  String? _summary;
  bool _loaded = false;
  bool _saving = false;
  bool _summarizing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded && widget.noteId != null) {
      final note = context.read<WorkspaceStore>().notes.where((n) => n.id == widget.noteId).firstOrNull;
      if (note != null) {
        _title.text = note.title;
        _body.text = note.content;
        _pinned = note.isPinned;
        _summary = note.aiSummary;
        _emoji = context.read<OpsStore>().emojiForNote(note.id);
      }
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await context.read<WorkspaceStore>().saveNote(id: widget.noteId, title: _title.text.trim().isEmpty ? 'Untitled note' : _title.text.trim(), content: _body.text, isPinned: _pinned, aiSummary: _summary);
      if (saved != null && mounted) {
        await context.read<OpsStore>().setNoteEmoji(saved.id, _emoji);
      }
      showToast('Note saved', tone: 'ok');
      if (mounted) goBack(context, '/notes');
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/notes',
      title: widget.noteId == null ? 'New note' : 'Edit note',
      actions: [
        TIconButton(_pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, onTap: () => setState(() => _pinned = !_pinned)),
        if (widget.noteId != null)
          TIconButton(Icons.delete_outline_rounded, onTap: () async {
            if (await confirmDialog(context, title: 'Delete note', message: 'Remove this note?', confirm: 'Delete', danger: true)) {
              await ws.deleteNote(widget.noteId!);
              if (context.mounted) goBack(context, '/notes');
            }
          }),
      ],
      dock: Row(children: [
        Expanded(
          child: TButton(_summarizing ? 'Summarizing…' : 'AI Summarize', icon: Icons.auto_awesome_rounded, kind: BtnKind.dark, loading: _summarizing, onPressed: () async {
            setState(() => _summarizing = true);
            final (data, err) = await ws.invokeFn('ai-gateway', {'mode': 'summarize_note', 'title': _title.text, 'content': _body.text});
            setState(() => _summarizing = false);
            if (err != null) {
              showToast(err, tone: 'er');
            } else {
              setState(() => _summary = asStr(data?['summary']));
            }
          }),
        ),
        const SizedBox(width: 10),
        Expanded(child: TButton(_saving ? 'Saving…' : 'Save note', loading: _saving, onPressed: _save)),
      ]),
      children: [
        TInput(controller: _title, label: 'Title', hint: 'Note title'),
        const FieldLabel('Note Icon / Emoji'),
        ChipRow(children: [
          TChip('None', selected: _emoji.isEmpty, onTap: () => setState(() => _emoji = '')),
          for (final em in ['📝', '💡', '📋', '🧠', '📌', '🔒', '💼', '🎯', '📚', '✨', '📊', '🗂️'])
            TChip(em, selected: _emoji == em, onTap: () => setState(() => _emoji = em)),
        ]),
        if (_summary != null && _summary!.isNotEmpty)
          TCard(borderColor: p.ac.withValues(alpha: 0.5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('AI SUMMARY', style: TText.lab(p).copyWith(color: p.ac)), const SizedBox(height: 6), Text(_summary!, style: TText.body(p))])),
        TInput(controller: _body, label: 'Content', hint: 'Write anything…', minLines: 10, maxLines: 20),
        if (widget.noteId != null)
          AttachmentsSection(noteId: widget.noteId!)
        else
          TCard(color: p.s2, child: Text('Save this note first to attach files.', style: TText.sm(p))),
      ],
    );
  }
}

// ------------------------------------------------------------------ Files
class FilesScreen extends StatelessWidget {
  const FilesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Files',
      onRefresh: ws.refreshAll,
      fab: TFab(icon: Icons.upload_file_rounded, onTap: () => pickAndUploadFile(context)),
      children: [
        if (ws.attachments.isEmpty)
          EmptyState(
            title: 'No uploaded files',
            subtitle: 'Upload files here or attach them inside Tasks, Projects, and Notes.',
            icon: Icons.folder_copy_outlined,
            action: TButton('Upload file', small: true, expand: false, onPressed: () => pickAndUploadFile(context)),
          )
        else
          ListCard(children: [
            for (final a in ws.attachments)
              ListRow(
                icon: Icons.insert_drive_file_outlined,
                title: asStr(a['file_name'], 'Attachment'),
                subtitle: '${((asInt(a['size_bytes'])) / 1024).toStringAsFixed(1)} KB · ${asStr(a['mime_type'])}',
                trailing: IconButton(icon: Icon(Icons.delete_outline_rounded, color: p.mu), onPressed: () => ws.deleteAttachment(a)),
                onTap: () => openAttachment(context, ws, a),
              ),
          ]),
      ],
    );
  }
}

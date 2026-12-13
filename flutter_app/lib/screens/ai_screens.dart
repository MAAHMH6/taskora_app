import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models.dart';
import '../state/auth_state.dart';
import '../state/ops_store.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/common.dart';

String _buildFullAppContext(WorkspaceStore ws, OpsStore ops, {bool includeSheetsAndConnectors = false, String githubSummary = ''}) {
  final wsName = asStr(ws.activeWorkspace?['name'], 'Personal Workspace');
  final openTasks = ws.tasks.where((t) => !t.isCompleted).toList();
  final overdueCount = openTasks.where((t) => t.isOverdue).length;
  final doneCount = ws.tasks.where((t) => t.isCompleted).length;
  final projLines = ws.projects.take(12).map((p) {
    final total = ws.tasks.where((t) => t.projectId == p.id).length;
    final done = ws.tasks.where((t) => t.projectId == p.id && t.isCompleted).length;
    return '- ${p.name} ($done/$total done)';
  }).join('\n');
  final taskLines = openTasks.take(25).map((t) {
    final due = t.dueDate == null ? 'no due date' : fmtShortDate(t.dueDate);
    final proj = ws.projectById(t.projectId)?.name ?? 'No project';
    return '- ${t.title} [${t.priority}, $due, $proj]';
  }).join('\n');
  final noteLines = ws.notes.take(8).map((n) => '- ${n.title}: ${n.content.replaceAll('\n', ' ').trim()}').join('\n');
  final eventLines = ws.events.take(8).map((e) => '- ${e.title} (${fmtDateTime(e.startAt)})').join('\n');

  final extra = StringBuffer();
  if (includeSheetsAndConnectors) {
    final connectedIntegrations = ws.integrations.where((i) => i['status'] == 'connected').map((i) {
      final name = asStr(i['display_name'], asStr(i['provider_key']));
      final cfg = i['config'] is Map ? Map<String, dynamic>.from(i['config'] as Map) : <String, dynamic>{};
      final ep = asStr(cfg['endpoint']);
      final hasTok = asStr(cfg['token']).isNotEmpty;
      if (ep.isEmpty && !hasTok) return name;
      final parts = <String>[
        if (ep.isNotEmpty) ep,
        if (hasTok) 'token configured',
      ];
      return '$name (${parts.join(', ')})';
    }).toList();
    final connectedLlms = ws.aiProviders.where((p) => ws.isProviderConnected(asStr(p['id']))).map((p) => asStr(p['name'])).toList();
    final sheetRows = ws.tasks.take(15).map((t) => '${t.title} | ${t.status} | ${t.priority} | ${ws.projectById(t.projectId)?.name ?? 'No project'}').join('\n');
    extra.writeln('Connected Integrations: ${connectedIntegrations.isEmpty ? 'None' : connectedIntegrations.join(', ')}');
    if (githubSummary.isNotEmpty) extra.writeln(githubSummary);
    extra.writeln('Connected LLM Providers: ${connectedLlms.isEmpty ? 'Keyless Free AI' : connectedLlms.join(', ')}');
    extra.writeln('Task Sheet View:\n${sheetRows.isEmpty ? 'Empty' : sheetRows}');
  }

  return '''
Workspace: $wsName (${ws.members.length} members)
Summary: ${openTasks.length} open tasks ($overdueCount overdue), $doneCount completed, ${ws.projects.length} projects, ${ws.notes.length} notes, ${ws.focusSessions.length} focus sessions.
Business Plus Ops: ${ops.leads.length} CRM leads, ${ops.goals.length} goals, ${ops.bugs.length} bugs, ${ops.invoices.length} invoices, ${ops.pendingApprovalCount} pending approvals.
Projects:
${projLines.isEmpty ? 'None' : projLines}
Open Tasks:
${taskLines.isEmpty ? 'None' : taskLines}
Recent Notes:
${noteLines.isEmpty ? 'None' : noteLines}
Upcoming Events:
${eventLines.isEmpty ? 'None' : eventLines}
$extra''';
}

// ------------------------------------------------------------------ AI Assistant
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.taskId});
  final String? taskId;
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _speech = SpeechToText();
  String _mode = 'chat';
  String? _convId;
  List<JsonMap> _messages = [];
  bool _sending = false;
  bool _listening = false;
  bool _speechReady = false;
  String _voiceBase = '';
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    if (widget.taskId != null) {
      _mode = 'task';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final t = context.read<WorkspaceStore>().taskById(widget.taskId);
        if (t != null && _input.text.isEmpty) _input.text = 'Help me break down and plan "${t.title}"';
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _initConv());
  }

  void _initConv() {
    final ws = context.read<WorkspaceStore>();
    if (_convId == null && ws.aiConversations.isNotEmpty) {
      _loadMessages(asStr(ws.aiConversations.first['id']));
    }
  }

  Future<void> _loadMessages(String convId) async {
    setState(() => _convId = convId);
    try {
      final rows = await context.read<WorkspaceStore>().sb.from('ai_messages').select().eq('conversation_id', convId).order('created_at', ascending: true);
      if (mounted) setState(() => _messages = List<JsonMap>.from(rows));
    } catch (_) {}
  }

  Future<String?> _newConversation() async {
    final ws = context.read<WorkspaceStore>();
    final uid = context.read<AuthStore>().user?.id;
    if (uid == null || ws.wsId == null) return null;
    try {
      final row = await ws.sb.from('ai_conversations').insert({
        'user_id': uid,
        'workspace_id': ws.wsId,
        'title': 'New Chat · ${fmtTime(DateTime.now())}',
        'context_type': _mode,
        'context_entity_id': widget.taskId,
        'provider_id': ws.activeProviderId,
        'model_slug': asStr(ws.aiPreferences?['default_model_slug'], 'auto-free'),
      }).select().single();
      await ws.refreshAll();
      final id = asStr(row['id']);
      setState(() {
        _convId = id;
        _messages = [];
      });
      return id;
    } catch (_) {
      return null;
    }
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted && _listening) {
            setState(() => _listening = false);
          }
        },
      );
    }
    if (!_speechReady) {
      showToast('Mic unavailable — type your message', tone: 'wn');
      return;
    }
    _voiceBase = _input.text.trim();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (res) {
        if (!mounted) return;
        final spoken = res.recognizedWords.trim();
        if (spoken.isEmpty) return;
        final combined = _voiceBase.isEmpty ? spoken : '$_voiceBase $spoken';
        _input.text = combined;
        _input.selection = TextSelection.fromPosition(TextPosition(offset: combined.length));
      },
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation),
    );
  }

  void _stopGenerating() {
    _reqSeq++;
    setState(() => _sending = false);
    showToast('Stopped response', tone: 'info');
  }

  Future<void> _send({String? overrideText, int? replaceFromIndex}) async {
    final text = (overrideText ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
    }
    final ws = context.read<WorkspaceStore>();
    final ops = context.read<OpsStore>();
    final uid = context.read<AuthStore>().user?.id;
    if (uid == null || ws.wsId == null) return;

    final seq = ++_reqSeq;
    setState(() => _sending = true);
    if (overrideText == null) _input.clear();

    final convId = _convId ?? await _newConversation();
    if (convId == null) {
      if (mounted) setState(() => _sending = false);
      showToast('Could not start conversation', tone: 'er');
      return;
    }

    final isFirstMsg = _messages.isEmpty;
    try {
      if (replaceFromIndex != null && replaceFromIndex >= 0 && replaceFromIndex < _messages.length) {
        _messages = _messages.sublist(0, replaceFromIndex);
      }
      final uMsg = await ws.sb.from('ai_messages').insert({'conversation_id': convId, 'user_id': uid, 'role': 'user', 'content': text}).select().single();
      if (!mounted || seq != _reqSeq) return;
      setState(() => _messages.add(uMsg));

      if (isFirstMsg) {
        ws.generateChatTitle(text).then((title) {
          if (mounted && title.isNotEmpty) ws.renameConversation(convId, title);
        });
      }

      final ghSummary = await ws.fetchConnectedGitHubSummary();
      if (!mounted || seq != _reqSeq) return;
      final history = _messages.reversed.take(8).toList().reversed.map((m) => {'role': m['role'] == 'assistant' ? 'assistant' : 'user', 'content': m['content']}).toList();
      final (aiRes, err) = await ws.invokeFn('ai-gateway', {
        'mode': 'chat',
        'workspaceId': ws.wsId,
        'conversationId': convId,
        'contextType': _mode,
        'providerId': ws.activeProviderId,
        'modelSlug': ws.aiPreferences?['default_model_slug'],
        'message': text,
        'history': history,
        'appContext': _buildFullAppContext(ws, ops, includeSheetsAndConnectors: true, githubSummary: ghSummary),
      });

      if (!mounted || seq != _reqSeq) return;

      var reply = aiRes?['reply']?.toString();
      final summary = aiRes?['contextSummary']?.toString() ?? 'Read ${ws.projects.length} projects, ${ws.tasks.length} tasks';
      final actionReq = aiRes?['actionRequest'];
      final actionReqId = actionReq is Map ? actionReq['id']?.toString() : null;

      if (err != null || reply == null || reply.isEmpty) {
        reply = (err ?? '').contains('NO_PROVIDER')
            ? 'No AI API key is configured yet. Open LLM Connected to connect a free provider.'
            : 'Workspace snapshot: ${ws.projects.length} projects and ${ws.tasks.where((t) => !t.isCompleted).length} open tasks. (${err ?? 'Connect an AI key in LLM Connected for live reasoning.'})';
      }

      final aMsg = await ws.sb.from('ai_messages').insert({
        'conversation_id': convId,
        'user_id': uid,
        'role': 'assistant',
        'content': reply,
        'context_summary': summary,
        'action_request_id': actionReqId,
        'tokens_used': asInt(aiRes?['tokensUsed']),
      }).select().single();
      if (!mounted || seq != _reqSeq) return;
      setState(() => _messages.add(aMsg));
      if (actionReq != null) await ws.refreshAll();
    } catch (e) {
      if (seq == _reqSeq) showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted && seq == _reqSeq) setState(() => _sending = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
      });
    }
  }

  void _editMessage(int idx) {
    final m = _messages[idx];
    final ctrl = TextEditingController(text: asStr(m['content']));
    showTSheet(context, title: 'Edit message', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: ctrl, maxLines: 4, autofocus: true),
      const SizedBox(height: 14),
      TButton('Save & Resend', onPressed: () {
        final t = ctrl.text.trim();
        Navigator.pop(ctx);
        if (t.isNotEmpty) _send(overrideText: t, replaceFromIndex: idx);
      }),
    ]));
  }

  void _regenerateReply(int assistantIdx) {
    for (var i = assistantIdx - 1; i >= 0; i--) {
      if (_messages[i]['role'] == 'user') {
        final prompt = asStr(_messages[i]['content']);
        _send(overrideText: prompt, replaceFromIndex: i);
        return;
      }
    }
  }

  void _renameChatDialog(WorkspaceStore ws, String convId, String currentTitle) {
    final ctrl = TextEditingController(text: currentTitle);
    showTSheet(context, title: 'Rename Chat', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: ctrl, label: 'Chat name', autofocus: true),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: TButton('Auto-Name (AI)', kind: BtnKind.dark, icon: Icons.auto_awesome_rounded, onPressed: () async {
            final seed = _messages.isNotEmpty ? asStr(_messages.first['content']) : currentTitle;
            final gen = await ws.generateChatTitle(seed);
            ctrl.text = gen;
          }),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TButton('Save', onPressed: () async {
            await ws.renameConversation(convId, ctrl.text);
            if (ctx.mounted) Navigator.pop(ctx);
            showToast('Chat renamed', tone: 'ok');
          }),
        ),
      ]),
    ]));
  }

  @override
  void dispose() {
    _speech.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final pendingReq = ws.aiActionRequests.where((r) => r.status == 'pending').length;
    final activeConv = ws.aiConversations.where((c) => asStr(c['id']) == _convId).firstOrNull;
    final convTitle = asStr(activeConv?['title'], '');

    return AppScaffold(
      tab: 'ai',
      titleWidget: GestureDetector(
        onTap: () => pushTo(context, '/ai/providers'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 24, height: 24, decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(8)), child: Icon(Icons.auto_awesome_rounded, size: 15, color: p.onac)),
            const SizedBox(width: 8),
            Flexible(child: Text(ws.activeProviderName, overflow: TextOverflow.ellipsis, style: TText.b(p).copyWith(fontSize: 14))),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 18, color: p.mu),
          ]),
        ),
      ),
      actions: [
        TIconButton(Icons.history_rounded, tooltip: 'Conversations', onTap: () {
          showTSheet(context, title: 'Conversations', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TButton('New conversation', icon: Icons.add_rounded, small: true, onPressed: () async {
              Navigator.pop(ctx);
              await _newConversation();
            }),
            const SizedBox(height: 12),
            for (final c in ws.aiConversations)
              ListRow(
                icon: Icons.chat_bubble_outline_rounded,
                title: asStr(c['title'], 'Chat'),
                subtitle: asStr(c['context_type']),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  TIconButton(Icons.edit_outlined, tooltip: 'Rename', onTap: () {
                    Navigator.pop(ctx);
                    _renameChatDialog(ws, asStr(c['id']), asStr(c['title'], 'Chat'));
                  }),
                  const SizedBox(width: 4),
                  TIconButton(Icons.delete_outline_rounded, tooltip: 'Delete', onTap: () async {
                    final cid = asStr(c['id']);
                    await ws.deleteConversation(cid);
                    if (_convId == cid) setState(() { _convId = null; _messages = []; });
                    if (ctx.mounted) Navigator.pop(ctx);
                    showToast('Chat deleted', tone: 'ok');
                  }),
                ]),
                onTap: () {
                  Navigator.pop(ctx);
                  _loadMessages(asStr(c['id']));
                },
              ),
          ]));
        }),
        TIconButton(Icons.shield_outlined, badge: pendingReq > 0, tooltip: 'Approve AI Actions', onTap: () => pushTo(context, '/ai/approve')),
      ],
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(children: [
            Expanded(
              child: ChipRow(children: [
                for (final m in ['chat', 'task', 'project', 'notes'])
                  TChip(capitalize(m), selected: _mode == m, onTap: () => setState(() => _mode = m)),
              ]),
            ),
            if (_convId != null && convTitle.isNotEmpty) ...[
              const SizedBox(width: 8),
              TChip(convTitle, icon: Icons.edit_outlined, selected: false, onTap: () => _renameChatDialog(ws, _convId!, convTitle)),
            ],
          ]),
        ),
        Expanded(
          child: _messages.isEmpty
              ? ListView(padding: const EdgeInsets.all(20), children: [
                  TCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Ask Taskora AI anything', style: TText.h2(p)),
                      const SizedBox(height: 6),
                      Text('I can see all your projects, tasks, notes, calendar & Business Plus ops.', style: TText.sm(p)),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final prompt in ['What should I focus on today?', 'Summarize my overdue tasks', 'Plan a 2-hour sprint'])
                          Tag(prompt, tone: 'ac', onTap: () {
                            _input.text = prompt;
                            _send();
                          }),
                      ]),
                    ]),
                  ),
                ])
              : ListView.separated(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    if (i >= _messages.length) {
                      return Align(alignment: Alignment.centerLeft, child: TCard(padding: const EdgeInsets.all(14), child: Text('Thinking…', style: TText.sm(p).copyWith(color: p.ac))));
                    }
                    final m = _messages[i];
                    final isUser = m['role'] == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUser ? p.ac : p.s1,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isUser ? p.ac : p.line),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(asStr(m['content']), style: TextStyle(color: isUser ? p.onac : p.tx, fontWeight: FontWeight.w600, height: 1.4)),
                          const SizedBox(height: 6),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            if (isUser)
                              GestureDetector(
                                onTap: _sending ? null : () => _editMessage(i),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.edit_outlined, size: 14, color: p.onac.withValues(alpha: 0.78)),
                                  const SizedBox(width: 4),
                                  Text('Edit', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.onac.withValues(alpha: 0.78))),
                                ]),
                              )
                            else
                              GestureDetector(
                                onTap: _sending ? null : () => _regenerateReply(i),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.refresh_rounded, size: 14, color: p.mu),
                                  const SizedBox(width: 4),
                                  Text('Regenerate', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.mu)),
                                ]),
                              ),
                          ]),
                          if (!isUser && m['action_request_id'] != null) ...[
                            const SizedBox(height: 10),
                            TButton('Review proposed actions', small: true, onPressed: () => pushTo(context, '/ai/approve/${m['action_request_id']}')),
                          ],
                        ]),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.line))),
          child: Row(children: [
            TIconButton(_listening ? Icons.stop_rounded : Icons.mic_rounded, tooltip: 'Voice input', onTap: _toggleMic),
            const SizedBox(width: 8),
            Expanded(child: TInput(controller: _input, hint: _listening ? 'Listening…' : 'Ask Taskora AI…', onSubmitted: (_) => _send())),
            const SizedBox(width: 8),
            if (_sending)
              TIconButton(Icons.stop_circle_rounded, tooltip: 'Stop', onTap: _stopGenerating)
            else
              TIconButton(Icons.arrow_upward_rounded, tooltip: 'Send', onTap: () => _send()),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ AI Planner
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  String _planType = 'daily';
  bool _generating = false;
  bool _accepting = false;
  List<JsonMap> _blocks = [];
  String _summary = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_blocks.isEmpty) _buildFallback();
  }

  void _buildFallback() {
    final ws = context.read<WorkspaceStore>();
    final open = ws.tasks.where((t) => !t.isCompleted).take(5).toList();
    const hours = ['09:30', '11:00', '14:00', '15:30', '17:00'];
    _blocks = [
      for (var i = 0; i < open.length; i++)
        {
          'time': hours[i],
          'duration_minutes': open[i].estimatedMinutes,
          'task_id': open[i].id,
          'title': open[i].title,
          'project': ws.projectById(open[i].projectId)?.name ?? 'Personal',
          'tag': open[i].isOverdue ? 'Overdue' : capitalize(open[i].priority),
          'tag_tone': open[i].isOverdue ? 'er' : priorityTone(open[i].priority),
        },
    ];
    _summary = 'Balanced ${_blocks.length} active tasks around your calendar availability.';
  }

  Future<void> _generate(String type) async {
    setState(() {
      _planType = type;
      _generating = true;
    });
    final ws = context.read<WorkspaceStore>();
    final (data, err) = await ws.invokeFn('ai-gateway', {'mode': 'plan', 'workspaceId': ws.wsId, 'planType': type});
    if (!mounted) return;
    setState(() => _generating = false);
    final plan = data?['plan'];
    if (err == null && plan is Map && asMapList(plan['blocks']).isNotEmpty) {
      setState(() {
        _blocks = asMapList(plan['blocks']);
        _summary = asStr(plan['summary'], _summary);
      });
      showToast('AI schedule generated', tone: 'ok');
    } else {
      setState(() => _buildFallback());
      if (err != null) showToast('Built schedule from local task priorities', tone: 'info');
    }
  }

  Future<void> _accept() async {
    final ws = context.read<WorkspaceStore>();
    final uid = context.read<AuthStore>().user?.id;
    if (uid == null || ws.wsId == null) return;
    setState(() => _accepting = true);
    final now = DateTime.now();
    try {
      for (final b in _blocks) {
        final parts = asStr(b['time'], '09:30').split(':');
        final start = DateTime(now.year, now.month, now.day, int.tryParse(parts[0]) ?? 9, int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
        final end = start.add(Duration(minutes: asInt(b['duration_minutes'], 45)));
        await ws.createEvent(title: asStr(b['title'], 'Focus block'), eventType: 'task_block', taskId: b['task_id']?.toString(), startAt: start, endAt: end);
      }
      await ws.sb.from('ai_plans').insert({'user_id': uid, 'workspace_id': ws.wsId, 'plan_type': _planType, 'plan_date': dateOnlyIso(now), 'summary': _summary, 'blocks_json': _blocks, 'status': 'accepted'});
      await ws.refreshAll();
      showToast('Plan added to calendar!', tone: 'ok');
      if (mounted) goTo(context, '/calendar');
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppScaffold(
      back: true,
      backTo: '/dashboard',
      title: 'AI Daily Planner',
      dock: Row(children: [
        Expanded(child: TButton(_generating ? 'Generating…' : 'Regenerate', kind: BtnKind.dark, loading: _generating, onPressed: () => _generate(_planType))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: TButton(_accepting ? 'Applying…' : 'Accept plan', loading: _accepting, onPressed: _blocks.isEmpty ? null : _accept)),
      ]),
      children: [
        Seg<String>(options: const [('daily', 'Daily'), ('weekly', 'Weekly'), ('reschedule', 'Reschedule')], value: _planType, onChanged: _generate),
        TCard(color: p.s2, child: Row(children: [const IconTile(Icons.auto_awesome_rounded), const SizedBox(width: 12), Expanded(child: Text(_summary, style: TText.body(p)))])),
        if (_blocks.isEmpty)
          const EmptyState(title: 'No open tasks to schedule', subtitle: 'Create tasks first and AI Planner will block time for them.')
        else
          for (final b in _blocks)
            TCard(
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(asStr(b['time'], '09:30'), style: TText.b(p).copyWith(color: p.ac)),
                  Text('${asInt(b['duration_minutes'], 45)}m', style: TText.sm(p)),
                ]),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(asStr(b['title']), style: TText.b(p)), Text(asStr(b['project'], 'Personal'), style: TText.sm(p))])),
                Tag(asStr(b['tag'], 'Med'), tone: asStr(b['tag_tone'], 'default')),
              ]),
            ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Provider Selector
class ProviderSelectorScreen extends StatelessWidget {
  const ProviderSelectorScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final activeId = ws.activeProviderId;
    return AppScaffold(
      back: true,
      backTo: '/assistant',
      title: 'Choose AI Provider',
      actions: [TIconButton(Icons.settings_outlined, onTap: () => pushTo(context, '/ai/connections'))],
      children: [
        for (final prov in ws.aiProviders)
          TCard(
            borderColor: asStr(prov['id']) == activeId ? p.ac : p.line,
            onTap: () async {
              await ws.updateAIPreferences({'default_provider_id': prov['id'], 'default_model_slug': prov['default_model_slug']});
              showToast('Switched to ${prov['name']}', tone: 'ok');
              if (context.mounted) goBack(context, '/assistant');
            },
            child: Row(children: [
              const IconTile(Icons.auto_awesome_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(asStr(prov['name']), style: TText.b(p)),
                  Text(asStr(prov['description']), maxLines: 2, overflow: TextOverflow.ellipsis, style: TText.sm(p)),
                ]),
              ),
              if (asStr(prov['id']) == activeId) const Tag('Active', tone: 'ac') else if (ws.isProviderConnected(asStr(prov['id']))) const Tag('Connected', tone: 'ok') else if (prov['is_free_tier'] == true) const Tag('Free tier', tone: 'ok'),
            ]),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Approve AI Actions
class ApproveAiActionsScreen extends StatefulWidget {
  const ApproveAiActionsScreen({super.key, this.requestId});
  final String? requestId;
  @override
  State<ApproveAiActionsScreen> createState() => _ApproveAiActionsScreenState();
}

class _ApproveAiActionsScreenState extends State<ApproveAiActionsScreen> {
  final Set<String> _selected = {};
  String? _loadedId;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ws = context.read<WorkspaceStore>();
    final req = widget.requestId != null ? ws.aiActionRequests.where((r) => r.id == widget.requestId).firstOrNull : ws.aiActionRequests.where((r) => r.status == 'pending').firstOrNull;
    if (req != null && req.id != _loadedId) {
      _loadedId = req.id;
      _selected
        ..clear()
        ..addAll(req.actions.map((a) => asStr(a['id'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final req = widget.requestId != null
        ? ws.aiActionRequests.where((r) => r.id == widget.requestId).firstOrNull
        : (ws.aiActionRequests.where((r) => r.status == 'pending').firstOrNull ?? ws.aiActionRequests.firstOrNull);

    Future<void> decide(String decision) async {
      if (req == null) return;
      setState(() => _busy = true);
      final (data, err) = await ws.invokeFn('ai-execute-action', {'requestId': req.id, 'decision': decision, 'selectedActionIds': _selected.toList()});
      setState(() => _busy = false);
      if (err != null) {
        showToast(err, tone: 'er');
        return;
      }
      await ws.refreshAll();
      if (!context.mounted) return;
      if (decision == 'reject') {
        showToast('Proposed changes rejected', tone: 'info');
        goBack(context, '/assistant');
      } else {
        showToast('Applied ${data?['executedCount'] ?? _selected.length} changes', tone: 'ok');
        goTo(context, '/tasks');
      }
    }

    return AppScaffold(
      back: true,
      backTo: '/assistant',
      title: 'Review changes',
      dock: (req != null && req.status == 'pending')
          ? Row(children: [
              Expanded(child: TButton('Reject', kind: BtnKind.dark, onPressed: _busy ? null : () => decide('reject'))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: TButton(_busy ? 'Applying…' : 'Approve ${_selected.length}', loading: _busy, onPressed: _selected.isEmpty ? null : () => decide('approve'))),
            ])
          : null,
      children: [
        if (req == null)
          const EmptyState(title: 'No pending AI actions', subtitle: 'When AI proposes edits, reschedules, or new tasks, they appear here.')
        else ...[
          TCard(child: Row(children: [const IconTile(Icons.auto_awesome_rounded), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(req.title, style: TText.b(p)), Text('Status: ${req.status}', style: TText.sm(p))]))])),
          ListCard(children: [
            for (final a in req.actions)
              ListRow(
                leading: TCheck(
                  checked: _selected.contains(asStr(a['id'])),
                  onTap: () => setState(() {
                    final id = asStr(a['id']);
                    if (!_selected.add(id)) _selected.remove(id);
                  }),
                ),
                title: asStr(a['title']),
                subtitle: [if (a['before_label'] != null) a['before_label'], if (a['after_label'] != null) a['after_label']].join(' → '),
                trailing: Tag(asStr(a['action_type'])),
              ),
          ]),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ AI Connections
class AiConnectionsScreen extends StatefulWidget {
  const AiConnectionsScreen({super.key});
  @override
  State<AiConnectionsScreen> createState() => _AiConnectionsScreenState();
}

class _AiConnectionsScreenState extends State<AiConnectionsScreen> {
  bool _testingFree = false;
  String? _testResult;

  Future<void> _testFreeAi(WorkspaceStore ws) async {
    setState(() {
      _testingFree = true;
      _testResult = null;
    });
    final (ok, msg) = await ws.testDirectAiProvider(providerId: ws.activeProviderId);
    if (!mounted) return;
    setState(() {
      _testingFree = false;
      _testResult = ok ? 'Live AI OK: $msg' : 'Check failed: $msg';
    });
    showToast(ok ? 'Free AI is live & working!' : 'Test failed — check internet or key', tone: ok ? 'ok' : 'er');
  }

  void _openConnectedModelPicker(BuildContext context, WorkspaceStore ws) {
    final connected = ws.aiProviders.where((p) => ws.isProviderConnected(asStr(p['id']))).toList();
    showTSheet(
      context,
      title: 'Select Model from Connected',
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (connected.isEmpty)
          Text('Connect at least one provider below first.', style: TText.sm(ctx.pal))
        else
          for (final prov in connected) ...[
            Builder(builder: (_) {
              final pid = asStr(prov['id']);
              final models = ws.modelsForProvider(pid);
              final cur = ws.providerModel(pid, asStr(prov['default_model_slug']));
              final isActive = pid == ws.activeProviderId;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FieldLabel('${asStr(prov['name'])}${isActive ? ' · Active' : ''}'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final m in models)
                    TChip(
                      m,
                      selected: isActive && cur == m,
                      onTap: () async {
                        await ws.selectProviderAndModel(pid, m);
                        if (ctx.mounted) Navigator.pop(ctx);
                        showToast('Active model: ${asStr(prov['name'])} · $m', tone: 'ok');
                      },
                    ),
                ]),
                const SizedBox(height: 12),
              ]);
            }),
          ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'LLM Connected',
      actions: [TIconButton(Icons.security_rounded, tooltip: 'Permissions', onTap: () => pushTo(context, '/ai/permissions'))],
      children: [
        TCard(
          glass: true,
          borderColor: p.ac.withValues(alpha: 0.35),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconTile(Icons.auto_awesome_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Free AI & OpenRouter Ready', style: TText.b(p)),
                  Text('Default AI routes via OpenRouter first, then connected Gemini, Groq, Mistral & DeepSeek.', style: TText.sm(p)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TButton(_testingFree ? 'Testing Free AI…' : 'Test Free AI', loading: _testingFree, small: true, onPressed: () => _testFreeAi(ws))),
              const SizedBox(width: 8),
              Expanded(child: TButton('Select Model', kind: BtnKind.dark, icon: Icons.tune_rounded, small: true, onPressed: () => _openConnectedModelPicker(context, ws))),
            ]),
            if (_testResult != null) ...[
              const SizedBox(height: 8),
              Text(_testResult!, style: TText.sm(p).copyWith(color: p.tx)),
            ],
          ]),
        ),
        for (final prov in ws.aiProviders)
          Builder(builder: (_) {
            final pid = asStr(prov['id']);
            final connected = ws.isProviderConnected(pid);
            final modelName = ws.providerModel(pid, asStr(prov['default_model_slug']));
            final isActive = pid == ws.activeProviderId;
            return TCard(
              onTap: () => pushTo(context, '/ai/connect/$pid'),
              child: Row(children: [
                const IconTile(Icons.hub_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(asStr(prov['name']), style: TText.b(p)),
                    Text(connected && modelName.isNotEmpty ? 'Model: $modelName' : asStr(prov['description']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.sm(p)),
                  ]),
                ),
                Tag(isActive && connected ? 'Active' : connected ? 'Connected' : 'Connect', tone: isActive && connected ? 'ac' : connected ? 'ok' : 'default'),
              ]),
            );
          }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Connect Provider
class ConnectProviderScreen extends StatefulWidget {
  const ConnectProviderScreen({super.key, required this.providerId});
  final String providerId;
  @override
  State<ConnectProviderScreen> createState() => _ConnectProviderScreenState();
}

class _ConnectProviderScreenState extends State<ConnectProviderScreen> {
  final _apiKey = TextEditingController();
  final _baseUrl = TextEditingController();
  final _customModel = TextEditingController();
  String _model = '';
  String _mode = 'approval';
  bool _testing = false;
  bool _saving = false;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final ws = context.read<WorkspaceStore>();
    final prov = ws.aiProviders.where((p) => p['id'] == widget.providerId).firstOrNull;
    final conn = ws.aiConnections.where((c) => c['provider_id'] == widget.providerId).firstOrNull;
    _model = ws.providerModel(widget.providerId, asStr(prov?['default_model_slug']));
    _customModel.text = _model;
    _baseUrl.text = asStr(conn?['custom_base_url'], asStr(prov?['base_url']));
    _mode = asStr(conn?['action_mode'], 'approval');
    if (conn?['key_last4'] != null) _apiKey.text = '••••${conn!['key_last4']}';
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _baseUrl.dispose();
    _customModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final prov = ws.aiProviders.where((x) => x['id'] == widget.providerId).firstOrNull;
    final models = ws.modelsForProvider(widget.providerId);

    return AppScaffold(
      back: true,
      backTo: '/ai/connections',
      title: 'Connect ${asStr(prov?['name'], widget.providerId)}',
      dock: Row(children: [
        Expanded(
          child: TButton(_testing ? 'Testing…' : 'Test', kind: BtnKind.dark, loading: _testing, onPressed: () async {
            setState(() => _testing = true);
            final (data, err) = await ws.invokeFn('ai-connect', {'action': 'test', 'providerId': widget.providerId, 'apiKey': _apiKey.text.contains('••••') ? null : _apiKey.text, 'selectedModelSlug': _model, 'customBaseUrl': _baseUrl.text});
            if (err == null && data?['ok'] == true) {
              setState(() => _testing = false);
              showToast(asStr(data?['message'], 'Connection passed'), tone: 'ok');
              return;
            }
            final (ok, msg) = await ws.testDirectAiProvider(providerId: widget.providerId, apiKey: _apiKey.text, modelSlug: _model, baseUrl: _baseUrl.text);
            setState(() => _testing = false);
            showToast(ok ? 'Live AI passed: $msg' : (err ?? msg), tone: ok ? 'ok' : 'er');
          }),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: TButton(_saving ? 'Saving…' : 'Save key', loading: _saving, onPressed: () async {
            setState(() => _saving = true);
            await ws.saveLocalAiKey(widget.providerId, _apiKey.text, model: _model, baseUrl: _baseUrl.text);
            final (_, err) = await ws.invokeFn('ai-connect', {'action': 'save', 'providerId': widget.providerId, 'apiKey': _apiKey.text, 'selectedModelSlug': _model, 'actionMode': _mode, 'customBaseUrl': widget.providerId == 'custom' ? _baseUrl.text : null});
            setState(() => _saving = false);
            await ws.refreshAll();
            showToast(err == null ? 'Provider saved securely' : 'Saved locally for direct AI calls', tone: 'ok');
            if (context.mounted) goBack(context, '/ai/connections');
          }),
        ),
      ]),
      children: [
        TCard(color: p.s2, child: Row(children: [Icon(Icons.lock_outline_rounded, color: p.ac), const SizedBox(width: 10), Expanded(child: Text("Your API key is encrypted with AES-GCM on Taskora's server.", style: TText.sm(p).copyWith(color: p.tx)))])),
        if (widget.providerId != 'taskora_default') TInput(controller: _apiKey, label: 'API key', hint: 'Paste provider key…', obscure: true),
        if (widget.providerId == 'custom') TInput(controller: _baseUrl, label: 'Base URL', hint: 'https://api.example.com/v1'),
        if (models.isNotEmpty) ...[
          const FieldLabel('Model'),
          ChipRow(children: [
            for (final m in models)
              TChip(
                m,
                selected: _model == m,
                onTap: () => setState(() {
                  _model = m;
                  _customModel.text = m;
                }),
              ),
          ]),
        ],
        if (widget.providerId != 'taskora_default')
          TInput(
            controller: _customModel,
            label: 'Model slug (or enter custom)',
            hint: 'e.g. gemini-2.5-flash',
            onChanged: (v) => _model = v.trim(),
          ),
        const FieldLabel('Action mode'),
        Seg<String>(options: const [('read_only', 'Read only'), ('approval', 'Approval'), ('trusted', 'Trusted')], value: _mode, onChanged: (v) => setState(() => _mode = v)),
      ],
    );
  }
}

// ------------------------------------------------------------------ AI Permissions
class AiPermissionsScreen extends StatelessWidget {
  const AiPermissionsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<WorkspaceStore>();
    final perms = ws.aiPermissions ?? {};
    final mode = asStr(perms['action_mode'], 'approval');
    return AppScaffold(
      back: true,
      backTo: '/ai/connections',
      title: 'AI Permissions',
      children: [
        const FieldLabel('Execution mode'),
        Seg<String>(options: const [('read_only', 'Read only'), ('approval', 'Approval'), ('trusted', 'Trusted')], value: mode, onChanged: (v) => ws.updateAIPermissions({'action_mode': v})),
        ListCard(children: [
          for (final item in const [
            ('can_read_tasks', 'Read tasks'),
            ('can_create_tasks', 'Create tasks'),
            ('can_edit_tasks', 'Edit tasks'),
            ('can_delete_tasks', 'Delete tasks'),
            ('can_edit_projects', 'Edit projects'),
            ('can_edit_notes', 'Edit notes'),
            ('can_manage_calendar', 'Manage calendar'),
          ])
            ListRow(
              title: item.$2,
              trailing: TSwitch(value: perms[item.$1] == true, onChanged: (v) => ws.updateAIPermissions({item.$1: v})),
            ),
        ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ Voice & Business Ops Agent
class VoiceOpsAgentScreen extends StatefulWidget {
  const VoiceOpsAgentScreen({super.key});
  @override
  State<VoiceOpsAgentScreen> createState() => _VoiceOpsAgentScreenState();
}

class _VoiceOpsAgentScreenState extends State<VoiceOpsAgentScreen> {
  final _ctrl = TextEditingController();
  final _speech = SpeechToText();
  List<_AgentSession> _sessions = [];
  String _activeSessionId = '';
  bool _listening = false;
  bool _speechReady = false;
  bool _busy = false;
  String _base = '';
  int _reqSeq = 0;

  _AgentSession get _currentSession {
    if (_sessions.isEmpty) {
      final s = _AgentSession(id: 'ag-${DateTime.now().millisecondsSinceEpoch}', title: 'New Agent Chat', turns: []);
      _sessions.add(s);
      _activeSessionId = s.id;
    }
    return _sessions.firstWhere((s) => s.id == _activeSessionId, orElse: () => _sessions.first);
  }

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final wsId = context.read<WorkspaceStore>().wsId ?? 'default';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('taskora_agent_chats_$wsId');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        _sessions = list.whereType<Map>().map((m) => _AgentSession.fromJson(Map<String, dynamic>.from(m))).toList();
      } catch (_) {}
    }
    if (_sessions.isEmpty) {
      _sessions = [_AgentSession(id: 'ag-${DateTime.now().millisecondsSinceEpoch}', title: 'New Agent Chat', turns: [])];
    }
    _activeSessionId = _sessions.first.id;
    if (mounted) setState(() {});
  }

  Future<void> _saveSessions() async {
    final wsId = context.read<WorkspaceStore>().wsId ?? 'default';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('taskora_agent_chats_$wsId', jsonEncode(_sessions.map((s) => s.toJson()).toList()));
  }

  @override
  void dispose() {
    _speech.stop();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      if (_ctrl.text.trim().isNotEmpty) {
        await _runAgent(_ctrl.text);
      }
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted && _listening) {
            setState(() => _listening = false);
          }
        },
      );
    }
    if (!_speechReady) {
      showToast('Mic unavailable — type your command below', tone: 'wn');
      return;
    }
    _base = _ctrl.text.trim();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (res) {
        if (!mounted) return;
        final spoken = res.recognizedWords.trim();
        if (spoken.isEmpty) return;
        final combined = _base.isEmpty ? spoken : '$_base $spoken';
        _ctrl.text = combined;
        _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: combined.length));
      },
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation),
    );
  }

  void _stopAgent() {
    _reqSeq++;
    if (mounted) {
      setState(() {
        _busy = false;
        if (_currentSession.turns.isNotEmpty && _currentSession.turns.first.reply == 'Thinking & executing…') {
          _currentSession.turns[0] = _AgentTurn(
            userText: _currentSession.turns.first.userText,
            reply: 'Stopped by user.',
            actions: const [],
          );
        }
      });
    }
    _saveSessions();
  }

  Future<void> _runAgent(String text, {int? replaceTurnIndex}) async {
    final clean = text.trim();
    if (clean.isEmpty || _busy) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
    }
    _ctrl.clear();
    final seq = ++_reqSeq;
    final sess = _currentSession;
    final isFirst = sess.turns.isEmpty;

    setState(() {
      _busy = true;
      if (replaceTurnIndex != null && replaceTurnIndex >= 0 && replaceTurnIndex < sess.turns.length) {
        sess.turns[replaceTurnIndex] = _AgentTurn(userText: clean, reply: 'Thinking & executing…', actions: const []);
      } else {
        sess.turns.insert(0, _AgentTurn(userText: clean, reply: 'Thinking & executing…', actions: const []));
      }
    });

    final ws = context.read<WorkspaceStore>();
    final ops = context.read<OpsStore>();
    if (isFirst) {
      ws.generateChatTitle(clean).then((title) {
        if (mounted && title.isNotEmpty) {
          setState(() => sess.title = title);
          _saveSessions();
        }
      });
    }

    final fullCtx = _buildFullAppContext(ws, ops);
    final (reply, rawActions) = await ws.askAgentForActions(clean, opsContext: fullCtx);
    if (!mounted || seq != _reqSeq) return;

    final executed = <String>[];
    for (final a in rawActions) {
      final type = a['type']?.toString() ?? '';
      try {
        if (type == 'create_task') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isEmpty) continue;
          final prio = ['low', 'medium', 'high', 'urgent'].contains(a['priority']?.toString()) ? a['priority'].toString() : 'medium';
          final mins = (a['estimated_minutes'] is num) ? (a['estimated_minutes'] as num).toInt() : 30;
          final dueDays = (a['due_days_from_now'] is num) ? (a['due_days_from_now'] as num).toInt() : null;
          final projName = a['project_name']?.toString().toLowerCase() ?? '';
          final projId = projName.isEmpty
              ? null
              : ws.projects.where((p) => p.name.toLowerCase().contains(projName)).firstOrNull?.id;
          final subs = (a['subtasks'] is List) ? (a['subtasks'] as List).map((e) => e.toString()).toList() : const <String>[];
          await ws.createTask(
            title: title,
            description: a['description']?.toString() ?? '',
            priority: prio,
            projectId: projId,
            dueDate: dueDays == null ? null : DateTime.now().add(Duration(days: dueDays)),
            estimatedMinutes: mins,
            subtasks: subs,
          );
          executed.add('Task: $title ($prio)');
        } else if (type == 'complete_task') {
          final match = (a['title_match']?.toString() ?? '').toLowerCase();
          final target = ws.tasks.where((t) => !t.isCompleted && t.title.toLowerCase().contains(match)).firstOrNull;
          if (target != null) {
            await ws.toggleTaskComplete(target);
            executed.add('Completed: ${target.title}');
          }
        } else if (type == 'create_project') {
          final name = a['name']?.toString().trim() ?? '';
          if (name.isNotEmpty) {
            await ws.createProject(name: name, description: a['description']?.toString() ?? '');
            executed.add('Project: $name');
          }
        } else if (type == 'save_note') {
          final title = a['title']?.toString().trim() ?? 'Agent Note';
          final content = a['content']?.toString().trim() ?? clean;
          await ws.saveNote(title: title, content: content);
          executed.add('Note: $title');
        } else if (type == 'add_lead') {
          final name = a['name']?.toString().trim() ?? '';
          if (name.isNotEmpty) {
            await ops.addLead(name, a['company']?.toString() ?? '', (a['value'] is num) ? (a['value'] as num).toDouble() : 0, a['next_action']?.toString() ?? '');
            executed.add('CRM Lead: $name');
          }
        } else if (type == 'add_bug') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isNotEmpty) {
            await ops.addBug(title, a['severity']?.toString() ?? 'high', a['area']?.toString() ?? 'App');
            executed.add('Bug: $title');
          }
        } else if (type == 'add_invoice') {
          final client = a['client_name']?.toString().trim() ?? '';
          if (client.isNotEmpty) {
            await ops.addInvoice(client, a['project']?.toString() ?? '', (a['amount'] is num) ? (a['amount'] as num).toDouble() : 0);
            executed.add('Invoice: $client');
          }
        } else if (type == 'add_goal') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isNotEmpty) {
            await ops.addGoal(title, (a['target'] is num) ? (a['target'] as num).toDouble() : 100, a['unit']?.toString() ?? '');
            executed.add('Goal: $title');
          }
        }
      } catch (_) {}
    }

    if (!mounted || seq != _reqSeq) return;
    final targetIdx = (replaceTurnIndex != null && replaceTurnIndex >= 0 && replaceTurnIndex < sess.turns.length) ? replaceTurnIndex : 0;
    setState(() {
      _busy = false;
      sess.turns[targetIdx] = _AgentTurn(userText: clean, reply: reply, actions: executed);
    });
    await _saveSessions();
  }

  void _editTurn(int idx) {
    final t = _currentSession.turns[idx];
    final ctrl = TextEditingController(text: t.userText);
    showTSheet(context, title: 'Edit command', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: ctrl, maxLines: 4, autofocus: true),
      const SizedBox(height: 14),
      TButton('Save & Re-run', onPressed: () {
        final v = ctrl.text.trim();
        Navigator.pop(ctx);
        if (v.isNotEmpty) _runAgent(v, replaceTurnIndex: idx);
      }),
    ]));
  }

  void _renameSessionSheet(WorkspaceStore ws, _AgentSession sess) {
    final ctrl = TextEditingController(text: sess.title);
    showTSheet(context, title: 'Rename Agent Chat', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: ctrl, label: 'Chat name', autofocus: true),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: TButton('Auto-Name (AI)', kind: BtnKind.dark, icon: Icons.auto_awesome_rounded, onPressed: () async {
            final seed = sess.turns.isNotEmpty ? sess.turns.last.userText : sess.title;
            ctrl.text = await ws.generateChatTitle(seed);
          }),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TButton('Save', onPressed: () {
            if (ctrl.text.trim().isNotEmpty) {
              setState(() => sess.title = ctrl.text.trim());
              _saveSessions();
            }
            Navigator.pop(ctx);
          }),
        ),
      ]),
    ]));
  }

  void _openHistorySheet(WorkspaceStore ws) {
    showTSheet(context, title: 'Agent Chats', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TButton('New Agent Chat', icon: Icons.add_rounded, small: true, onPressed: () {
        final s = _AgentSession(id: 'ag-${DateTime.now().millisecondsSinceEpoch}', title: 'New Agent Chat', turns: []);
        setState(() {
          _sessions.insert(0, s);
          _activeSessionId = s.id;
        });
        _saveSessions();
        Navigator.pop(ctx);
      }),
      const SizedBox(height: 12),
      for (final s in _sessions)
        ListRow(
          icon: Icons.record_voice_over_rounded,
          title: s.title,
          subtitle: '${s.turns.length} turn${s.turns.length == 1 ? '' : 's'}',
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            TIconButton(Icons.edit_outlined, tooltip: 'Rename', onTap: () {
              Navigator.pop(ctx);
              _renameSessionSheet(ws, s);
            }),
            const SizedBox(width: 4),
            TIconButton(Icons.delete_outline_rounded, tooltip: 'Delete', onTap: () {
              setState(() {
                _sessions.removeWhere((x) => x.id == s.id);
                if (_sessions.isEmpty) {
                  _sessions = [_AgentSession(id: 'ag-${DateTime.now().millisecondsSinceEpoch}', title: 'New Agent Chat', turns: [])];
                }
                _activeSessionId = _sessions.first.id;
              });
              _saveSessions();
              Navigator.pop(ctx);
              showToast('Agent chat deleted', tone: 'ok');
            }),
          ]),
          onTap: () {
            setState(() => _activeSessionId = s.id);
            Navigator.pop(ctx);
          },
        ),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final sess = _currentSession;
    return AppScaffold(
      back: true,
      backTo: '/dashboard',
      title: 'Voice & Ops Agent',
      actions: [
        TIconButton(Icons.history_rounded, tooltip: 'Agent Chats', onTap: () => _openHistorySheet(ws)),
      ],
      dock: Row(children: [
        TIconButton(_listening ? Icons.stop_rounded : Icons.mic_rounded, tooltip: 'Speak', onTap: _toggleMic),
        const SizedBox(width: 8),
        Expanded(
          child: TInput(
            controller: _ctrl,
            hint: _listening ? 'Listening… tap mic to run' : 'Tell the agent what to manage…',
            onSubmitted: _runAgent,
          ),
        ),
        const SizedBox(width: 8),
        if (_busy)
          TIconButton(Icons.stop_circle_rounded, tooltip: 'Stop', onTap: _stopAgent)
        else
          TIconButton(Icons.send_rounded, tooltip: 'Run', onTap: () => _runAgent(_ctrl.text)),
      ]),
      children: [
        Row(children: [
          Expanded(child: Text(sess.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.b(p))),
          const SizedBox(width: 8),
          TChip('Rename', icon: Icons.edit_outlined, selected: false, onTap: () => _renameSessionSheet(ws, sess)),
        ]),
        TCard(
          glass: true,
          borderColor: (_listening ? p.er : p.ac).withValues(alpha: 0.45),
          onTap: _toggleMic,
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: _listening ? p.er : p.ac, shape: BoxShape.circle),
              child: Icon(_listening ? Icons.stop_rounded : Icons.record_voice_over_rounded, color: _listening ? Colors.white : p.onac, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_listening ? 'Listening… speak naturally' : 'Taskora Voice & Ops Agent', style: TText.b(p)),
                Text(
                  'Powered by ${ws.activeProviderName}. Full access to tasks, projects, notes & Business Plus ops.',
                  style: TText.sm(p),
                ),
              ]),
            ),
          ]),
        ),
        if (sess.turns.isEmpty)
          const EmptyState(
            icon: Icons.record_voice_over_rounded,
            title: 'Ready to manage your work',
            subtitle: 'Tap the mic and say: "Create a high-priority task to launch the Q2 campaign tomorrow with 3 subtasks, and log a CRM lead for Sara."',
          )
        else
          for (final (idx, t) in sess.turns.indexed)
            TCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('You', style: TText.lab(p)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _busy ? null : () => _editTurn(idx),
                    child: Icon(Icons.edit_outlined, size: 15, color: p.mu),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(t.userText, style: TText.body(p)),
                const SizedBox(height: 10),
                Row(children: [
                  Text('Agent', style: TText.lab(p).copyWith(color: p.ac)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _busy ? null : () => _runAgent(t.userText, replaceTurnIndex: idx),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.refresh_rounded, size: 14, color: p.mu),
                      const SizedBox(width: 4),
                      Text('Regenerate', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.mu)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(t.reply, style: TText.b(p)),
                if (t.actions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final act in t.actions) Tag(act, tone: 'ok'),
                  ]),
                ],
              ]),
            ),
      ],
    );
  }
}

class _AgentSession {
  final String id;
  String title;
  final List<_AgentTurn> turns;
  _AgentSession({required this.id, required this.title, required this.turns});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'turns': turns.map((t) => t.toJson()).toList(),
      };

  factory _AgentSession.fromJson(Map<String, dynamic> j) => _AgentSession(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? 'Agent Chat',
        turns: (j['turns'] is List) ? (j['turns'] as List).whereType<Map>().map((m) => _AgentTurn.fromJson(Map<String, dynamic>.from(m))).toList() : [],
      );
}

class _AgentTurn {
  final String userText;
  final String reply;
  final List<String> actions;
  _AgentTurn({required this.userText, required this.reply, required this.actions});

  Map<String, dynamic> toJson() => {'userText': userText, 'reply': reply, 'actions': actions};

  factory _AgentTurn.fromJson(Map<String, dynamic> j) => _AgentTurn(
        userText: j['userText']?.toString() ?? '',
        reply: j['reply']?.toString() ?? '',
        actions: (j['actions'] is List) ? (j['actions'] as List).map((e) => e.toString()).toList() : [],
      );
}

/// Floating pop-up Task Buddy dialog/sheet for real-time voice & text task management.
Future<void> showTaskBuddySheet(BuildContext context) {
  return showTSheet(
    context,
    title: 'Task Buddy',
    builder: (ctx) => const _TaskBuddyPopUp(),
  );
}

class _TaskBuddyPopUp extends StatefulWidget {
  const _TaskBuddyPopUp();
  @override
  State<_TaskBuddyPopUp> createState() => _TaskBuddyPopUpState();
}

class _TaskBuddyPopUpState extends State<_TaskBuddyPopUp> {
  final _ctrl = TextEditingController();
  final _speech = SpeechToText();
  bool _listening = false;
  bool _speechReady = false;
  bool _busy = false;
  String _base = '';
  int _seq = 0;
  String? _reply;
  List<String> _actions = [];

  @override
  void dispose() {
    _speech.stop();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      if (_ctrl.text.trim().isNotEmpty) await _run(_ctrl.text);
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted && _listening) {
            setState(() => _listening = false);
          }
        },
      );
    }
    if (!_speechReady) {
      showToast('Mic unavailable — type below', tone: 'wn');
      return;
    }
    _base = _ctrl.text.trim();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (res) {
        if (!mounted) return;
        final spoken = res.recognizedWords.trim();
        if (spoken.isEmpty) return;
        final combined = _base.isEmpty ? spoken : '$_base $spoken';
        _ctrl.text = combined;
        _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: combined.length));
      },
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation),
    );
  }

  Future<void> _run(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _busy) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
    }
    final mySeq = ++_seq;
    setState(() {
      _busy = true;
      _reply = 'Working on it…';
      _actions = [];
    });
    final ws = context.read<WorkspaceStore>();
    final ops = context.read<OpsStore>();
    final (reply, rawActions) = await ws.askAgentForActions(clean, opsContext: _buildFullAppContext(ws, ops));
    if (!mounted || mySeq != _seq) return;

    final executed = <String>[];
    for (final a in rawActions) {
      final type = a['type']?.toString() ?? '';
      try {
        if (type == 'create_task') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isEmpty) continue;
          final prio = ['low', 'medium', 'high', 'urgent'].contains(a['priority']?.toString()) ? a['priority'].toString() : 'medium';
          final mins = (a['estimated_minutes'] is num) ? (a['estimated_minutes'] as num).toInt() : 30;
          final dueDays = (a['due_days_from_now'] is num) ? (a['due_days_from_now'] as num).toInt() : null;
          final subs = (a['subtasks'] is List) ? (a['subtasks'] as List).map((e) => e.toString()).toList() : const <String>[];
          await ws.createTask(
            title: title,
            description: a['description']?.toString() ?? '',
            priority: prio,
            dueDate: dueDays == null ? null : DateTime.now().add(Duration(days: dueDays)),
            estimatedMinutes: mins,
            subtasks: subs,
          );
          executed.add('Task: $title ($prio)');
        } else if (type == 'complete_task') {
          final match = (a['title_match']?.toString() ?? '').toLowerCase();
          final target = ws.tasks.where((t) => !t.isCompleted && t.title.toLowerCase().contains(match)).firstOrNull;
          if (target != null) {
            await ws.toggleTaskComplete(target);
            executed.add('Done: ${target.title}');
          }
        } else if (type == 'create_project') {
          final name = a['name']?.toString().trim() ?? '';
          if (name.isNotEmpty) {
            await ws.createProject(name: name, description: a['description']?.toString() ?? '');
            executed.add('Project: $name');
          }
        } else if (type == 'save_note') {
          final title = a['title']?.toString().trim() ?? 'Task Buddy Note';
          await ws.saveNote(title: title, content: a['content']?.toString().trim() ?? clean);
          executed.add('Note: $title');
        } else if (type == 'add_lead') {
          final name = a['name']?.toString().trim() ?? '';
          if (name.isNotEmpty) {
            await ops.addLead(name, a['company']?.toString() ?? '', (a['value'] is num) ? (a['value'] as num).toDouble() : 0, a['next_action']?.toString() ?? '');
            executed.add('Lead: $name');
          }
        } else if (type == 'add_bug') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isNotEmpty) {
            await ops.addBug(title, a['severity']?.toString() ?? 'high', a['area']?.toString() ?? 'App');
            executed.add('Bug: $title');
          }
        } else if (type == 'add_invoice') {
          final client = a['client_name']?.toString().trim() ?? '';
          if (client.isNotEmpty) {
            await ops.addInvoice(client, a['project']?.toString() ?? '', (a['amount'] is num) ? (a['amount'] as num).toDouble() : 0);
            executed.add('Invoice: $client');
          }
        } else if (type == 'add_goal') {
          final title = a['title']?.toString().trim() ?? '';
          if (title.isNotEmpty) {
            await ops.addGoal(title, (a['target'] is num) ? (a['target'] as num).toDouble() : 100, a['unit']?.toString() ?? '');
            executed.add('Goal: $title');
          }
        }
      } catch (_) {}
    }

    if (!mounted || mySeq != _seq) return;
    _ctrl.clear();
    setState(() {
      _busy = false;
      _reply = reply;
      _actions = executed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Pressable(
          onTap: _toggleMic,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: _listening ? p.er : p.ac, shape: BoxShape.circle),
            child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: _listening ? Colors.white : p.onac, size: 26),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_listening ? 'Listening… speak your task' : 'Talk or type to manage tasks', style: TText.b(p)),
            Text('Using ${ws.activeProviderName}', style: TText.sm(p)),
          ]),
        ),
        TChip('Full Agent', selected: false, onTap: () {
          Navigator.pop(context);
          pushTo(context, '/agent');
        }),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: TInput(
            controller: _ctrl,
            hint: 'e.g. Create a high-priority task to review Q2 deck tomorrow…',
            onSubmitted: _run,
          ),
        ),
        const SizedBox(width: 8),
        if (_busy)
          TIconButton(Icons.stop_circle_rounded, tooltip: 'Stop', onTap: () {
            _seq++;
            setState(() {
              _busy = false;
              _reply = 'Stopped.';
            });
          })
        else
          TIconButton(Icons.arrow_upward_rounded, tooltip: 'Run', onTap: () => _run(_ctrl.text)),
      ]),
      if (_reply != null) ...[
        const SizedBox(height: 14),
        TCard(
          color: p.s2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_reply!, style: TText.b(p)),
            if (_actions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final act in _actions) Tag(act, tone: 'ok'),
              ]),
            ],
          ]),
        ),
      ],
    ]);
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../sound.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/common.dart';

// ------------------------------------------------------------------ Focus Mode
class FocusModeScreen extends StatefulWidget {
  const FocusModeScreen({super.key, this.taskId});
  final String? taskId;
  @override
  State<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends State<FocusModeScreen> {
  String _mode = 'pomodoro';
  int _minutes = 25;
  int _remaining = 25 * 60;
  bool _running = false;
  DateTime? _startedAt;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setMode(String mode, int mins) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _minutes = mins;
      _remaining = mins * 60;
      _running = false;
    });
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    _startedAt ??= DateTime.now();
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_mode == 'stopwatch') {
        setState(() => _remaining++);
      } else if (_remaining <= 1) {
        _timer?.cancel();
        setState(() {
          _remaining = 0;
          _running = false;
        });
        _completeSession();
      } else {
        setState(() => _remaining--);
      }
    });
  }

  Future<void> _completeSession() async {
    Sfx.play('focus_done');
    final ws = context.read<WorkspaceStore>();
    final task = ws.taskById(widget.taskId);
    final actual = _mode == 'stopwatch' ? (_remaining ~/ 60).clamp(1, 300) : _minutes;
    await ws.saveFocusSession(
      taskId: task?.id,
      taskTitle: task?.title ?? 'Deep work session',
      mode: _mode,
      plannedMinutes: _minutes,
      actualMinutes: actual,
      startedAt: _startedAt ?? DateTime.now().subtract(Duration(minutes: actual)),
    );
    showToast('Focus session saved ($actual min)', tone: 'ok');
    setState(() {
      _startedAt = null;
      _remaining = _mode == 'stopwatch' ? 0 : _minutes * 60;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final task = ws.taskById(widget.taskId);
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final pct = _mode == 'stopwatch' ? 100.0 : (_minutes == 0 ? 0.0 : ((1 - _remaining / (_minutes * 60)) * 100));

    return AppScaffold(
      back: true,
      backTo: '/dashboard',
      title: 'Focus Mode',
      actions: [TIconButton(Icons.history_rounded, tooltip: 'History', onTap: () => pushTo(context, '/focus/history'))],
      children: [
        Seg<String>(
          options: const [('pomodoro', '25m Focus'), ('custom', '50m Deep'), ('stopwatch', 'Stopwatch')],
          value: _mode,
          onChanged: (m) => _setMode(m, m == 'pomodoro' ? 25 : m == 'custom' ? 50 : 0),
        ),
        const SizedBox(height: 8),
        Center(
          child: ProgressRing(
            pct: pct,
            size: 240,
            stroke: 12,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$mm:$ss', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, letterSpacing: -1.5, color: p.tx)),
              Text(task?.title ?? 'Deep Work', maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.sm(p)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TButton(_running ? 'Pause' : 'Start', icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded, onPressed: _toggle)),
          const SizedBox(width: 10),
          Expanded(child: TButton('Finish & save', kind: BtnKind.dark, icon: Icons.check_rounded, onPressed: _completeSession)),
        ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ Focus History
class FocusHistoryScreen extends StatelessWidget {
  const FocusHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final totalMin = ws.focusSessions.fold<int>(0, (sum, f) => sum + f.actualMinutes);
    return AppScaffold(
      back: true,
      backTo: '/focus',
      title: 'Focus History',
      children: [
        TCard(highlight: true, child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('TOTAL FOCUS', style: TText.lab(p).copyWith(color: p.onac)), Text('${(totalMin / 60).toStringAsFixed(1)} hrs', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: p.onac))])), Text('${ws.focusSessions.length} sessions', style: TextStyle(color: p.onac, fontWeight: FontWeight.w800))])),
        if (ws.focusSessions.isEmpty)
          const EmptyState(title: 'No focus sessions yet', subtitle: 'Complete a Pomodoro or deep work timer to track time here.')
        else
          ListCard(children: [
            for (final s in ws.focusSessions)
              ListRow(icon: Icons.timer_rounded, title: s.taskTitle.isEmpty ? 'Focus session' : s.taskTitle, subtitle: '${s.actualMinutes} min · ${s.mode}', trailing: Text(fmtShortDate(s.startedAt), style: TText.sm(p))),
          ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ Analytics
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final total = ws.tasks.length;
    final done = ws.tasks.where((t) => t.isCompleted).length;
    final overdue = ws.tasks.where((t) => t.isOverdue).length;
    final focusHrs = (ws.focusSessions.fold<int>(0, (s, f) => s + f.actualMinutes) / 60).toStringAsFixed(1);
    final rate = total == 0 ? 0.0 : (done / total) * 100;

    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Analytics',
      children: [
        Row(children: [
          Expanded(child: TCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('COMPLETION', style: TText.lab(p)), const SizedBox(height: 6), Text('${rate.round()}%', style: TText.h1(p).copyWith(color: p.ac)), Text('$done of $total tasks', style: TText.sm(p))]))),
          const SizedBox(width: 12),
          Expanded(child: TCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('FOCUS TIME', style: TText.lab(p)), const SizedBox(height: 6), Text('${focusHrs}h', style: TText.h1(p)), Text('${ws.focusSessions.length} sessions', style: TText.sm(p))]))),
        ]),
        Row(children: [
          Expanded(child: TCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('OVERDUE', style: TText.lab(p)), const SizedBox(height: 6), Text('$overdue', style: TText.h1(p).copyWith(color: overdue > 0 ? p.er : p.ok))]))),
          const SizedBox(width: 12),
          Expanded(child: TCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('PROJECTS', style: TText.lab(p)), const SizedBox(height: 6), Text('${ws.projects.length}', style: TText.h1(p))]))),
        ]),
        const SectionHeader('Projects breakdown'),
        for (final pr in ws.projects)
          Builder(builder: (_) {
            final pTasks = ws.tasks.where((t) => t.projectId == pr.id).toList();
            final pDone = pTasks.where((t) => t.isCompleted).length;
            return TCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(pr.name, style: TText.b(p))), Text('$pDone/${pTasks.length}', style: TText.sm(p))]),
                const SizedBox(height: 8),
                TProgressBar(value: pTasks.isEmpty ? 0 : pDone / pTasks.length, color: hexColor(pr.color)),
              ]),
            );
          }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Shared Workspace
class SharedWorkspaceScreen extends StatefulWidget {
  const SharedWorkspaceScreen({super.key, this.joinToken, this.tokenParam});
  final String? joinToken;
  final String? tokenParam;
  @override
  State<SharedWorkspaceScreen> createState() => _SharedWorkspaceScreenState();
}

class _SharedWorkspaceScreenState extends State<SharedWorkspaceScreen> {
  final Set<String> _shareProjectIds = {};
  bool _joinedFromLink = false;

  @override
  void initState() {
    super.initState();
    final j = widget.joinToken?.trim() ?? '';
    final tok = widget.tokenParam?.trim() ?? '';
    if ((j.isNotEmpty || tok.isNotEmpty) && !_joinedFromLink) {
      _joinedFromLink = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final err = await context.read<WorkspaceStore>().joinWorkspaceByToken(
              tok.isNotEmpty ? tok : j,
              workspaceIdHint: tok.isNotEmpty ? j : null,
            );
        showToast(err ?? 'Joined shared workspace!', tone: err == null ? 'ok' : 'er');
      });
    }
  }

  void _invite() {
    final email = TextEditingController();
    final ws = context.read<WorkspaceStore>();
    var role = 'editor';
    var specificProjects = false;
    final selectedIds = <String>{};
    showTSheet(context, title: 'Invite teammate', builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: email, label: 'Email', hint: 'teammate@company.com', keyboardType: TextInputType.emailAddress),
      const SizedBox(height: 12),
      const FieldLabel('Role'),
      Seg<String>(options: const [('editor', 'Editor'), ('viewer', 'Viewer'), ('guest', 'Guest')], value: role, onChanged: (v) => setS(() => role = v)),
      if (ws.projects.isNotEmpty) ...[
        const SizedBox(height: 12),
        const FieldLabel('Project Access'),
        Seg<bool>(
          options: const [(false, 'All projects'), (true, 'Specific projects')],
          value: specificProjects,
          onChanged: (v) => setS(() => specificProjects = v),
        ),
        if (specificProjects) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final pr in ws.projects)
              TChip(
                pr.name,
                selected: selectedIds.contains(pr.id),
                onTap: () => setS(() {
                  if (selectedIds.contains(pr.id)) {
                    selectedIds.remove(pr.id);
                  } else {
                    selectedIds.add(pr.id);
                  }
                }),
              ),
          ]),
        ],
      ],
      const SizedBox(height: 16),
      TButton('Send invitation', onPressed: () async {
        if (email.text.trim().isEmpty) return;
        final (err, foundOnTaskora) = await context.read<WorkspaceStore>().inviteTeammate(
              email.text,
              role,
              projectIds: specificProjects ? selectedIds.toList() : const [],
            );
        if (ctx.mounted) Navigator.pop(ctx);
        if (err != null) {
          showToast(err, tone: 'er');
        } else {
          showToast(
            foundOnTaskora
                ? 'Invited! In-app notification sent to their Taskora account.'
                : 'Invitation saved — share the link so they can join Taskora.',
            tone: 'ok',
          );
        }
      }),
    ])));
  }

  void _joinByLinkSheet() {
    final linkCtrl = TextEditingController();
    showTSheet(context, title: 'Join by link or code', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: linkCtrl, label: 'Invite link or workspace code', hint: 'https://taskora-app.vercel.app/workspace?join=...', autofocus: true),
      const SizedBox(height: 16),
      TButton('Join workspace', onPressed: () async {
        if (linkCtrl.text.trim().isEmpty) return;
        final err = await context.read<WorkspaceStore>().joinWorkspaceByToken(linkCtrl.text);
        if (ctx.mounted) Navigator.pop(ctx);
        showToast(err ?? 'Joined workspace!', tone: err == null ? 'ok' : 'er');
      }),
    ]));
  }

  void _newWorkspace() {
    final name = TextEditingController();
    showTSheet(context, title: 'New workspace', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: name, label: 'Workspace name', hint: 'Design Studio'),
      const SizedBox(height: 16),
      TButton('Create workspace', onPressed: () async {
        if (name.text.trim().isEmpty) return;
        await context.read<WorkspaceStore>().createWorkspace(name.text.trim());
        if (ctx.mounted) Navigator.pop(ctx);
        showToast('Workspace switched', tone: 'ok');
      }),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final active = ws.activeWorkspace;
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Shared Space',
      actions: [
        TIconButton(Icons.link_rounded, tooltip: 'Join by link', onTap: _joinByLinkSheet),
        TIconButton(Icons.person_add_outlined, tooltip: 'Invite', onTap: _invite),
      ],
      children: [
        if (ws.myPendingInvitations.isNotEmpty) ...[
          const SectionHeader('Your Pending Invitations'),
          for (final inv in ws.myPendingInvitations)
            TCard(
              borderColor: p.ac,
              child: Row(children: [
                const IconTile(Icons.mark_email_unread_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Workspace Invite (${asStr(inv['role'], 'editor')})', style: TText.b(p)),
                    Text('You were invited to collaborate', style: TText.sm(p)),
                  ]),
                ),
                TButton('Join', small: true, expand: false, onPressed: () async {
                  final err = await ws.acceptInvitation(inv);
                  showToast(err ?? 'Joined workspace!', tone: err == null ? 'ok' : 'er');
                }),
                const SizedBox(width: 6),
                TIconButton(Icons.close_rounded, tooltip: 'Decline', onTap: () => ws.declineInvitation(asStr(inv['id']))),
              ]),
            ),
        ],
        SectionHeader('Workspaces', action: 'New', onAction: _newWorkspace),
        ChipRow(children: [
          for (final w in ws.workspaces)
            TChip(asStr(w['name'], 'Workspace'), selected: w['id'] == ws.wsId, onTap: () => ws.switchWorkspace(asStr(w['id']))),
        ]),
        if (active != null)
          Builder(builder: (_) {
            final enabled = active['shareable_link_enabled'] == true;
            final token = asStr(active['shareable_token'], asStr(active['id']));
            final wsIdVal = asStr(active['id']);
            final projParam = _shareProjectIds.isEmpty ? '' : '&projects=${_shareProjectIds.join(',')}';
            final shareUrl = 'https://taskora-app.vercel.app/workspace?join=$wsIdVal&token=$token$projParam';
            final appUrl = 'taskora://workspace?join=$wsIdVal&token=$token$projParam';
            return TCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Shareable link', style: TText.b(p)), Text('Opens Taskora app if installed, or web link otherwise', style: TText.sm(p))])),
                  TSwitch(value: enabled, onChanged: ws.toggleShareLink),
                ]),
                if (enabled) ...[
                  if (ws.projects.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Limit link to specific projects (optional):', style: TText.sm(p)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      TChip('All projects', selected: _shareProjectIds.isEmpty, onTap: () => setState(() => _shareProjectIds.clear())),
                      for (final pr in ws.projects)
                        TChip(
                          pr.name,
                          selected: _shareProjectIds.contains(pr.id),
                          onTap: () => setState(() {
                            if (_shareProjectIds.contains(pr.id)) {
                              _shareProjectIds.remove(pr.id);
                            } else {
                              _shareProjectIds.add(pr.id);
                            }
                          }),
                        ),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line)),
                    child: Row(children: [
                      Icon(Icons.link_rounded, color: p.ac, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(shareUrl, maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.sm(p).copyWith(color: p.tx))),
                      const SizedBox(width: 8),
                      TButton('Copy', small: true, expand: false, onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: shareUrl));
                        showToast('Share link copied!', tone: 'ok');
                      }),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TButton('Copy App Direct Link', kind: BtnKind.dark, small: true, icon: Icons.open_in_new_rounded, onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: appUrl));
                        showToast('App link copied (taskora://)', tone: 'ok');
                      }),
                    ),
                  ]),
                ],
              ]),
            );
          }),
        const SectionHeader('Members'),
        ListCard(children: [
          for (final m in ws.members)
            ListRow(
              leading: Avatar(name: m['profile']?['full_name']?.toString() ?? 'Member'),
              title: m['profile']?['full_name']?.toString() ?? 'Workspace Member',
              subtitle: asStr(m['role'], 'member'),
              trailing: Tag(asStr(m['role'], 'owner'), tone: 'ac'),
            ),
        ]),
        if (ws.invitations.isNotEmpty) ...[
          SectionHeader(
            'Invitations',
            action: ws.invitations.any((i) => i['status'] == 'revoked' || i['status'] == 'declined') ? 'Clear revoked' : null,
            onAction: () async {
              final n = await ws.clearRevokedInvitations();
              showToast('Removed $n revoked invitation${n == 1 ? '' : 's'}', tone: 'ok');
            },
          ),
          ListCard(children: [
            for (final inv in ws.invitations)
              ListRow(
                icon: Icons.mail_outline_rounded,
                title: asStr(inv['email']),
                subtitle: '${asStr(inv['role'])} · ${asStr(inv['status'])}',
                trailing: inv['status'] == 'pending'
                    ? TButton('Revoke', kind: BtnKind.dark, small: true, expand: false, onPressed: () => ws.revokeInvitation(asStr(inv['id'])))
                    : TIconButton(Icons.delete_outline_rounded, tooltip: 'Delete invitation', onTap: () => ws.deleteInvitation(asStr(inv['id']))),
              ),
          ]),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ Activity Feed
class ActivityFeedScreen extends StatelessWidget {
  const ActivityFeedScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Activity Feed',
      onRefresh: ws.refreshAll,
      children: [
        if (ws.activityLogs.isEmpty)
          const EmptyState(title: 'No recent activity', subtitle: 'Actions across tasks, projects, notes, and AI appear here.')
        else
          ListCard(children: [
            for (final a in ws.activityLogs)
              ListRow(
                icon: a.actorType == 'ai' ? Icons.auto_awesome_rounded : Icons.bolt_rounded,
                title: a.summary.isEmpty ? '${a.actorName} ${a.action} ${a.entityTitle}' : a.summary,
                subtitle: '${a.actorName} · ${fmtAgo(a.createdAt)}',
                trailing: Tag(a.entityType, tone: a.actorType == 'ai' ? 'ac' : 'default'),
              ),
          ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ Notifications
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _newReminder(BuildContext context, WorkspaceStore ws) {
    final label = TextEditingController();
    var at = DateTime.now().add(const Duration(minutes: 15));
    showTSheet(context, title: 'New reminder', builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TInput(controller: label, label: 'Reminder note', hint: 'Call client back', autofocus: true),
        const SizedBox(height: 12),
        PickerField(
          text: fmtDateTime(at),
          icon: Icons.alarm_rounded,
          onTap: () async {
            final d = await pickDate(ctx, initial: at);
            if (d == null || !ctx.mounted) return;
            final t = await pickTime(ctx, initial: TimeOfDay.fromDateTime(at));
            if (t == null) return;
            setS(() => at = DateTime(d.year, d.month, d.day, t.hour, t.minute));
          },
        ),
        const SizedBox(height: 16),
        TButton('Schedule reminder', onPressed: () async {
          if (label.text.trim().isEmpty) return;
          await ws.createReminder(remindAt: at, label: label.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
          showToast('Reminder scheduled', tone: 'ok');
        }),
      ]);
    }));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final pushOn = ws.userPreferences?['notify_push'] != false;
    return AppScaffold(
      back: true,
      backTo: '/dashboard',
      title: 'Notifications',
      onRefresh: () async {
        await ws.refreshAll();
        await ws.checkDueReminders();
      },
      actions: [
        TIconButton(Icons.alarm_add_rounded, tooltip: 'New reminder', onTap: () => _newReminder(context, ws)),
        TIconButton(Icons.done_all_rounded, tooltip: 'Mark all read', onTap: ws.markAllNotificationsRead),
        if (ws.notifications.isNotEmpty)
          TIconButton(Icons.delete_sweep_outlined, tooltip: 'Clear all', onTap: () async {
            await ws.clearAllNotifications();
            showToast('Notifications cleared', tone: 'info');
          }),
      ],
      children: [
        TCard(
          color: p.s2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const IconTile(Icons.notifications_active_outlined),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Mobile notifications', style: TText.b(p)), Text('${ws.reminders.where((r) => !r.isSent).length} reminders scheduled', style: TText.sm(p))])),
              TSwitch(
                value: pushOn,
                onChanged: (v) => v ? ws.enableMobileNotifications() : ws.updateUserPreferences({'notify_push': false}),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TButton('Allow permission', kind: BtnKind.dark, small: true, onPressed: ws.enableMobileNotifications)),
              const SizedBox(width: 8),
              Expanded(child: TButton('Test alert', small: true, onPressed: ws.sendTestNotification)),
            ]),
          ]),
        ),
        if (ws.notifications.isEmpty)
          const EmptyState(title: 'All caught up', subtitle: 'No notifications right now.', icon: Icons.notifications_none_rounded)
        else
          ListCard(children: [
            for (final n in ws.notifications)
              ListRow(
                icon: n.type == 'warning' ? Icons.warning_amber_rounded : Icons.notifications_rounded,
                title: n.title,
                subtitle: [if (n.body.isNotEmpty) n.body, fmtAgo(n.createdAt)].join(' · '),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (!n.isRead) Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: p.ac, shape: BoxShape.circle)),
                  IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.mu), onPressed: () => ws.deleteNotification(n.id)),
                ]),
                onTap: () {
                  ws.markNotificationRead(n.id);
                  if (n.actionUrl.startsWith('/tasks/')) pushTo(context, n.actionUrl);
                },
              ),
          ]),
      ],
    );
  }
}

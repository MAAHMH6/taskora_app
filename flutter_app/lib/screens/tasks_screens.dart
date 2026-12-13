import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/ops_store.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/attachments_section.dart';
import '../widgets/common.dart';

// ------------------------------------------------------------------ My Tasks
class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});
  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  String _filter = 'all';
  String _query = '';
  bool _search = false;
  bool _showDone = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final ops = context.watch<OpsStore>();
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final q = _query.trim().toLowerCase();

    final list = ws.tasks.where((t) {
      if (q.isNotEmpty && !t.title.toLowerCase().contains(q) && !t.description.toLowerCase().contains(q)) return false;
      if (_filter == 'today') return t.dueDate != null && !t.dueDate!.isAfter(todayEnd);
      if (_filter == 'overdue') return t.isOverdue;
      if (_filter == 'high') return t.priority == 'high' || t.priority == 'urgent';
      return true;
    }).toList();

    final open = list.where((t) => !t.isCompleted).toList();
    final done = list.where((t) => t.isCompleted).toList();

    return AppScaffold(
      tab: 'tasks',
      title: 'My Tasks',
      onRefresh: ws.refreshAll,
      actions: [
        TIconButton(Icons.view_kanban_outlined, tooltip: 'Kanban Board', onTap: () => pushTo(context, '/tasks/board')),
        TIconButton(Icons.repeat_rounded, tooltip: 'Recurring', onTap: () => pushTo(context, '/tasks/recurring')),
        TIconButton(Icons.search_rounded, tooltip: 'Search', onTap: () => setState(() => _search = !_search)),
      ],
      fab: TFab(onTap: () => pushTo(context, '/tasks/new')),
      children: [
        if (_search) TInput(hint: 'Search tasks…', icon: Icons.search_rounded, autofocus: true, onChanged: (v) => setState(() => _query = v)),
        ChipRow(children: [
          TChip('All', selected: _filter == 'all', count: ws.tasks.where((t) => !t.isCompleted).length, onTap: () => setState(() => _filter = 'all')),
          TChip('Today', selected: _filter == 'today', onTap: () => setState(() => _filter = 'today')),
          TChip('Overdue', selected: _filter == 'overdue', count: ws.tasks.where((t) => t.isOverdue).length, onTap: () => setState(() => _filter = 'overdue')),
          TChip('Priority', selected: _filter == 'high', onTap: () => setState(() => _filter = 'high')),
        ]),
        if (open.isEmpty)
          EmptyState(
            title: 'No open tasks',
            subtitle: 'Tap + to create a new task or capture with AI Inbox.',
            icon: Icons.check_circle_outline_rounded,
            action: TButton('New task', small: true, expand: false, onPressed: () => pushTo(context, '/tasks/new')),
          )
        else
          ListCard(children: [
            for (final t in open)
              ListRow(
                leading: TCheck(checked: false, onTap: () => ws.toggleTaskComplete(t)),
                title: ops.emojiFor(t.id).isEmpty ? t.title : '${ops.emojiFor(t.id)} ${t.title}',
                subtitle: [
                  if (t.dueDate != null) fmtShortDate(t.dueDate),
                  if (t.subtasks.isNotEmpty) '${t.subtasks.where((s) => s.isCompleted).length}/${t.subtasks.length} subtasks',
                  if (ws.projectById(t.projectId) != null) ws.projectById(t.projectId)!.name,
                ].join(' · '),
                trailing: t.isOverdue ? const Tag('Overdue', tone: 'er') : Tag(capitalize(t.priority), tone: priorityTone(t.priority)),
                onTap: () => pushTo(context, '/tasks/${t.id}'),
              ),
          ]),
        if (done.isNotEmpty) ...[
          TCard(
            color: p.s2,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onTap: () => setState(() => _showDone = !_showDone),
            child: Row(children: [
              Expanded(child: Text('Completed (${done.length})', style: TText.sm(p).copyWith(color: p.tx))),
              Icon(_showDone ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: p.mu),
            ]),
          ),
          if (_showDone)
            ListCard(children: [
              for (final t in done)
                ListRow(
                  leading: TCheck(checked: true, onTap: () => ws.toggleTaskComplete(t)),
                  title: t.title,
                  titleStyle: TText.b(p).copyWith(color: p.mu, decoration: TextDecoration.lineThrough),
                  onTap: () => pushTo(context, '/tasks/${t.id}'),
                ),
            ]),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ New Task
class NewTaskScreen extends StatefulWidget {
  const NewTaskScreen({super.key, this.initialProjectId});
  final String? initialProjectId;
  @override
  State<NewTaskScreen> createState() => _NewTaskScreenState();
}

class _NewTaskScreenState extends State<NewTaskScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _subInput = TextEditingController();
  String _priority = 'medium';
  String _emoji = '';
  String? _projectId;
  DateTime? _dueDate;
  int _estMinutes = 30;
  String _repeat = 'never';
  final List<String> _subtasks = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _subInput.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      showToast('Enter a task title', tone: 'er');
      return;
    }
    setState(() => _saving = true);
    try {
      final created = await context.read<WorkspaceStore>().createTask(
            title: _title.text,
            description: _desc.text,
            priority: _priority,
            projectId: _projectId,
            dueDate: _dueDate,
            estimatedMinutes: _estMinutes,
            repeatRule: _repeat,
            subtasks: _subtasks,
          );
      if (created != null && _emoji.isNotEmpty && mounted) {
        await context.read<OpsStore>().setTaskEmoji(created.id, _emoji);
      }
      showToast('Task created', tone: 'ok');
      if (mounted) goBack(context, '/tasks');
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
      backTo: '/tasks',
      title: 'New task',
      dock: TButton(_saving ? 'Creating…' : 'Create task', loading: _saving, onPressed: _save),
      children: [
        TInput(controller: _title, label: 'Title', hint: 'What needs to get done?', autofocus: true),
        const FieldLabel('Emoji (optional)'),
        ChipRow(children: [
          TChip('None', selected: _emoji.isEmpty, onTap: () => setState(() => _emoji = '')),
          for (final em in ['🚀', '🎯', '🔥', '💡', '✅', '📦', '🩺', '💻', '🎨', '📅', '⚡', '📝', '📞', '💰', '🧪', '🛠️', '🌟', '📣'])
            TChip(em, selected: _emoji == em, onTap: () => setState(() => _emoji = em)),
        ]),
        TInput(controller: _desc, label: 'Notes', hint: 'Optional details or links…', maxLines: 3, minLines: 2),
        const FieldLabel('Priority'),
        ChipRow(children: [
          for (final pr in ['low', 'medium', 'high', 'urgent']) TChip(capitalize(pr), selected: _priority == pr, onTap: () => setState(() => _priority = pr)),
        ]),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('Due date'),
              PickerField(
                text: _dueDate == null ? 'Select date' : fmtShortDate(_dueDate),
                placeholder: _dueDate == null,
                icon: Icons.calendar_today_rounded,
                onTap: () async {
                  final d = await pickDate(context, initial: _dueDate);
                  if (d != null) setState(() => _dueDate = DateTime(d.year, d.month, d.day, 17));
                },
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('Estimate'),
              PickerField(
                text: '$_estMinutes min',
                icon: Icons.timer_outlined,
                onTap: () {
                  showTSheet(context, title: 'Estimated duration', builder: (ctx) => Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final m in [15, 25, 30, 45, 60, 90, 120])
                      TChip('$m min', selected: _estMinutes == m, onTap: () {
                        setState(() => _estMinutes = m);
                        Navigator.pop(ctx);
                      }),
                  ]));
                },
              ),
            ]),
          ),
        ]),
        if (ws.projects.isNotEmpty) ...[
          const FieldLabel('Project'),
          ChipRow(children: [
            TChip('None', selected: _projectId == null, onTap: () => setState(() => _projectId = null)),
            for (final pr in ws.projects) TChip(pr.name, selected: _projectId == pr.id, onTap: () => setState(() => _projectId = pr.id)),
          ]),
        ],
        const FieldLabel('Repeat'),
        ChipRow(children: [
          for (final r in ['never', 'daily', 'weekly', 'monthly']) TChip(capitalize(r), selected: _repeat == r, onTap: () => setState(() => _repeat = r)),
        ]),
        const FieldLabel('Subtasks'),
        Row(children: [
          Expanded(child: TInput(controller: _subInput, hint: 'Add subtask…', onSubmitted: (_) => _addSub())),
          const SizedBox(width: 8),
          TIconButton(Icons.add_rounded, onTap: _addSub),
        ]),
        for (final (i, s) in _subtasks.indexed)
          TCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Expanded(child: Text(s, style: TText.body(p))),
              IconButton(icon: Icon(Icons.close_rounded, color: p.mu, size: 18), onPressed: () => setState(() => _subtasks.removeAt(i))),
            ]),
          ),
      ],
    );
  }

  void _addSub() {
    final t = _subInput.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _subtasks.add(t);
      _subInput.clear();
    });
  }
}

// ------------------------------------------------------------------ Task Detail
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});
  final String taskId;
  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final _subInput = TextEditingController();
  final _commentInput = TextEditingController();
  bool _suggesting = false;

  @override
  void dispose() {
    _subInput.dispose();
    _commentInput.dispose();
    super.dispose();
  }

  Future<void> _suggestSubtasks(Task task) async {
    setState(() => _suggesting = true);
    final ws = context.read<WorkspaceStore>();
    final (data, err) = await ws.invokeFn('ai-gateway', {'mode': 'suggest_subtasks', 'title': task.title, 'description': task.description});
    if (!mounted) return;
    setState(() => _suggesting = false);
    if (err != null) {
      showToast(err, tone: 'er');
      return;
    }
    final items = asStrList(data?['subtasks']);
    for (final s in items) {
      await ws.addSubtask(task.id, s);
    }
    showToast('Added ${items.length} AI subtasks', tone: 'ok');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final task = ws.taskById(widget.taskId);
    if (task == null) {
      return AppScaffold(back: true, backTo: '/tasks', title: 'Task', children: [const EmptyState(title: 'Task not found')]);
    }
    final proj = ws.projectById(task.projectId);
    return AppScaffold(
      back: true,
      backTo: '/tasks',
      title: 'Task detail',
      actions: [
        TIconButton(Icons.center_focus_strong_rounded, tooltip: 'Focus', onTap: () => pushTo(context, '/focus?taskId=${task.id}')),
        TIconButton(Icons.delete_outline_rounded, tooltip: 'Delete', onTap: () async {
          if (await confirmDialog(context, title: 'Delete task', message: 'Remove "${task.title}"?', confirm: 'Delete', danger: true)) {
            await ws.deleteTask(task.id);
            if (context.mounted) goBack(context, '/tasks');
          }
        }),
      ],
      children: [
        TCard(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TCheck(checked: task.isCompleted, onTap: () => ws.toggleTaskComplete(task), size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  context.watch<OpsStore>().emojiFor(task.id).isEmpty
                      ? task.title
                      : '${context.watch<OpsStore>().emojiFor(task.id)} ${task.title}',
                  style: TText.h2(p).copyWith(decoration: task.isCompleted ? TextDecoration.lineThrough : null),
                ),
                if (task.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(task.description, style: TText.body(p).copyWith(color: p.mu))),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Tag(capitalize(task.priority), tone: priorityTone(task.priority)),
                  Tag(task.status.replaceAll('_', ' ')),
                  if (task.dueDate != null) Tag(fmtShortDate(task.dueDate), tone: task.isOverdue ? 'er' : 'bl'),
                  if (proj != null) Tag(proj.name, tone: 'ac'),
                  Tag('${task.estimatedMinutes} min est'),
                ]),
              ]),
            ),
          ]),
        ),
        const FieldLabel('Status'),
        Seg<String>(
          options: const [('todo', 'To do'), ('in_progress', 'In progress'), ('done', 'Done')],
          value: task.status,
          onChanged: (s) => ws.updateTask(task.id, {'status': s, 'is_completed': s == 'done', 'completed_at': s == 'done' ? DateTime.now().toUtc().toIso8601String() : null}),
        ),
        const FieldLabel('Emoji'),
        ChipRow(children: [
          TChip('None', selected: context.watch<OpsStore>().emojiFor(task.id).isEmpty, onTap: () => context.read<OpsStore>().setTaskEmoji(task.id, '')),
          for (final em in ['🚀', '🎯', '🔥', '💡', '✅', '📦', '🩺', '💻', '🎨', '📅', '⚡', '📝', '📞', '💰', '🧪', '🛠️', '🌟', '📣'])
            TChip(em, selected: context.watch<OpsStore>().emojiFor(task.id) == em, onTap: () => context.read<OpsStore>().setTaskEmoji(task.id, em)),
        ]),
        const FieldLabel('Priority'),
        ChipRow(children: [
          for (final pr in ['low', 'medium', 'high', 'urgent'])
            TChip(capitalize(pr), selected: task.priority == pr, onTap: () => ws.updateTask(task.id, {'priority': pr})),
        ]),
        Row(children: [
          Expanded(
            child: PickerField(
              text: task.dueDate == null ? 'Set due date' : fmtShortDate(task.dueDate),
              icon: Icons.event_rounded,
              onTap: () async {
                final d = await pickDate(context, initial: task.dueDate);
                if (d != null) await ws.updateTask(task.id, {'due_date': DateTime(d.year, d.month, d.day, 17).toUtc().toIso8601String()});
              },
            ),
          ),
          const SizedBox(width: 10),
          TButton('Remind me', kind: BtnKind.dark, small: true, expand: false, icon: Icons.alarm_add_rounded, onPressed: () async {
            final d = await pickDate(context);
            if (d == null || !context.mounted) return;
            final t = await pickTime(context);
            if (t == null) return;
            final at = DateTime(d.year, d.month, d.day, t.hour, t.minute);
            await ws.createReminder(taskId: task.id, remindAt: at, label: task.title);
            showToast('Reminder scheduled', tone: 'ok');
          }),
        ]),
        SectionHeader('Subtasks (${task.subtasks.where((s) => s.isCompleted).length}/${task.subtasks.length})', action: _suggesting ? 'Thinking…' : 'AI suggest', onAction: _suggesting ? null : () => _suggestSubtasks(task)),
        if (task.subtasks.isNotEmpty)
          ListCard(children: [
            for (final s in task.subtasks)
              ListRow(
                leading: TCheck(checked: s.isCompleted, onTap: () => ws.toggleSubtask(s)),
                title: s.title,
                titleStyle: TText.body(p).copyWith(color: s.isCompleted ? p.mu : p.tx, decoration: s.isCompleted ? TextDecoration.lineThrough : null),
                trailing: IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.mu), onPressed: () => ws.deleteSubtask(s)),
              ),
          ]),
        Row(children: [
          Expanded(child: TInput(controller: _subInput, hint: 'Add subtask…')),
          const SizedBox(width: 8),
          TIconButton(Icons.add_rounded, onTap: () async {
            final t = _subInput.text.trim();
            if (t.isEmpty) return;
            _subInput.clear();
            await ws.addSubtask(task.id, t);
          }),
        ]),
        AttachmentsSection(taskId: task.id),
        const SectionHeader('Assignment & Approval'),
        Builder(builder: (context) {
          final ops = context.watch<OpsStore>();
          final meta = ops.metaFor(task.id);
          final comments = ops.commentsFor(task.id);
          final approvalTone = meta.approvalStatus == 'approved'
              ? 'ok'
              : meta.approvalStatus == 'pending'
                  ? 'wn'
                  : meta.approvalStatus == 'changes_requested'
                      ? 'er'
                      : 'default';
          final approvalLabel = meta.approvalStatus == 'approved'
              ? 'Approved'
              : meta.approvalStatus == 'pending'
                  ? 'Pending Approval'
                  : meta.approvalStatus == 'changes_requested'
                      ? 'Changes Requested'
                      : 'Draft';
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TCard(
              glass: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Assignee', style: TText.sm(p)),
                      const SizedBox(height: 2),
                      Text(meta.assignee.isEmpty ? 'Unassigned' : meta.assignee, style: TText.b(p)),
                    ]),
                  ),
                  Tag(approvalLabel, tone: approvalTone),
                  const SizedBox(width: 8),
                  TIconButton(Icons.person_add_alt_1_rounded, tooltip: 'Assign', onTap: () {
                    final ctrl = TextEditingController(text: meta.assignee);
                    showTSheet(context, title: 'Assign Task', builder: (ctx) => Column(children: [
                      TInput(controller: ctrl, label: 'Team Member Name', hint: 'e.g. Ayesha / Self'),
                      const SizedBox(height: 14),
                      TButton('Save Assignee', onPressed: () async {
                        await ops.setAssignee(task.id, ctrl.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }),
                    ]));
                  }),
                ]),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (meta.approvalStatus != 'pending')
                    TButton('Submit for Approval', small: true, expand: false, icon: Icons.send_rounded, onPressed: () async {
                      await ops.submitForApproval(task.id, author: ws.fullName ?? 'Member');
                      if (context.mounted) showToast('Submitted for approval', tone: 'ok');
                    }),
                  if (meta.approvalStatus == 'pending') ...[
                    TButton('Approve', small: true, expand: false, icon: Icons.check_rounded, onPressed: () async {
                      await ops.reviewApproval(task.id, approved: true, reviewer: ws.fullName ?? 'Manager');
                      if (!task.isCompleted) await ws.toggleTaskComplete(task);
                      if (context.mounted) showToast('Approved & completed', tone: 'ok');
                    }),
                    TButton('Request Changes', small: true, expand: false, kind: BtnKind.dark, icon: Icons.edit_note_rounded, onPressed: () async {
                      await ops.reviewApproval(task.id, approved: false, reviewer: ws.fullName ?? 'Manager');
                      if (context.mounted) showToast('Changes requested', tone: 'info');
                    }),
                  ],
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            SectionHeader('Discussion (${comments.length})'),
            if (comments.isNotEmpty)
              ListCard(children: [
                for (final c in comments)
                  ListRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: '${c.author} · ${fmtShortDate(c.createdAt)}',
                    subtitle: c.body,
                  ),
              ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TInput(controller: _commentInput, hint: 'Write a comment or status update…')),
              const SizedBox(width: 8),
              TIconButton(Icons.send_rounded, onTap: () async {
                final text = _commentInput.text.trim();
                if (text.isEmpty) return;
                _commentInput.clear();
                await ops.addComment(task.id, author: ws.fullName ?? 'You', body: text);
              }),
            ]),
          ]);
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Task Sheet (Spreadsheet Format)
class TaskBoardScreen extends StatefulWidget {
  const TaskBoardScreen({super.key});
  @override
  State<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends State<TaskBoardScreen> {
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    const statuses = [('todo', 'To do'), ('in_progress', 'In progress'), ('done', 'Done')];
    final rows = _statusFilter == 'all' ? ws.tasks : ws.tasks.where((t) => t.status == _statusFilter).toList();

    return AppScaffold(
      back: true,
      backTo: '/tasks',
      title: 'Task Sheet',
      actions: [TIconButton(Icons.add_rounded, onTap: () => pushTo(context, '/tasks/new'))],
      children: [
        ChipRow(children: [
          TChip('All', selected: _statusFilter == 'all', count: ws.tasks.length, onTap: () => setState(() => _statusFilter = 'all')),
          for (final s in statuses)
            TChip(s.$2, selected: _statusFilter == s.$1, count: ws.tasks.where((t) => t.status == s.$1).length, onTap: () => setState(() => _statusFilter = s.$1)),
        ]),
        if (rows.isEmpty)
          EmptyState(
            title: 'No tasks in sheet',
            subtitle: 'Add a task or switch filter to view rows.',
            icon: Icons.table_chart_outlined,
            action: TButton('New task', small: true, expand: false, onPressed: () => pushTo(context, '/tasks/new')),
          )
        else
          TCard(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                horizontalMargin: 14,
                headingRowHeight: 44,
                dataRowMinHeight: 50,
                dataRowMaxHeight: 60,
                dividerThickness: 1,
                headingRowColor: WidgetStateProperty.all(p.s2),
                columns: [
                  DataColumn(label: Text('', style: TText.lab(p))),
                  DataColumn(label: Text('TASK', style: TText.lab(p))),
                  DataColumn(label: Text('STATUS', style: TText.lab(p))),
                  DataColumn(label: Text('PRIORITY', style: TText.lab(p))),
                  DataColumn(label: Text('PROJECT', style: TText.lab(p))),
                  DataColumn(label: Text('DUE', style: TText.lab(p))),
                ],
                rows: [
                  for (final t in rows)
                    DataRow(cells: [
                      DataCell(TCheck(checked: t.isCompleted, onTap: () => ws.toggleTaskComplete(t), size: 20)),
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 190),
                          child: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TText.b(p).copyWith(
                              fontSize: 13.5,
                              color: t.isCompleted ? p.mu : p.tx,
                              decoration: t.isCompleted ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        onTap: () => pushTo(context, '/tasks/${t.id}'),
                      ),
                      DataCell(
                        PopupMenuButton<String>(
                          color: p.s1,
                          onSelected: (s) => ws.updateTask(t.id, {
                            'status': s,
                            'is_completed': s == 'done',
                            'completed_at': s == 'done' ? DateTime.now().toUtc().toIso8601String() : null,
                          }),
                          itemBuilder: (_) => [for (final c in statuses) PopupMenuItem(value: c.$1, child: Text(c.$2))],
                          child: Tag(
                            t.status == 'done' ? 'Done' : t.status == 'in_progress' ? 'In progress' : 'To do',
                            tone: t.status == 'done' ? 'ok' : t.status == 'in_progress' ? 'ac' : 'default',
                          ),
                        ),
                      ),
                      DataCell(Tag(capitalize(t.priority), tone: priorityTone(t.priority))),
                      DataCell(Text(ws.projectById(t.projectId)?.name ?? '—', style: TText.sm(p))),
                      DataCell(Text(t.dueDate == null ? '—' : fmtShortDate(t.dueDate), style: TText.sm(p).copyWith(color: t.isOverdue ? p.er : p.mu))),
                    ]),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Recurring & Templates
class RecurringTemplatesScreen extends StatefulWidget {
  const RecurringTemplatesScreen({super.key});
  @override
  State<RecurringTemplatesScreen> createState() => _RecurringTemplatesScreenState();
}

class _RecurringTemplatesScreenState extends State<RecurringTemplatesScreen> {
  String _tab = 'recurring';

  void _newRecurring() {
    final title = TextEditingController();
    var rule = 'daily';
    showTSheet(context, title: 'New recurring task', builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TInput(controller: title, label: 'Title', hint: 'Morning planning'),
        const SizedBox(height: 12),
        ChipRow(children: [
          for (final r in ['daily', 'weekly', 'weekdays', 'monthly']) TChip(capitalize(r), selected: rule == r, onTap: () => setS(() => rule = r)),
        ]),
        const SizedBox(height: 16),
        TButton('Save', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          await context.read<WorkspaceStore>().createRecurringTask({'title': title.text.trim(), 'schedule_rule': rule, 'schedule_label': capitalize(rule), 'priority': 'medium', 'is_active': true});
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]);
    }));
  }

  void _newTemplate() {
    final name = TextEditingController();
    final tasks = TextEditingController();
    showTSheet(context, title: 'New task template', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: name, label: 'Template name', hint: 'Weekly review'),
      const SizedBox(height: 12),
      TInput(controller: tasks, label: 'Tasks (one per line)', hint: 'Clear inbox\nReview calendar\nPlan top 3', maxLines: 4, minLines: 3),
      const SizedBox(height: 16),
      TButton('Save template', onPressed: () async {
        final lines = tasks.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).map((t) => {'title': t, 'priority': 'medium', 'estimated_minutes': 25}).toList();
        if (name.text.trim().isEmpty || lines.isEmpty) return;
        await context.read<WorkspaceStore>().createTaskTemplate({'name': name.text.trim(), 'category': 'General', 'tasks_json': lines});
        if (ctx.mounted) Navigator.pop(ctx);
      }),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/tasks',
      title: 'Recurring & Templates',
      actions: [TIconButton(Icons.add_rounded, onTap: _tab == 'recurring' ? _newRecurring : _newTemplate)],
      children: [
        Seg<String>(options: const [('recurring', 'Recurring'), ('templates', 'Templates')], value: _tab, onChanged: (v) => setState(() => _tab = v)),
        if (_tab == 'recurring') ...[
          if (ws.recurringTasks.isEmpty)
            EmptyState(title: 'No recurring tasks', subtitle: 'Automate daily or weekly habits.', action: TButton('Create recurring task', small: true, expand: false, onPressed: _newRecurring))
          else
            ListCard(children: [
              for (final r in ws.recurringTasks)
                ListRow(
                  icon: Icons.repeat_rounded,
                  title: asStr(r['title']),
                  subtitle: asStr(r['schedule_label'], asStr(r['schedule_rule'])),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    TSwitch(value: r['is_active'] == true, onChanged: (_) => ws.toggleRecurringTask(r)),
                    IconButton(icon: Icon(Icons.delete_outline_rounded, color: p.mu, size: 18), onPressed: () => ws.deleteRecurringTask(asStr(r['id']))),
                  ]),
                ),
            ]),
        ] else ...[
          if (ws.taskTemplates.isEmpty)
            EmptyState(title: 'No templates yet', subtitle: 'Save reusable checklists and apply them with one tap.', action: TButton('Create template', small: true, expand: false, onPressed: _newTemplate))
          else
            for (final tpl in ws.taskTemplates)
              TCard(
                child: Row(children: [
                  const IconTile(Icons.layers_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(asStr(tpl['name']), style: TText.b(p)),
                      Text('${asMapList(tpl['tasks_json']).length} tasks', style: TText.sm(p)),
                    ]),
                  ),
                  TButton('Apply', small: true, expand: false, onPressed: () async {
                    final n = await ws.applyTaskTemplate(tpl);
                    showToast('Created $n tasks from template', tone: 'ok');
                  }),
                  IconButton(icon: Icon(Icons.delete_outline_rounded, color: p.mu), onPressed: () => ws.deleteTaskTemplate(asStr(tpl['id']))),
                ]),
              ),
        ],
      ],
    );
  }
}

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../state/ops_store.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/attachments_section.dart';
import '../widgets/common.dart';

// ------------------------------------------------------------------ Projects
class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _status = 'active';

  static const _projectIcons = <String, IconData>{
    'folder': Icons.folder_rounded,
    'rocket': Icons.rocket_launch_rounded,
    'code': Icons.code_rounded,
    'store': Icons.storefront_rounded,
    'design': Icons.palette_outlined,
    'work': Icons.business_center_rounded,
    'health': Icons.local_hospital_rounded,
    'star': Icons.star_rounded,
    'analytics': Icons.bar_chart_rounded,
    'bolt': Icons.bolt_rounded,
    'layers': Icons.layers_rounded,
    'calendar': Icons.calendar_month_rounded,
    'camera': Icons.camera_alt_rounded,
    'music': Icons.music_note_rounded,
    'book': Icons.menu_book_rounded,
    'globe': Icons.public_rounded,
  };

  Future<String?> _pickProjectImage() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.first;
    final bytes = f.bytes;
    if (bytes == null) return null;
    if (bytes.length > 1500000) {
      showToast('Please choose an image under 1.5 MB', tone: 'wn');
      return null;
    }
    final ext = (f.extension ?? 'png').toLowerCase();
    final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : ext == 'webp' ? 'image/webp' : 'image/png';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  void _newProject() {
    final name = TextEditingController();
    final desc = TextEditingController();
    var color = '#C5F45B';
    var visual = 'icon:folder';
    showTSheet(context, title: 'New project', builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      final p = ctx.palR;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TInput(controller: name, label: 'Project name', hint: 'Website Redesign', autofocus: true),
        const SizedBox(height: 12),
        TInput(controller: desc, label: 'Description', hint: 'Optional goal…', maxLines: 2),
        const SizedBox(height: 12),
        const FieldLabel('Project Logo / Image'),
        Row(children: [
          _ProjectBadge(visual: visual, color: hexColor(color), size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final e in _projectIcons.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TIconButton(
                      e.value,
                      tooltip: e.key,
                      onTap: () => setS(() => visual = 'icon:${e.key}'),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          TChip('Image', icon: Icons.image_outlined, selected: visual.startsWith('data:image'), onTap: () async {
            final img = await _pickProjectImage();
            if (img != null) setS(() => visual = img);
          }),
        ]),
        const SizedBox(height: 12),
        const FieldLabel('Color'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final hex in accentSwatches)
            GestureDetector(
              onTap: () => setS(() => color = hex),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: hexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(color: color == hex ? p.tx : Colors.transparent, width: 3),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        TButton('Create project', onPressed: () async {
          if (name.text.trim().isEmpty) return;
          final created = await context.read<WorkspaceStore>().createProject(name: name.text, color: color, description: desc.text);
          if (created != null && ctx.mounted) {
            await ctx.read<OpsStore>().setProjectVisual(created.id, visual);
          }
          if (ctx.mounted) Navigator.pop(ctx);
          showToast('Project created', tone: 'ok');
        }),
      ]);
    }));
  }

  void _editProjectVisual(String projectId, Color color, String currentVisual) {
    var visual = currentVisual;
    showTSheet(context, title: 'Project Logo & Image', builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: _ProjectBadge(visual: visual, color: color, size: 64)),
        const SizedBox(height: 14),
        TButton('Upload Custom Image', icon: Icons.photo_library_outlined, onPressed: () async {
          final img = await _pickProjectImage();
          if (img != null && ctx.mounted) {
            await ctx.read<OpsStore>().setProjectVisual(projectId, img);
            if (ctx.mounted) Navigator.pop(ctx);
            showToast('Project image updated', tone: 'ok');
          }
        }),
        const SizedBox(height: 14),
        const FieldLabel('Or choose an icon'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final e in _projectIcons.entries)
            TIconButton(
              e.value,
              onTap: () async {
                await ctx.read<OpsStore>().setProjectVisual(projectId, 'icon:${e.key}');
                if (ctx.mounted) Navigator.pop(ctx);
                showToast('Project logo updated', tone: 'ok');
              },
            ),
        ]),
      ]);
    }));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final list = ws.projects.where((pr) => pr.status == _status).toList();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Projects',
      onRefresh: ws.refreshAll,
      actions: [TIconButton(Icons.timeline_rounded, tooltip: 'Timeline', onTap: () => pushTo(context, '/timeline'))],
      fab: TFab(onTap: _newProject),
      children: [
        Seg<String>(options: const [('active', 'Active'), ('archived', 'Archived')], value: _status, onChanged: (v) => setState(() => _status = v)),
        if (list.isEmpty)
          EmptyState(title: 'No $_status projects', subtitle: 'Group related tasks, notes, and milestones together.', icon: Icons.folder_outlined, action: TButton('New project', small: true, expand: false, onPressed: _newProject))
        else
          for (final pr in list)
            Builder(builder: (_) {
              final ops = context.watch<OpsStore>();
              final all = ws.tasks.where((t) => t.projectId == pr.id).toList();
              final done = all.where((t) => t.isCompleted).length;
              final ratio = all.isEmpty ? 0.0 : done / all.length;
              final visual = ops.visualForProject(pr.id);
              return TCard(
                onTap: () => pushTo(context, '/projects/${pr.id}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Pressable(
                      onTap: () => _editProjectVisual(pr.id, hexColor(pr.color), visual),
                      child: _ProjectBadge(visual: visual, color: hexColor(pr.color), size: 36),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(pr.name, style: TText.b(p))),
                    Tag('$done/${all.length}', tone: 'ac'),
                  ]),
                  if (pr.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(pr.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TText.sm(p))),
                  const SizedBox(height: 10),
                  TProgressBar(value: ratio, color: hexColor(pr.color)),
                ]),
              );
            }),
      ],
    );
  }
}

class _ProjectBadge extends StatelessWidget {
  const _ProjectBadge({required this.visual, required this.color, this.size = 36});
  final String visual;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget inner;
    if (visual.startsWith('data:image') && visual.contains(',')) {
      try {
        final bytes = base64Decode(visual.split(',').last);
        inner = Image.memory(bytes, width: size, height: size, fit: BoxFit.cover);
      } catch (_) {
        inner = Icon(Icons.folder_rounded, color: contrastOn(color), size: size * 0.54);
      }
    } else if (visual.startsWith('icon:')) {
      final key = visual.substring(5);
      final ic = _ProjectsScreenState._projectIcons[key] ?? Icons.folder_rounded;
      inner = Icon(ic, color: contrastOn(color), size: size * 0.54);
    } else {
      inner = Icon(Icons.folder_rounded, color: contrastOn(color), size: size * 0.54);
    }
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.3)),
      alignment: Alignment.center,
      child: inner,
    );
  }
}

// ------------------------------------------------------------------ Project Overview
class ProjectOverviewScreen extends StatefulWidget {
  const ProjectOverviewScreen({super.key, required this.projectId});
  final String projectId;
  @override
  State<ProjectOverviewScreen> createState() => _ProjectOverviewScreenState();
}

class _ProjectOverviewScreenState extends State<ProjectOverviewScreen> {
  String _tab = 'tasks';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final pr = ws.projectById(widget.projectId);
    if (pr == null) return const AppScaffold(back: true, backTo: '/projects', title: 'Project', children: [EmptyState(title: 'Project not found')]);

    final tasks = ws.tasks.where((t) => t.projectId == pr.id).toList();
    final notes = ws.notes.where((n) => n.projectId == pr.id).toList();
    final done = tasks.where((t) => t.isCompleted).length;
    final c = hexColor(pr.color);

    return AppScaffold(
      back: true,
      backTo: '/projects',
      title: pr.name,
      actions: [
        TIconButton(Icons.timeline_rounded, tooltip: 'Timeline', onTap: () => pushTo(context, '/projects/${pr.id}/timeline')),
        TIconButton(Icons.delete_outline_rounded, tooltip: 'Delete', onTap: () async {
          if (await confirmDialog(context, title: 'Delete project', message: 'Delete "${pr.name}"?', confirm: 'Delete', danger: true)) {
            await ws.deleteProject(pr.id);
            if (context.mounted) goBack(context, '/projects');
          }
        }),
      ],
      fab: TFab(onTap: () => pushTo(context, '/tasks/new?projectId=${pr.id}')),
      children: [
        TCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(child: Text(pr.name, style: TText.h2(p))),
              Tag(capitalize(pr.status), tone: pr.status == 'active' ? 'ok' : 'default'),
            ]),
            if (pr.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(pr.description, style: TText.sm(p))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TProgressBar(value: tasks.isEmpty ? 0 : done / tasks.length, color: c)),
              const SizedBox(width: 10),
              Text('$done / ${tasks.length} done', style: TText.sm(p)),
            ]),
          ]),
        ),
        Seg<String>(options: const [('tasks', 'Tasks'), ('notes', 'Notes'), ('info', 'Info')], value: _tab, onChanged: (v) => setState(() => _tab = v)),
        if (_tab == 'tasks') ...[
          if (tasks.isEmpty)
            EmptyState(title: 'No project tasks', action: TButton('Add task', small: true, expand: false, onPressed: () => pushTo(context, '/tasks/new?projectId=${pr.id}')))
          else
            ListCard(children: [
              for (final t in tasks)
                ListRow(
                  leading: TCheck(checked: t.isCompleted, onTap: () => ws.toggleTaskComplete(t)),
                  title: t.title,
                  subtitle: t.dueDate == null ? null : fmtShortDate(t.dueDate),
                  trailing: Tag(capitalize(t.priority), tone: priorityTone(t.priority)),
                  onTap: () => pushTo(context, '/tasks/${t.id}'),
                ),
            ]),
        ] else if (_tab == 'notes') ...[
          if (notes.isEmpty)
            EmptyState(title: 'No project notes', action: TButton('New note', small: true, expand: false, onPressed: () => pushTo(context, '/notes/new')))
          else
            for (final n in notes)
              TCard(onTap: () => pushTo(context, '/notes/${n.id}'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n.title, style: TText.b(p)), const SizedBox(height: 4), Text(n.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: TText.sm(p))])),
        ] else
          TCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TButton(pr.status == 'active' ? 'Archive project' : 'Restore project', kind: BtnKind.dark, onPressed: () => ws.updateProject(pr.id, {'status': pr.status == 'active' ? 'archived' : 'active'})),
            ]),
          ),
        AttachmentsSection(projectId: pr.id),
      ],
    );
  }
}

// ------------------------------------------------------------------ Project Timeline
class ProjectTimelineScreen extends StatefulWidget {
  const ProjectTimelineScreen({super.key, this.projectId});
  final String? projectId;
  @override
  State<ProjectTimelineScreen> createState() => _ProjectTimelineScreenState();
}

class _ProjectTimelineScreenState extends State<ProjectTimelineScreen> {
  String _range = '2w';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final items = (widget.projectId == null ? ws.tasks : ws.tasks.where((t) => t.projectId == widget.projectId)).toList();
    final now = DateTime.now();
    final days = _range == '1w' ? 7 : _range == '2w' ? 14 : 30;
    final startWindow = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 2));

    return AppScaffold(
      back: true,
      backTo: widget.projectId == null ? '/projects' : '/projects/${widget.projectId}',
      title: 'Timeline',
      children: [
        Seg<String>(options: const [('1w', '1 Week'), ('2w', '2 Weeks'), ('1m', '1 Month')], value: _range, onChanged: (v) => setState(() => _range = v)),
        if (items.isEmpty)
          const EmptyState(title: 'No scheduled tasks', subtitle: 'Add due dates to tasks to see them plotted on the timeline.')
        else
          for (final t in items)
            Builder(builder: (_) {
              final end = t.dueDate ?? now.add(const Duration(days: 2));
              final start = t.startDate ?? end.subtract(const Duration(days: 2));
              final leftFrac = (start.difference(startWindow).inHours / (days * 24)).clamp(0.0, 0.85);
              final widthFrac = ((end.difference(start).inHours.clamp(12, days * 24)) / (days * 24)).clamp(0.12, 1.0 - leftFrac);
              final proj = ws.projectById(t.projectId);
              final barColor = proj != null ? hexColor(proj.color) : p.ac;
              return TCard(
                onTap: () => pushTo(context, '/tasks/${t.id}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(t.title, style: TText.b(p), overflow: TextOverflow.ellipsis)),
                    Text(t.dueDate == null ? 'Flexible' : fmtShortDate(t.dueDate), style: TText.sm(p)),
                  ]),
                  const SizedBox(height: 10),
                  LayoutBuilder(builder: (_, box) {
                    return Container(
                      height: 16,
                      width: box.maxWidth,
                      decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(99)),
                      child: Stack(children: [
                        Positioned(
                          left: box.maxWidth * leftFrac,
                          width: box.maxWidth * widthFrac,
                          top: 2,
                          bottom: 2,
                          child: Container(decoration: BoxDecoration(color: t.isCompleted ? p.ok : barColor, borderRadius: BorderRadius.circular(99))),
                        ),
                      ]),
                    );
                  }),
                ]),
              );
            }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Calendar Month
class CalendarMonthScreen extends StatefulWidget {
  const CalendarMonthScreen({super.key});
  @override
  State<CalendarMonthScreen> createState() => _CalendarMonthScreenState();
}

class _CalendarMonthScreenState extends State<CalendarMonthScreen> {
  DateTime _cursor = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selected = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final first = DateTime(_cursor.year, _cursor.month, 1);
    final offset = (first.weekday + 6) % 7; // Mon = 0
    final gridStart = first.subtract(Duration(days: offset));
    final days = [for (var i = 0; i < 42; i++) gridStart.add(Duration(days: i))];

    bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    final dayEvents = ws.events.where((e) => sameDay(e.startAt, _selected)).toList();
    final dayTasks = ws.tasks.where((t) => t.dueDate != null && sameDay(t.dueDate!, _selected)).toList();

    return AppScaffold(
      tab: 'calendar',
      title: DateFormat('MMMM yyyy').format(_cursor),
      actions: [
        TIconButton(Icons.chevron_left_rounded, onTap: () => setState(() => _cursor = DateTime(_cursor.year, _cursor.month - 1, 1))),
        TIconButton(Icons.chevron_right_rounded, onTap: () => setState(() => _cursor = DateTime(_cursor.year, _cursor.month + 1, 1))),
        TIconButton(Icons.view_day_outlined, tooltip: 'Day view', onTap: () => pushTo(context, '/calendar/day?date=${dateOnlyIso(_selected)}')),
      ],
      fab: TFab(onTap: () => pushTo(context, '/calendar/new?date=${dateOnlyIso(_selected)}')),
      children: [
        TCard(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(child: Center(child: Text(w, style: TText.lab(p)))),
            ]),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 42,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
              itemBuilder: (_, i) {
                final d = days[i];
                final inMonth = d.month == _cursor.month;
                final isSel = sameDay(d, _selected);
                final isToday = sameDay(d, DateTime.now());
                final hasDot = ws.events.any((e) => sameDay(e.startAt, d)) || ws.tasks.any((t) => t.dueDate != null && sameDay(t.dueDate!, d));
                return GestureDetector(
                  onTap: () => setState(() => _selected = d),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSel ? p.ac : isToday ? p.s2 : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: isSel ? p.onac : inMonth ? p.tx : p.mu.withValues(alpha: 0.45))),
                      const SizedBox(height: 2),
                      Container(width: 5, height: 5, decoration: BoxDecoration(color: hasDot ? (isSel ? p.onac : p.ac) : Colors.transparent, shape: BoxShape.circle)),
                    ]),
                  ),
                );
              },
            ),
          ]),
        ),
        SectionHeader(DateFormat('EEEE, d MMM').format(_selected), action: 'Day view', onAction: () => pushTo(context, '/calendar/day?date=${dateOnlyIso(_selected)}')),
        if (dayEvents.isEmpty && dayTasks.isEmpty)
          EmptyState(title: 'Free day', subtitle: 'No events or tasks due.', icon: Icons.event_available_rounded, action: TButton('Add event', small: true, expand: false, onPressed: () => pushTo(context, '/calendar/new?date=${dateOnlyIso(_selected)}')))
        else ...[
          for (final ev in dayEvents)
            TCard(
              child: Row(children: [
                Container(width: 4, height: 36, decoration: BoxDecoration(color: hexColor(ev.color), borderRadius: BorderRadius.circular(9))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ev.title, style: TText.b(p)), Text('${fmtTime(ev.startAt)} – ${fmtTime(ev.endAt)}', style: TText.sm(p))])),
                IconButton(icon: Icon(Icons.delete_outline_rounded, color: p.mu, size: 19), onPressed: () => ws.deleteEvent(ev.id)),
              ]),
            ),
          for (final t in dayTasks)
            TCard(
              onTap: () => pushTo(context, '/tasks/${t.id}'),
              child: Row(children: [
                TCheck(checked: t.isCompleted, onTap: () => ws.toggleTaskComplete(t)),
                const SizedBox(width: 10),
                Expanded(child: Text(t.title, style: TText.b(p))),
                Tag(capitalize(t.priority), tone: priorityTone(t.priority)),
              ]),
            ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ Calendar Day
class CalendarDayScreen extends StatelessWidget {
  const CalendarDayScreen({super.key, this.dateIso});
  final String? dateIso;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final day = (dateIso != null ? DateTime.tryParse(dateIso!) : null) ?? DateTime.now();
    bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    final dayEvents = ws.events.where((e) => sameDay(e.startAt, day)).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

    return AppScaffold(
      back: true,
      backTo: '/calendar',
      title: DateFormat('EEE, d MMM').format(day),
      fab: TFab(onTap: () => pushTo(context, '/calendar/new?date=${dateOnlyIso(day)}')),
      children: [
        for (var h = 7; h <= 21; h++)
          Builder(builder: (_) {
            final slotEvents = dayEvents.where((e) => e.startAt.hour == h).toList();
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 52, child: Padding(padding: const EdgeInsets.only(top: 4), child: Text('${h.toString().padLeft(2, '0')}:00', style: TText.sm(p)))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Divider(height: 1, color: p.line),
                  if (slotEvents.isEmpty)
                    const SizedBox(height: 36)
                  else
                    for (final ev in slotEvents)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: hexColor(ev.color).withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12), border: Border.all(color: hexColor(ev.color))),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ev.title, style: TText.b(p)), Text('${fmtTime(ev.startAt)} – ${fmtTime(ev.endAt)}', style: TText.sm(p))])),
                          IconButton(icon: Icon(Icons.close_rounded, color: p.mu, size: 18), onPressed: () => ws.deleteEvent(ev.id)),
                        ]),
                      ),
                ]),
              ),
            ]);
          }),
      ],
    );
  }
}

// ------------------------------------------------------------------ New Event
class NewEventScreen extends StatefulWidget {
  const NewEventScreen({super.key, this.dateIso});
  final String? dateIso;
  @override
  State<NewEventScreen> createState() => _NewEventScreenState();
}

class _NewEventScreenState extends State<NewEventScreen> {
  final _title = TextEditingController();
  late DateTime _day;
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 11, minute: 0);
  String _type = 'event';
  int? _reminder = 15;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _day = (widget.dateIso != null ? DateTime.tryParse(widget.dateIso!) : null) ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      showToast('Enter an event title', tone: 'er');
      return;
    }
    final startAt = DateTime(_day.year, _day.month, _day.day, _start.hour, _start.minute);
    var endAt = DateTime(_day.year, _day.month, _day.day, _end.hour, _end.minute);
    if (!endAt.isAfter(startAt)) endAt = startAt.add(const Duration(hours: 1));
    setState(() => _saving = true);
    try {
      await context.read<WorkspaceStore>().createEvent(title: _title.text.trim(), eventType: _type, startAt: startAt, endAt: endAt, reminderMinutes: _reminder);
      showToast('Event added', tone: 'ok');
      if (mounted) goBack(context, '/calendar');
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      back: true,
      backTo: '/calendar',
      title: 'New event',
      dock: TButton(_saving ? 'Saving…' : 'Save event', loading: _saving, onPressed: _save),
      children: [
        TInput(controller: _title, label: 'Title', hint: 'Design review', autofocus: true),
        const FieldLabel('Type'),
        Seg<String>(options: const [('event', 'Event'), ('appointment', 'Meeting'), ('task_block', 'Focus block')], value: _type, onChanged: (v) => setState(() => _type = v)),
        const FieldLabel('Date'),
        PickerField(text: DateFormat('EEEE, d MMM yyyy').format(_day), icon: Icons.calendar_today_rounded, onTap: () async {
          final d = await pickDate(context, initial: _day);
          if (d != null) setState(() => _day = d);
        }),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('Start'),
              PickerField(text: _start.format(context), icon: Icons.schedule_rounded, onTap: () async {
                final t = await pickTime(context, initial: _start);
                if (t != null) setState(() => _start = t);
              }),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('End'),
              PickerField(text: _end.format(context), icon: Icons.schedule_rounded, onTap: () async {
                final t = await pickTime(context, initial: _end);
                if (t != null) setState(() => _end = t);
              }),
            ]),
          ),
        ]),
        const FieldLabel('Reminder'),
        ChipRow(children: [
          for (final m in [null, 5, 15, 30, 60])
            TChip(m == null ? 'None' : '$m min before', selected: _reminder == m, onTap: () => setState(() => _reminder = m)),
        ]),
      ],
    );
  }
}

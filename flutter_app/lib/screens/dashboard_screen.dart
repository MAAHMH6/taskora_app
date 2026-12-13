import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../state/auth_state.dart';
import '../state/ops_store.dart';
import '../state/workspace_state.dart';
import '../state/theme_state.dart';
import '../widgets/common.dart';
import 'ai_screens.dart';
import 'settings_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _checkedUid;
  bool _wizardOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthStore>().user?.id;
    if (uid != null && uid.isNotEmpty && _checkedUid != uid && !_wizardOpen) {
      _checkedUid = uid;
      _maybeShowWizard(uid);
    }
  }

  Future<void> _maybeShowWizard(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool('taskora_wizard_done_$uid') ?? false;
    if (done || !mounted || _wizardOpen) return;
    _wizardOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showMandatorySetupWizard(context, uid);
      if (mounted) setState(() => _wizardOpen = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthStore>();
    final ws = context.watch<WorkspaceStore>();
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 18 ? 'Good afternoon' : 'Good evening';
    final dateLabel = DateFormat('EEEE, d MMM').format(now);

    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final todayTasks = ws.tasks.where((t) => t.dueDate == null ? !t.isCompleted : (!t.dueDate!.isAfter(todayEnd) || t.isCompleted)).toList();
    final completedToday = todayTasks.where((t) => t.isCompleted).length;
    final totalToday = todayTasks.length;
    final pct = totalToday == 0 ? 0.0 : (completedToday / totalToday) * 100;
    final topFocus = ws.tasks.where((t) => !t.isCompleted && t.isFocusFeatured).firstOrNull ?? ws.tasks.where((t) => !t.isCompleted).firstOrNull;
    final upcoming = ws.tasks.where((t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isAfter(todayEnd)).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    final visible = (todayTasks.isNotEmpty ? todayTasks : ws.tasks).take(4).toList();

    return AppScaffold(
      tab: 'home',
      onRefresh: ws.refreshAll,
      fab: TFab(icon: Icons.record_voice_over_rounded, onTap: () => showTaskBuddySheet(context)),
      children: [
        // Top profile + date + action icons, followed by full greeting & name
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Pressable(onTap: () => pushTo(context, '/profile'), child: Avatar(name: auth.displayName, url: auth.profile?['avatar_url']?.toString(), size: 46)),
            const SizedBox(width: 12),
            Expanded(child: Text(dateLabel, style: TText.sm(p))),
            TIconButton(Icons.search_rounded, tooltip: 'Search', onTap: () => pushTo(context, '/search')),
            const SizedBox(width: 8),
            TIconButton(Icons.notifications_none_rounded, badge: ws.unreadCount > 0, tooltip: 'Notifications', onTap: () => pushTo(context, '/notifications')),
          ]),
          const SizedBox(height: 10),
          Text('$greeting, ${auth.displayName}', style: TText.h2(p)),
        ]),

        // Focus ring hero card
        TCard(
          padding: const EdgeInsets.all(20),
          borderColor: p.ac.withValues(alpha: p.dark ? 0.28 : 0.35),
          child: Row(children: [
            ProgressRing(
              pct: pct,
              size: 88,
              color: p.ac,
              track: p.s3,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$completedToday/$totalToday', style: TextStyle(color: p.tx, fontWeight: FontWeight.w700, fontSize: totalToday >= 10 ? 15 : 18, letterSpacing: -0.4)),
                Text('${pct.round()}%', style: TextStyle(color: p.mu, fontWeight: FontWeight.w600, fontSize: 11)),
              ]),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: p.ac.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                    child: Text("TODAY'S FOCUS", style: TextStyle(color: p.dark ? p.ac : p.tx, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(topFocus?.title ?? 'Add your top priority task', maxLines: 2, overflow: TextOverflow.ellipsis, style: TText.h2(p)),
                const SizedBox(height: 12),
                Pressable(
                  onTap: () => pushTo(context, topFocus == null ? '/focus' : '/focus?taskId=${topFocus.id}'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(99)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.play_arrow_rounded, size: 17, color: p.onac),
                      const SizedBox(width: 4),
                      Text('Start focus session', style: TextStyle(color: p.onac, fontWeight: FontWeight.w700, fontSize: 13)),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),

        // 4 Quick Actions
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _QuickAction(Icons.add_rounded, 'New task', () => pushTo(context, '/tasks/new')),
          _QuickAction(Icons.mic_none_rounded, 'Capture', () => pushTo(context, '/inbox/text')),
          _QuickAction(Icons.auto_awesome_rounded, 'Plan day', () => pushTo(context, '/planner')),
          _QuickAction(Icons.note_add_outlined, 'New note', () => pushTo(context, '/notes/new')),
        ]),

        // Today tasks
        SectionHeader('Today', action: 'See all', onAction: () => goTo(context, '/tasks')),
        if (visible.isEmpty)
          EmptyState(
            title: 'No tasks yet',
            subtitle: 'Create a task or capture notes in AI Inbox to get started.',
            action: TButton('Create task', small: true, expand: false, onPressed: () => pushTo(context, '/tasks/new')),
          )
        else
          ListCard(children: [
            for (final t in visible)
              _TaskRow(
                task: t,
                project: ws.projectById(t.projectId),
                onToggle: () async {
                  try {
                    await ws.toggleTaskComplete(t);
                  } catch (e) {
                    showToast(e.toString(), tone: 'er');
                  }
                },
                onTap: () => pushTo(context, '/tasks/${t.id}'),
              ),
          ]),

        // Upcoming deadlines
        SectionHeader('Upcoming deadlines', action: 'Calendar', onAction: () => goTo(context, '/calendar')),
        if (upcoming.isEmpty)
          TCard(child: Text('No upcoming deadlines scheduled this week.', style: TText.sm(p)))
        else
          ListCard(children: [
            for (final t in upcoming.take(4))
              ListRow(
                icon: Icons.event_available_rounded,
                title: context.watch<OpsStore>().emojiFor(t.id).isEmpty ? t.title : '${context.watch<OpsStore>().emojiFor(t.id)} ${t.title}',
                subtitle: fmtShortDate(t.dueDate),
                trailing: Tag(capitalize(t.priority), tone: priorityTone(t.priority)),
                onTap: () => pushTo(context, '/tasks/${t.id}'),
              ),
          ]),

        // Animated Progress & Weekly Velocity Graph
        SectionHeader('Progress & Velocity', action: 'Analytics', onAction: () => pushTo(context, '/analytics')),
        _ProgressVelocityCard(ws: ws),

        // Horizontal sliding Explore carousel
        const SectionHeader('Explore'),
        _ExploreCarousel(
          items: [
            _DashBox(
              icon: Icons.inbox_rounded,
              title: 'AI Inbox',
              subtitle: '${ws.aiCaptures.where((c) => c.status == 'ready_to_review').length} to review',
              onTap: () => pushTo(context, '/inbox'),
            ),
            _DashBox(
              icon: Icons.folder_outlined,
              title: 'Projects',
              subtitle: '${ws.projects.where((pr) => pr.status == 'active').length} active',
              onTap: () => pushTo(context, '/projects'),
            ),
            _DashBox(
              icon: Icons.folder_copy_outlined,
              title: 'Files',
              subtitle: '${ws.attachments.length} uploaded',
              onTap: () => pushTo(context, '/files'),
            ),
            _DashBox(
              icon: Icons.auto_awesome_rounded,
              title: 'AI Planner',
              subtitle: 'Schedule your day',
              onTap: () => pushTo(context, '/planner'),
            ),
            _DashBox(
              icon: Icons.bar_chart_rounded,
              title: 'Analytics',
              subtitle: '${ws.tasks.where((t) => t.isCompleted).length}/${ws.tasks.length} completed',
              onTap: () => pushTo(context, '/analytics'),
            ),
            _DashBox(
              icon: Icons.center_focus_strong_rounded,
              title: 'Focus Mode',
              subtitle: '${ws.focusSessions.length} sessions',
              onTap: () => pushTo(context, '/focus'),
            ),
            _DashBox(
              icon: Icons.work_outline_rounded,
              title: 'Workspace Packs',
              subtitle: 'Ops, E-Com, Clinic, Dev',
              onTap: () => pushTo(context, '/packs'),
            ),
            _DashBox(
              icon: Icons.bolt_rounded,
              title: 'Automations',
              subtitle: 'In-app workflow rules',
              onTap: () => pushTo(context, '/automations'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExploreCarousel extends StatefulWidget {
  const _ExploreCarousel({required this.items});
  final List<Widget> items;
  @override
  State<_ExploreCarousel> createState() => _ExploreCarouselState();
}

class _ExploreCarouselState extends State<_ExploreCarousel> {
  PageController? _ctrl;
  int _page = 0;

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final wide = MediaQuery.of(context).size.width >= 700;
    final fraction = wide ? 0.28 : 0.48;
    _ctrl ??= PageController(viewportFraction: fraction);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 118,
        child: PageView.builder(
          controller: _ctrl,
          padEnds: false,
          physics: const BouncingScrollPhysics(),
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => AnimatedPadding(
            duration: context.read<ThemeState>().motion(220),
            padding: EdgeInsets.only(right: 10, top: _page == i ? 0 : 3, bottom: _page == i ? 0 : 3),
            child: AnimatedOpacity(
              duration: context.read<ThemeState>().motion(220),
              opacity: (_page - i).abs() <= 1 ? 1.0 : 0.85,
              child: widget.items[i],
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.items.length; i++)
            AnimatedContainer(
              duration: context.read<ThemeState>().motion(220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: _page == i ? 18 : 5,
              decoration: BoxDecoration(color: _page == i ? p.ac : p.s3, borderRadius: BorderRadius.circular(9)),
            ),
        ],
      ),
    ]);
  }
}

class _DashBox extends StatelessWidget {
  const _DashBox({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          IconTile(icon, size: 36),
          const Spacer(),
          Icon(Icons.chevron_right_rounded, color: p.mu, size: 18),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TText.b(p), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(subtitle, style: TText.sm(p), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ]),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Column(children: [
        IconTile(icon, size: 54),
        const SizedBox(height: 6),
        Text(label, style: TText.sm(p).copyWith(color: p.tx)),
      ]),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.project, required this.onToggle, required this.onTap});
  final Task task;
  final Project? project;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final emoji = context.watch<OpsStore>().emojiFor(task.id);
    return ListRow(
      leading: TCheck(checked: task.isCompleted, onTap: onToggle),
      title: emoji.isEmpty ? task.title : '$emoji ${task.title}',
      titleStyle: TText.b(p).copyWith(
        color: task.isCompleted ? p.mu : p.tx,
        decoration: task.isCompleted ? TextDecoration.lineThrough : null,
      ),
      subtitle: task.isCompleted
          ? null
          : [if (task.dueDate != null) fmtShortDate(task.dueDate), if (task.estimatedMinutes > 0) '${task.estimatedMinutes} min'].join(' · '),
      trailing: task.isOverdue
          ? const Tag('Overdue', tone: 'er')
          : project != null
              ? Tag(project!.name)
              : Tag(capitalize(task.priority), tone: priorityTone(task.priority)),
      onTap: onTap,
    );
  }
}

class _ProgressVelocityCard extends StatelessWidget {
  const _ProgressVelocityCard({required this.ws});
  final WorkspaceStore ws;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final now = DateTime.now();
    final total = ws.tasks.length;
    final done = ws.tasks.where((t) => t.isCompleted).length;
    final overall = total == 0 ? 0.0 : done / total;

    // 7-day rolling completed counts
    final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)));
    final counts = [
      for (final d in days)
        ws.tasks.where((t) => t.isCompleted && t.completedAt != null && t.completedAt!.year == d.year && t.completedAt!.month == d.month && t.completedAt!.day == d.day).length,
    ];
    final maxCount = counts.fold<int>(1, (a, b) => a > b ? a : b);

    final open = ws.tasks.where((t) => !t.isCompleted).toList();
    final highCount = open.where((t) => t.priority == 'urgent' || t.priority == 'high').length;
    final medCount = open.where((t) => t.priority == 'medium').length;
    final lowCount = open.where((t) => t.priority == 'low').length;
    final openLen = open.isEmpty ? 1 : open.length;

    return TCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Overall completion', style: TText.sm(p)),
              const SizedBox(height: 2),
              Text('${(overall * 100).round()}% · $done of $total tasks', style: TText.b(p)),
            ]),
          ),
          Tag('${ws.focusSessions.length} focus', tone: 'ac'),
        ]),
        const SizedBox(height: 10),
        TProgressBar(value: overall, height: 9),
        const SizedBox(height: 18),
        Text('7-Day Completion Velocity', style: TText.sm(p)),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: counts[i] == 0 ? 6.0 : (counts[i] / maxCount) * 54.0),
                        duration: context.read<ThemeState>().motion(500 + i * 60),
                        curve: Curves.easeOutCubic,
                        builder: (_, h, __) => Container(
                          width: 16,
                          height: h,
                          decoration: BoxDecoration(
                            color: counts[i] == 0 ? p.s3 : (i == 6 ? p.ac : p.ac.withValues(alpha: 0.65)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(DateFormat('E').format(days[i]).substring(0, 1), style: TextStyle(fontSize: 11, fontWeight: i == 6 ? FontWeight.w700 : FontWeight.w500, color: i == 6 ? p.tx : p.mu)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _MiniPriorityBar('High', highCount, openLen, p.er)),
          const SizedBox(width: 10),
          Expanded(child: _MiniPriorityBar('Medium', medCount, openLen, p.wn)),
          const SizedBox(width: 10),
          Expanded(child: _MiniPriorityBar('Low', lowCount, openLen, p.ok)),
        ]),
      ]),
    );
  }
}

class _MiniPriorityBar extends StatelessWidget {
  const _MiniPriorityBar(this.label, this.count, this.total, this.color);
  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.mu))),
        Text('$count', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.tx)),
      ]),
      const SizedBox(height: 5),
      TProgressBar(value: count / total, height: 6, color: color),
    ]);
  }
}

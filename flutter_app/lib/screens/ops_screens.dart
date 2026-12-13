import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/ops_store.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/common.dart';

// ------------------------------------------------------------------ Industry & Ops Hub
class IndustryHubScreen extends StatefulWidget {
  const IndustryHubScreen({super.key, this.initialPack = 'business'});
  final String initialPack;

  @override
  State<IndustryHubScreen> createState() => _IndustryHubScreenState();
}

class _IndustryHubScreenState extends State<IndustryHubScreen> {
  late String _pack;

  @override
  void initState() {
    super.initState();
    _pack = widget.initialPack;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final store = context.watch<WorkspaceStore>();
    final ops = context.watch<OpsStore>();

    return AppScaffold(
      title: 'Workspace Packs',
      back: true,
      backTo: '/dashboard',
      actions: [
        TIconButton(Icons.bolt_rounded, tooltip: 'Automations', onTap: () => goTo(context, '/automations')),
      ],
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            TChip('Business', icon: Icons.business_center_rounded, selected: _pack == 'business', onTap: () => setState(() => _pack = 'business')),
            const SizedBox(width: 8),
            TChip('E-Com', icon: Icons.storefront_rounded, selected: _pack == 'ecom', onTap: () => setState(() => _pack = 'ecom')),
            const SizedBox(width: 8),
            TChip('Clinic', icon: Icons.local_hospital_rounded, selected: _pack == 'clinic', onTap: () => setState(() => _pack = 'clinic')),
            const SizedBox(width: 8),
            TChip('Dev', icon: Icons.code_rounded, selected: _pack == 'dev', onTap: () => setState(() => _pack = 'dev')),
            const SizedBox(width: 8),
            TChip('Agency', icon: Icons.campaign_rounded, selected: _pack == 'agency', onTap: () => setState(() => _pack = 'agency')),
          ]),
        ),
        AnimatedSwitcher(
          duration: context.read<ThemeState>().motion(220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: Column(
            key: ValueKey(_pack),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: gapped([
              if (_pack == 'business') ..._buildBusiness(context, p, store, ops),
              if (_pack == 'ecom') ..._buildEcom(context, p, store, ops),
              if (_pack == 'clinic') ..._buildClinic(context, p, store, ops),
              if (_pack == 'dev') ..._buildDev(context, p, store, ops),
              if (_pack == 'agency') ..._buildAgency(context, p, store, ops),
            ], p.gap),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildBusiness(BuildContext context, Palette p, WorkspaceStore store, OpsStore ops) {
    final pendingTasks = store.tasks.where((t) => ops.metaFor(t.id).approvalStatus == 'pending').toList();
    return [
      TCard(
        glass: true,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Approval Queue', style: TText.b(p)),
              const SizedBox(height: 4),
              Text(
                pendingTasks.isEmpty
                    ? 'No tasks waiting for manager review.'
                    : '${pendingTasks.length} deliverable${pendingTasks.length == 1 ? '' : 's'} awaiting approval.',
                style: TText.sm(p),
              ),
            ]),
          ),
          Tag('${pendingTasks.length} pending', tone: pendingTasks.isEmpty ? 'default' : 'wn'),
        ]),
      ),
      if (pendingTasks.isNotEmpty)
        ListCard(children: [
          for (final t in pendingTasks)
            ListRow(
              leading: IconTile(Icons.approval_rounded, color: p.wn),
              title: t.title,
              subtitle: ops.metaFor(t.id).assignee.isEmpty ? 'Submitted for review' : 'Assignee: ${ops.metaFor(t.id).assignee}',
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                TIconButton(
                  Icons.check_rounded,
                  tooltip: 'Approve',
                  onTap: () async {
                    await ops.reviewApproval(t.id, approved: true, reviewer: store.fullName ?? 'Manager');
                    if (!t.isCompleted) await store.toggleTaskComplete(t);
                    showToast('Approved & completed', tone: 'ok');
                  },
                ),
                const SizedBox(width: 6),
                TIconButton(
                  Icons.edit_note_rounded,
                  tooltip: 'Request changes',
                  onTap: () async {
                    await ops.reviewApproval(t.id, approved: false, reviewer: store.fullName ?? 'Manager');
                    showToast('Changes requested', tone: 'info');
                  },
                ),
              ]),
              onTap: () => goTo(context, '/tasks/${t.id}'),
            ),
        ]),
      SectionHeader(
        'CRM & Sales Pipeline',
        action: '+ Lead',
        onAction: () => _addLeadSheet(context, ops),
      ),
      ListCard(children: [
        if (ops.leads.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No leads yet. Tap + Lead to add one.')),
        for (final lead in ops.leads)
          ListRow(
            icon: Icons.person_outline_rounded,
            title: '${lead.name}${lead.company.isEmpty ? '' : ' · ${lead.company}'}',
            subtitle: '\$${lead.value.toStringAsFixed(0)} · ${lead.nextAction.isEmpty ? 'Tap stage to advance' : lead.nextAction}',
            trailing: Tag(
              lead.stage,
              tone: lead.stage == 'Won' ? 'ok' : lead.stage == 'Proposal' ? 'wn' : 'bl',
              onTap: () => ops.advanceLeadStage(lead),
            ),
          ),
      ]),
      SectionHeader(
        'Business Goals',
        action: '+ Goal',
        onAction: () => _addGoalSheet(context, ops),
      ),
      if (ops.goals.isEmpty)
        TCard(child: Text('No goals yet. Tap + Goal to set a target.', style: TText.sm(p))),
      for (final g in ops.goals)
        TCard(
          glass: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(g.title, style: TText.b(p))),
              Text('${g.unit == '\$' ? '\$' : ''}${g.current.toStringAsFixed(0)} / ${g.unit == '\$' ? '\$' : ''}${g.target.toStringAsFixed(0)}${g.unit == '%' ? '%' : ''}', style: TText.sm(p)),
            ]),
            const SizedBox(height: 10),
            TProgressBar(value: g.progress),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TChip('+10%', selected: false, onTap: () => ops.bumpGoal(g, g.target * 0.1)),
            ),
          ]),
        ),
      SectionHeader(
        'Internal Announcements',
        action: '+ Post',
        onAction: () => _addAnnouncementSheet(context, store, ops),
      ),
      if (ops.announcements.isEmpty)
        TCard(child: Text('No announcements yet. Tap + Post to share an update.', style: TText.sm(p))),
      for (final a in ops.announcements)
        TCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.campaign_rounded, size: 18, color: p.ac),
              const SizedBox(width: 8),
              Expanded(child: Text(a.title, style: TText.b(p))),
              Text(fmtShortDate(a.createdAt), style: TText.sm(p)),
            ]),
            const SizedBox(height: 6),
            Text(a.body, style: TText.sm(p)),
          ]),
        ),
      SectionHeader('SOP Manager', action: '+ SOP', onAction: () => _addSopSheet(context, ops)),
      if (ops.sops.isEmpty)
        TCard(child: Text('No SOPs yet. Tap + SOP to document a procedure.', style: TText.sm(p))),
      for (final s in ops.sops)
        TCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(s.title, style: TText.b(p))),
              Tag(s.category),
            ]),
            const SizedBox(height: 8),
            for (final (idx, step) in s.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${idx + 1}. $step', style: TText.sm(p)),
              ),
          ]),
        ),
    ];
  }

  List<Widget> _buildEcom(BuildContext context, Palette p, WorkspaceStore store, OpsStore ops) {
    return [
      TCard(
        glass: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Store Daily Operations', style: TText.h2(p)),
          const SizedBox(height: 4),
          Text('Tap +/- to update live store counts or spawn today\'s tasks.', style: TText.sm(p)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _CounterTile('Orders to process', ops.ordersToProcess, p.ac, () => ops.adjustEcomCounter('orders', -1), () => ops.adjustEcomCounter('orders', 1))),
            const SizedBox(width: 10),
            Expanded(child: _CounterTile('Pending returns', ops.pendingReturns, p.wn, () => ops.adjustEcomCounter('returns', -1), () => ops.adjustEcomCounter('returns', 1))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _CounterTile('Low-stock SKUs', ops.lowStockProducts, p.er, () => ops.adjustEcomCounter('stock', -1), () => ops.adjustEcomCounter('stock', 1))),
            const SizedBox(width: 10),
            Expanded(child: _CounterTile('Follow-ups', ops.customerFollowUps, p.ok, () => ops.adjustEcomCounter('followups', -1), () => ops.adjustEcomCounter('followups', 1))),
          ]),
        ]),
      ),
      SectionHeader('Today\'s Store Checklist', action: '+ Item', onAction: () => _addChecklistSheet(context, ops, ops.ecomChecklist, 'New Store Checklist Item')),
      ListCard(children: [
        if (ops.ecomChecklist.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No store checklist items yet. Tap + Item to add one.')),
        for (final item in ops.ecomChecklist)
          ListRow(
            leading: IconTile(item.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: item.done ? p.ok : p.mu),
            title: item.title,
            subtitle: item.subtitle,
            trailing: IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.mu), onPressed: () => ops.deleteChecklistItem(ops.ecomChecklist, item)),
            onTap: () => ops.toggleChecklistItem(ops.ecomChecklist, item),
          ),
      ]),
      TButton(
        'Generate Store Tasks in My Tasks',
        icon: Icons.add_task_rounded,
        onPressed: () async {
          try {
            final count = await ops.spawnChecklistTasks(store, 'Store Ops', ops.ecomChecklist);
            showToast('Created $count store tasks', tone: 'ok');
          } catch (e) {
            showToast(e.toString().replaceFirst('Exception: ', ''), tone: 'er');
          }
        },
      ),
    ];
  }

  List<Widget> _buildClinic(BuildContext context, Palette p, WorkspaceStore store, OpsStore ops) {
    final doneCount = ops.clinicChecklist.where((c) => c.done).length;
    return [
      TCard(
        glass: true,
        borderColor: p.bl.withValues(alpha: 0.45),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.shield_outlined, color: p.bl, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Clinic Daily Operations (Admin Only)', style: TText.b(p)),
              const SizedBox(height: 4),
              Text('Designed for administrative & facility checklists, shifts, supplies, and equipment maintenance. Do not store sensitive patient medical records.', style: TText.sm(p)),
            ]),
          ),
        ]),
      ),
      TCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Morning Clinic Prep', style: TText.b(p))),
            Tag('$doneCount / ${ops.clinicChecklist.length}', tone: doneCount == ops.clinicChecklist.length ? 'ok' : 'bl'),
          ]),
          const SizedBox(height: 10),
          TProgressBar(value: ops.clinicChecklist.isEmpty ? 0 : doneCount / ops.clinicChecklist.length),
        ]),
      ),
      SectionHeader('Clinic Checklist', action: '+ Item', onAction: () => _addChecklistSheet(context, ops, ops.clinicChecklist, 'New Clinic Checklist Item')),
      ListCard(children: [
        if (ops.clinicChecklist.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No clinic checklist items yet. Tap + Item to add one.')),
        for (final item in ops.clinicChecklist)
          ListRow(
            leading: IconTile(item.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: item.done ? p.ok : p.mu),
            title: item.title,
            subtitle: item.subtitle,
            trailing: IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.mu), onPressed: () => ops.deleteChecklistItem(ops.clinicChecklist, item)),
            onTap: () => ops.toggleChecklistItem(ops.clinicChecklist, item),
          ),
      ]),
      TButton(
        'Generate Clinic Admin Tasks',
        icon: Icons.add_task_rounded,
        onPressed: () async {
          try {
            final count = await ops.spawnChecklistTasks(store, 'Clinic Ops', ops.clinicChecklist);
            showToast('Created $count clinic tasks', tone: 'ok');
          } catch (e) {
            showToast(e.toString().replaceFirst('Exception: ', ''), tone: 'er');
          }
        },
      ),
    ];
  }

  List<Widget> _buildDev(BuildContext context, Palette p, WorkspaceStore store, OpsStore ops) {
    final doneCount = ops.deploySteps.where((s) => s.done).length;
    return [
      TCard(
        glass: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Production Deployment', style: TText.b(p))),
            Tag('$doneCount of ${ops.deploySteps.length} completed', tone: doneCount == ops.deploySteps.length ? 'ok' : 'wn'),
          ]),
          const SizedBox(height: 10),
          TProgressBar(value: ops.deploySteps.isEmpty ? 0 : doneCount / ops.deploySteps.length),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TChip('Reset checklist', selected: false, onTap: ops.resetDeployChecklist),
          ),
        ]),
      ),
      SectionHeader('Deployment Steps', action: '+ Step', onAction: () => _addChecklistSheet(context, ops, ops.deploySteps, 'New Deployment Step')),
      ListCard(children: [
        if (ops.deploySteps.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No deployment steps yet. Tap + Step to add one.')),
        for (final step in ops.deploySteps)
          ListRow(
            leading: IconTile(step.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: step.done ? p.ok : p.mu),
            title: step.title,
            subtitle: step.subtitle,
            trailing: IconButton(icon: Icon(Icons.close_rounded, size: 18, color: p.mu), onPressed: () => ops.deleteChecklistItem(ops.deploySteps, step)),
            onTap: () => ops.toggleChecklistItem(ops.deploySteps, step),
          ),
      ]),
      SectionHeader('Bug & Incident Tracker', action: '+ Bug', onAction: () => _addBugSheet(context, ops)),
      ListCard(children: [
        if (ops.bugs.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No bugs logged. Tap + Bug to report an issue.')),
        for (final b in ops.bugs)
          ListRow(
            leading: IconTile(Icons.bug_report_outlined, color: b.severity == 'critical' || b.severity == 'high' ? p.er : p.wn),
            title: b.title,
            subtitle: '${b.area} · ${b.severity.toUpperCase()}',
            trailing: Tag(
              b.status,
              tone: b.status == 'fixed' ? 'ok' : b.status == 'triaged' ? 'bl' : 'wn',
              onTap: () => ops.cycleBugStatus(b),
            ),
          ),
      ]),
    ];
  }

  List<Widget> _buildAgency(BuildContext context, Palette p, WorkspaceStore store, OpsStore ops) {
    final totalBillableMinutes = store.focusSessions.fold<int>(0, (acc, s) => acc + s.actualMinutes);
    return [
      TCard(
        glass: true,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Billable Focus Time', style: TText.sm(p)),
              const SizedBox(height: 4),
              Text('${(totalBillableMinutes / 60).toStringAsFixed(1)} hrs logged', style: TText.h2(p)),
            ]),
          ),
          TButton('Focus Timer', expand: false, onPressed: () => goTo(context, '/focus')),
        ]),
      ),
      SectionHeader('Client Invoices & Reminders', action: '+ Invoice', onAction: () => _addInvoiceSheet(context, ops)),
      ListCard(children: [
        if (ops.invoices.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No invoices yet. Tap + Invoice to add one.')),
        for (final inv in ops.invoices)
          ListRow(
            icon: Icons.receipt_long_rounded,
            title: '${inv.clientName} · ${inv.project}',
            subtitle: '\$${inv.amount.toStringAsFixed(0)} · Tap badge to update status',
            trailing: Tag(
              inv.status,
              tone: inv.status == 'Paid' ? 'ok' : inv.status == 'Overdue' ? 'er' : 'wn',
              onTap: () => ops.cycleInvoiceStatus(inv),
            ),
          ),
      ]),
      SectionHeader('Content Production Pipeline', action: '+ Content', onAction: () => _addContentSheet(context, ops)),
      ListCard(children: [
        if (ops.contentPipeline.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No content items yet. Tap + Content to add one.')),
        for (final c in ops.contentPipeline)
          ListRow(
            icon: Icons.movie_creation_outlined,
            title: c.title,
            subtitle: '${c.channel} · Tap stage to advance',
            trailing: Tag(
              c.stage,
              tone: c.stage == 'Published' ? 'ok' : c.stage == 'Approval' ? 'wn' : 'bl',
              onTap: () => ops.advanceContentStage(c),
            ),
          ),
      ]),
    ];
  }

  Future<void> _addChecklistSheet(BuildContext context, OpsStore ops, List<ChecklistNode> list, String sheetTitle) {
    final title = TextEditingController();
    final sub = TextEditingController();
    return showTSheet(
      context,
      title: sheetTitle,
      builder: (ctx) => Column(children: [
        TInput(controller: title, label: 'Title', hint: 'e.g. Run automated tests'),
        const SizedBox(height: 12),
        TInput(controller: sub, label: 'Notes / Details', hint: 'Optional'),
        const SizedBox(height: 16),
        TButton('Add', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          await ops.addChecklistItem(list, title.text, sub.text);
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addLeadSheet(BuildContext context, OpsStore ops) {
    final name = TextEditingController();
    final company = TextEditingController();
    final value = TextEditingController(text: '1000');
    final action = TextEditingController();
    return showTSheet(
      context,
      title: 'New CRM Lead',
      builder: (ctx) => Column(children: [
        TInput(controller: name, label: 'Contact Name', hint: 'e.g. Sara Khan'),
        const SizedBox(height: 12),
        TInput(controller: company, label: 'Company', hint: 'Optional'),
        const SizedBox(height: 12),
        TInput(controller: value, label: 'Estimated Value (\$)', keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        TInput(controller: action, label: 'Next Follow-up', hint: 'e.g. Send proposal'),
        const SizedBox(height: 16),
        TButton('Add Lead', onPressed: () async {
          if (name.text.trim().isEmpty) return;
          await ops.addLead(name.text.trim(), company.text.trim(), double.tryParse(value.text.trim()) ?? 0, action.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addGoalSheet(BuildContext context, OpsStore ops) {
    final title = TextEditingController();
    final target = TextEditingController(text: '100');
    return showTSheet(
      context,
      title: 'New Business Goal',
      builder: (ctx) => Column(children: [
        TInput(controller: title, label: 'Goal Title', hint: 'e.g. Q2 New Clients'),
        const SizedBox(height: 12),
        TInput(controller: target, label: 'Target Number', keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        TButton('Create Goal', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          await ops.addGoal(title.text.trim(), double.tryParse(target.text.trim()) ?? 100, '');
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addAnnouncementSheet(BuildContext context, WorkspaceStore store, OpsStore ops) {
    final title = TextEditingController();
    final body = TextEditingController();
    return showTSheet(
      context,
      title: 'Post Announcement',
      builder: (ctx) => Column(children: [
        TInput(controller: title, label: 'Headline'),
        const SizedBox(height: 12),
        TInput(controller: body, label: 'Details', maxLines: 3),
        const SizedBox(height: 16),
        TButton('Publish', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          await ops.addAnnouncement(title.text.trim(), body.text.trim(), store.fullName ?? 'Admin');
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addSopSheet(BuildContext context, OpsStore ops) {
    final title = TextEditingController();
    final cat = TextEditingController(text: 'Operations');
    final steps = TextEditingController();
    return showTSheet(
      context,
      title: 'New SOP',
      builder: (ctx) => Column(children: [
        TInput(controller: title, label: 'SOP Title'),
        const SizedBox(height: 12),
        TInput(controller: cat, label: 'Category'),
        const SizedBox(height: 12),
        TInput(controller: steps, label: 'Steps (one per line)', maxLines: 4),
        const SizedBox(height: 16),
        TButton('Save SOP', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          final list = steps.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          await ops.addSop(title.text.trim(), cat.text.trim().isEmpty ? 'Operations' : cat.text.trim(), list);
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addBugSheet(BuildContext context, OpsStore ops) {
    final title = TextEditingController();
    final area = TextEditingController(text: 'App');
    var sev = 'high';
    return showTSheet(
      context,
      title: 'Report Bug / Incident',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(children: [
          TInput(controller: title, label: 'Issue Title'),
          const SizedBox(height: 12),
          TInput(controller: area, label: 'Component / Area'),
          const SizedBox(height: 12),
          Seg<String>(
            options: const [('low', 'Low'), ('medium', 'Med'), ('high', 'High'), ('critical', 'Crit')],
            value: sev,
            onChanged: (v) => setS(() => sev = v),
          ),
          const SizedBox(height: 16),
          TButton('Add Bug', onPressed: () async {
            if (title.text.trim().isEmpty) return;
            await ops.addBug(title.text.trim(), sev, area.text.trim());
            if (ctx.mounted) Navigator.pop(ctx);
          }),
        ]),
      ),
    );
  }

  Future<void> _addInvoiceSheet(BuildContext context, OpsStore ops) {
    final client = TextEditingController();
    final proj = TextEditingController();
    final amt = TextEditingController(text: '500');
    return showTSheet(
      context,
      title: 'New Client Invoice',
      builder: (ctx) => Column(children: [
        TInput(controller: client, label: 'Client Name'),
        const SizedBox(height: 12),
        TInput(controller: proj, label: 'Project'),
        const SizedBox(height: 12),
        TInput(controller: amt, label: 'Amount (\$)', keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        TButton('Save Invoice', onPressed: () async {
          if (client.text.trim().isEmpty) return;
          await ops.addInvoice(client.text.trim(), proj.text.trim(), double.tryParse(amt.text.trim()) ?? 0);
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }

  Future<void> _addContentSheet(BuildContext context, OpsStore ops) {
    final title = TextEditingController();
    final channel = TextEditingController(text: 'Instagram');
    return showTSheet(
      context,
      title: 'New Content Item',
      builder: (ctx) => Column(children: [
        TInput(controller: title, label: 'Title'),
        const SizedBox(height: 12),
        TInput(controller: channel, label: 'Channel (Instagram, YouTube, Blog...)'),
        const SizedBox(height: 16),
        TButton('Add to Pipeline', onPressed: () async {
          if (title.text.trim().isEmpty) return;
          await ops.addContentCard(title.text.trim(), channel.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
        }),
      ]),
    );
  }
}

class _CounterTile extends StatelessWidget {
  const _CounterTile(this.label, this.value, this.color, this.onDec, this.onInc);
  final String label;
  final int value;
  final Color color;
  final VoidCallback onDec;
  final VoidCallback onInc;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.s2.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(p.rSm + 4),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: TText.h1(p).copyWith(color: color, fontSize: 24)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.sm(p)),
        const SizedBox(height: 8),
        Row(children: [
          TIconButton(Icons.remove_rounded, onTap: onDec),
          const SizedBox(width: 8),
          TIconButton(Icons.add_rounded, onTap: onInc),
        ]),
      ]),
    );
  }
}

// ------------------------------------------------------------------ Automations Screen
class AutomationsScreen extends StatelessWidget {
  const AutomationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final store = context.watch<WorkspaceStore>();
    final ops = context.watch<OpsStore>();

    return AppScaffold(
      title: 'Automations',
      back: true,
      backTo: '/more',
      actions: [
        TIconButton(Icons.add_rounded, tooltip: 'New rule', onTap: () => _addRuleSheet(context, ops)),
      ],
      children: [
        TCard(
          glass: true,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('In-App Rule Engine', style: TText.b(p)),
                const SizedBox(height: 4),
                Text('Runs locally on your tasks & approvals without external APIs.', style: TText.sm(p)),
              ]),
            ),
            TButton('Run Now', expand: false, onPressed: () async {
              final n = await ops.runAutomations(store);
              showToast(n == 0 ? 'All rules checked — nothing pending' : 'Triggered $n rule action${n == 1 ? '' : 's'}', tone: 'ok');
            }),
          ]),
        ),
        for (final rule in ops.rules)
          TCard(
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: (rule.enabled ? p.ac : p.mu).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.bolt_rounded, color: rule.enabled ? p.ac : p.mu),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rule.name, style: TText.b(p)),
                  const SizedBox(height: 2),
                  Text('When ${rule.trigger} -> ${rule.action} · Runs: ${rule.runCount}', style: TText.sm(p)),
                ]),
              ),
              Switch.adaptive(
                value: rule.enabled,
                activeTrackColor: p.ac,
                onChanged: (_) => ops.toggleRule(rule.id),
              ),
            ]),
          ),
      ],
    );
  }

  Future<void> _addRuleSheet(BuildContext context, OpsStore ops) {
    final name = TextEditingController();
    var trigger = 'overdue';
    var action = 'bump_priority';
    return showTSheet(
      context,
      title: 'Create Automation Rule',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(children: [
          TInput(controller: name, label: 'Rule Name', hint: 'e.g. Escalate overdue tasks'),
          const SizedBox(height: 12),
          const FieldLabel('Trigger'),
          Seg<String>(
            options: const [('overdue', 'Overdue'), ('approval_pending', 'Approval'), ('task_done', 'Completed')],
            value: trigger,
            onChanged: (v) => setS(() => trigger = v),
          ),
          const SizedBox(height: 12),
          const FieldLabel('Action'),
          Seg<String>(
            options: const [('bump_priority', 'Urgent'), ('notify', 'Notify')],
            value: action,
            onChanged: (v) => setS(() => action = v),
          ),
          const SizedBox(height: 16),
          TButton('Save Rule', onPressed: () async {
            if (name.text.trim().isEmpty) return;
            await ops.addRule(name.text.trim(), trigger, action);
            if (ctx.mounted) Navigator.pop(ctx);
          }),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ Global Search Screen
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _qCtrl = TextEditingController();
  String _cat = 'all';

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final store = context.watch<WorkspaceStore>();
    final ops = context.watch<OpsStore>();
    final q = _qCtrl.text.trim().toLowerCase();

    final tasks = store.tasks.where((t) => q.isEmpty || t.title.toLowerCase().contains(q) || t.description.toLowerCase().contains(q)).take(20).toList();
    final projects = store.projects.where((pr) => q.isEmpty || pr.name.toLowerCase().contains(q)).take(10).toList();
    final notes = store.notes.where((n) => q.isEmpty || n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q)).take(10).toList();
    final leads = ops.leads.where((l) => q.isEmpty || l.name.toLowerCase().contains(q) || l.company.toLowerCase().contains(q)).take(10).toList();

    return AppScaffold(
      title: 'Global Search',
      back: true,
      backTo: '/dashboard',
      children: [
        TInput(
          controller: _qCtrl,
          hint: 'Search tasks, projects, notes, leads...',
          icon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            TChip('All', selected: _cat == 'all', onTap: () => setState(() => _cat = 'all')),
            const SizedBox(width: 8),
            TChip('Tasks', count: tasks.length, selected: _cat == 'tasks', onTap: () => setState(() => _cat = 'tasks')),
            const SizedBox(width: 8),
            TChip('Projects', count: projects.length, selected: _cat == 'projects', onTap: () => setState(() => _cat = 'projects')),
            const SizedBox(width: 8),
            TChip('Notes', count: notes.length, selected: _cat == 'notes', onTap: () => setState(() => _cat = 'notes')),
            const SizedBox(width: 8),
            TChip('CRM Leads', count: leads.length, selected: _cat == 'leads', onTap: () => setState(() => _cat = 'leads')),
          ]),
        ),
        if ((_cat == 'all' || _cat == 'tasks') && tasks.isNotEmpty) ...[
          const SectionHeader('Tasks'),
          ListCard(children: [
            for (final t in tasks)
              ListRow(
                leading: IconTile(t.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: t.isCompleted ? p.ok : p.ac),
                title: t.title,
                subtitle: '${t.priority.toUpperCase()} · ${fmtShortDate(t.dueDate)}',
                onTap: () => goTo(context, '/tasks/${t.id}'),
              ),
          ]),
        ],
        if ((_cat == 'all' || _cat == 'projects') && projects.isNotEmpty) ...[
          const SectionHeader('Projects'),
          ListCard(children: [
            for (final pr in projects)
              ListRow(
                icon: Icons.folder_rounded,
                title: pr.name,
                subtitle: pr.description.isEmpty ? 'Project' : pr.description,
                onTap: () => goTo(context, '/projects/${pr.id}'),
              ),
          ]),
        ],
        if ((_cat == 'all' || _cat == 'notes') && notes.isNotEmpty) ...[
          const SectionHeader('Notes'),
          ListCard(children: [
            for (final n in notes)
              ListRow(
                icon: Icons.description_outlined,
                title: n.title.isEmpty ? 'Untitled note' : n.title,
                subtitle: n.content,
                onTap: () => goTo(context, '/notes'),
              ),
          ]),
        ],
        if ((_cat == 'all' || _cat == 'leads') && leads.isNotEmpty) ...[
          const SectionHeader('CRM Leads'),
          ListCard(children: [
            for (final l in leads)
              ListRow(
                icon: Icons.person_outline_rounded,
                title: l.name,
                subtitle: '${l.company} · ${l.stage}',
                onTap: () => goTo(context, '/packs'),
              ),
          ]),
        ],
        if (tasks.isEmpty && projects.isEmpty && notes.isEmpty && leads.isEmpty)
          const EmptyState(icon: Icons.search_off_rounded, title: 'No matches found', subtitle: 'Try another keyword across your workspace.'),
      ],
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../sound.dart';
import 'workspace_state.dart';

class TaskComment {
  final String id;
  final String taskId;
  final String author;
  final String body;
  final DateTime createdAt;

  TaskComment({
    required this.id,
    required this.taskId,
    required this.author,
    required this.body,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'taskId': taskId,
        'author': author,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TaskComment.fromJson(Map<String, dynamic> j) => TaskComment(
        id: j['id']?.toString() ?? '',
        taskId: j['taskId']?.toString() ?? '',
        author: j['author']?.toString() ?? 'You',
        body: j['body']?.toString() ?? '',
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class TaskOpsMeta {
  String assignee;
  String approvalStatus; // none | pending | approved | changes_requested
  String approvalNote;
  String reviewedBy;
  String emoji;
  DateTime updatedAt;

  TaskOpsMeta({
    this.assignee = '',
    this.approvalStatus = 'none',
    this.approvalNote = '',
    this.reviewedBy = '',
    this.emoji = '',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'assignee': assignee,
        'approvalStatus': approvalStatus,
        'approvalNote': approvalNote,
        'reviewedBy': reviewedBy,
        'emoji': emoji,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TaskOpsMeta.fromJson(Map<String, dynamic> j) => TaskOpsMeta(
        assignee: j['assignee']?.toString() ?? '',
        approvalStatus: j['approvalStatus']?.toString() ?? 'none',
        approvalNote: j['approvalNote']?.toString() ?? '',
        reviewedBy: j['reviewedBy']?.toString() ?? '',
        emoji: j['emoji']?.toString() ?? '',
        updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class AutomationRule {
  final String id;
  final String name;
  final String trigger; // overdue | high_priority | daily_ops | approval_pending
  final String action; // bump_priority | notify | spawn_daily | log
  bool enabled;
  int runCount;
  DateTime? lastRunAt;

  AutomationRule({
    required this.id,
    required this.name,
    required this.trigger,
    required this.action,
    this.enabled = true,
    this.runCount = 0,
    this.lastRunAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trigger': trigger,
        'action': action,
        'enabled': enabled,
        'runCount': runCount,
        'lastRunAt': lastRunAt?.toIso8601String(),
      };

  factory AutomationRule.fromJson(Map<String, dynamic> j) => AutomationRule(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        trigger: j['trigger']?.toString() ?? 'overdue',
        action: j['action']?.toString() ?? 'notify',
        enabled: j['enabled'] != false,
        runCount: (j['runCount'] is num) ? (j['runCount'] as num).toInt() : 0,
        lastRunAt: DateTime.tryParse(j['lastRunAt']?.toString() ?? ''),
      );
}

class CrmLead {
  final String id;
  String name;
  String company;
  String stage; // New | Contacted | Proposal | Won
  double value;
  String nextAction;

  CrmLead({
    required this.id,
    required this.name,
    this.company = '',
    this.stage = 'New',
    this.value = 0,
    this.nextAction = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'company': company,
        'stage': stage,
        'value': value,
        'nextAction': nextAction,
      };

  factory CrmLead.fromJson(Map<String, dynamic> j) => CrmLead(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        company: j['company']?.toString() ?? '',
        stage: j['stage']?.toString() ?? 'New',
        value: (j['value'] is num) ? (j['value'] as num).toDouble() : 0,
        nextAction: j['nextAction']?.toString() ?? '',
      );
}

class BusinessGoal {
  final String id;
  String title;
  double current;
  double target;
  String unit;

  BusinessGoal({required this.id, required this.title, this.current = 0, required this.target, this.unit = ''});

  double get progress => target <= 0 ? 0 : (current / target).clamp(0, 1);

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'current': current, 'target': target, 'unit': unit};

  factory BusinessGoal.fromJson(Map<String, dynamic> j) => BusinessGoal(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        current: (j['current'] is num) ? (j['current'] as num).toDouble() : 0,
        target: (j['target'] is num) ? (j['target'] as num).toDouble() : 100,
        unit: j['unit']?.toString() ?? '',
      );
}

class SopItem {
  final String id;
  String title;
  String category;
  List<String> steps;

  SopItem({required this.id, required this.title, required this.category, required this.steps});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'category': category, 'steps': steps};

  factory SopItem.fromJson(Map<String, dynamic> j) => SopItem(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        category: j['category']?.toString() ?? 'Operations',
        steps: (j['steps'] is List) ? (j['steps'] as List).map((e) => e.toString()).toList() : [],
      );
}

class Announcement {
  final String id;
  final String title;
  final String body;
  final String author;
  final DateTime createdAt;

  Announcement({required this.id, required this.title, required this.body, required this.author, required this.createdAt});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'author': author,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        body: j['body']?.toString() ?? '',
        author: j['author']?.toString() ?? 'Admin',
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class ChecklistNode {
  final String id;
  String title;
  String subtitle;
  bool done;

  ChecklistNode({required this.id, required this.title, this.subtitle = '', this.done = false});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'subtitle': subtitle, 'done': done};

  factory ChecklistNode.fromJson(Map<String, dynamic> j) => ChecklistNode(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        subtitle: j['subtitle']?.toString() ?? '',
        done: j['done'] == true,
      );
}

class BugItem {
  final String id;
  String title;
  String severity; // critical | high | medium | low
  String status; // open | triaged | fixed
  String area;

  BugItem({required this.id, required this.title, this.severity = 'medium', this.status = 'open', this.area = 'App'});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'severity': severity, 'status': status, 'area': area};

  factory BugItem.fromJson(Map<String, dynamic> j) => BugItem(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        severity: j['severity']?.toString() ?? 'medium',
        status: j['status']?.toString() ?? 'open',
        area: j['area']?.toString() ?? 'App',
      );
}

class ClientInvoice {
  final String id;
  String clientName;
  String project;
  double amount;
  String status; // Draft | Sent | Paid | Overdue

  ClientInvoice({required this.id, required this.clientName, required this.project, this.amount = 0, this.status = 'Sent'});

  Map<String, dynamic> toJson() => {'id': id, 'clientName': clientName, 'project': project, 'amount': amount, 'status': status};

  factory ClientInvoice.fromJson(Map<String, dynamic> j) => ClientInvoice(
        id: j['id']?.toString() ?? '',
        clientName: j['clientName']?.toString() ?? '',
        project: j['project']?.toString() ?? '',
        amount: (j['amount'] is num) ? (j['amount'] as num).toDouble() : 0,
        status: j['status']?.toString() ?? 'Sent',
      );
}

class ContentCard {
  final String id;
  String title;
  String channel;
  String stage; // Idea | Script | Editing | Review | Approval | Published

  ContentCard({required this.id, required this.title, this.channel = 'Social', this.stage = 'Idea'});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'channel': channel, 'stage': stage};

  factory ContentCard.fromJson(Map<String, dynamic> j) => ContentCard(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        channel: j['channel']?.toString() ?? 'Social',
        stage: j['stage']?.toString() ?? 'Idea',
      );
}

class OpsStore extends ChangeNotifier {
  String _wsKey = 'default';
  bool _loaded = false;

  // Task approvals, emojis & discussions
  final Map<String, TaskOpsMeta> taskMeta = {};
  final Map<String, List<TaskComment>> comments = {};
  final Map<String, String> projectVisuals = {};
  final Map<String, String> noteEmojis = {};

  // Automation rules
  List<AutomationRule> rules = [];

  // Business & Ops
  List<CrmLead> leads = [];
  List<BusinessGoal> goals = [];
  List<SopItem> sops = [];
  List<Announcement> announcements = [];

  // E-Commerce Ops
  int ordersToProcess = 0;
  int pendingReturns = 0;
  int lowStockProducts = 0;
  int customerFollowUps = 0;
  List<ChecklistNode> ecomChecklist = [];

  // Healthcare Admin (Administrative workflows only — no PHI)
  List<ChecklistNode> clinicChecklist = [];

  // Developer Tools
  List<BugItem> bugs = [];
  List<ChecklistNode> deploySteps = [];

  // Freelancer & Marketing
  List<ClientInvoice> invoices = [];
  List<ContentCard> contentPipeline = [];

  String _id() => '${DateTime.now().microsecondsSinceEpoch}';

  Future<void> bindWorkspace(String? workspaceId) async {
    final nextKey = (workspaceId == null || workspaceId.isEmpty) ? 'default' : workspaceId;
    if (_loaded && _wsKey == nextKey) return;
    _wsKey = nextKey;
    await _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('taskora_ops_v3_$_wsKey');
    if (raw == null || raw.isEmpty) {
      _seedDefaults();
      // Preserve any real task approvals/comments if upgrading from v2 or v1.
      final legacyRaw = prefs.getString('taskora_ops_v2_$_wsKey') ?? prefs.getString('taskora_ops_$_wsKey');
      if (legacyRaw != null && legacyRaw.isNotEmpty) {
        try {
          final ld = jsonDecode(legacyRaw) as Map<String, dynamic>;
          if (ld['taskMeta'] is Map) {
            (ld['taskMeta'] as Map).forEach((k, v) {
              if (v is Map) taskMeta[k.toString()] = TaskOpsMeta.fromJson(Map<String, dynamic>.from(v));
            });
          }
          if (ld['comments'] is Map) {
            (ld['comments'] as Map).forEach((k, v) {
              if (v is List) {
                comments[k.toString()] = v.whereType<Map>().map((e) => TaskComment.fromJson(Map<String, dynamic>.from(e))).toList();
              }
            });
          }
        } catch (_) {}
      }
      _loaded = true;
      await _save();
      notifyListeners();
      return;
    }
    try {
      final d = jsonDecode(raw) as Map<String, dynamic>;
      taskMeta.clear();
      if (d['taskMeta'] is Map) {
        (d['taskMeta'] as Map).forEach((k, v) {
          if (v is Map) taskMeta[k.toString()] = TaskOpsMeta.fromJson(Map<String, dynamic>.from(v));
        });
      }
      comments.clear();
      if (d['comments'] is Map) {
        (d['comments'] as Map).forEach((k, v) {
          if (v is List) {
            comments[k.toString()] = v.whereType<Map>().map((e) => TaskComment.fromJson(Map<String, dynamic>.from(e))).toList();
          }
        });
      }
      projectVisuals.clear();
      if (d['projectVisuals'] is Map) {
        (d['projectVisuals'] as Map).forEach((k, v) {
          projectVisuals[k.toString()] = v.toString();
        });
      }
      noteEmojis.clear();
      if (d['noteEmojis'] is Map) {
        (d['noteEmojis'] as Map).forEach((k, v) {
          noteEmojis[k.toString()] = v.toString();
        });
      }
      rules = (d['rules'] is List) ? (d['rules'] as List).whereType<Map>().map((e) => AutomationRule.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      leads = (d['leads'] is List) ? (d['leads'] as List).whereType<Map>().map((e) => CrmLead.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      goals = (d['goals'] is List) ? (d['goals'] as List).whereType<Map>().map((e) => BusinessGoal.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      sops = (d['sops'] is List) ? (d['sops'] as List).whereType<Map>().map((e) => SopItem.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      announcements = (d['announcements'] is List) ? (d['announcements'] as List).whereType<Map>().map((e) => Announcement.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      ordersToProcess = (d['ordersToProcess'] is num) ? (d['ordersToProcess'] as num).toInt() : 0;
      pendingReturns = (d['pendingReturns'] is num) ? (d['pendingReturns'] as num).toInt() : 0;
      lowStockProducts = (d['lowStockProducts'] is num) ? (d['lowStockProducts'] as num).toInt() : 0;
      customerFollowUps = (d['customerFollowUps'] is num) ? (d['customerFollowUps'] as num).toInt() : 0;
      ecomChecklist = (d['ecomChecklist'] is List) ? (d['ecomChecklist'] as List).whereType<Map>().map((e) => ChecklistNode.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      clinicChecklist = (d['clinicChecklist'] is List) ? (d['clinicChecklist'] as List).whereType<Map>().map((e) => ChecklistNode.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      bugs = (d['bugs'] is List) ? (d['bugs'] as List).whereType<Map>().map((e) => BugItem.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      deploySteps = (d['deploySteps'] is List) ? (d['deploySteps'] as List).whereType<Map>().map((e) => ChecklistNode.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      invoices = (d['invoices'] is List) ? (d['invoices'] as List).whereType<Map>().map((e) => ClientInvoice.fromJson(Map<String, dynamic>.from(e))).toList() : [];
      contentPipeline = (d['contentPipeline'] is List) ? (d['contentPipeline'] as List).whereType<Map>().map((e) => ContentCard.fromJson(Map<String, dynamic>.from(e))).toList() : [];
    } catch (_) {
      _seedDefaults();
    }
    _loaded = true;
    notifyListeners();
  }

  void _seedDefaults() {
    rules = [
      AutomationRule(id: 'r1', name: 'Overdue Task Priority Bump', trigger: 'overdue', action: 'bump_priority', enabled: true),
      AutomationRule(id: 'r2', name: 'Completion Chime & Log', trigger: 'task_done', action: 'notify', enabled: true),
      AutomationRule(id: 'r3', name: 'Manager Approval Alert', trigger: 'approval_pending', action: 'notify', enabled: true),
    ];
    leads = [];
    goals = [];
    sops = [];
    announcements = [];
    ordersToProcess = 0;
    pendingReturns = 0;
    lowStockProducts = 0;
    customerFollowUps = 0;
    ecomChecklist = [];
    clinicChecklist = [];
    bugs = [];
    deploySteps = [];
    invoices = [];
    contentPipeline = [];
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'taskMeta': taskMeta.map((k, v) => MapEntry(k, v.toJson())),
      'comments': comments.map((k, v) => MapEntry(k, v.map((c) => c.toJson()).toList())),
      'projectVisuals': projectVisuals,
      'noteEmojis': noteEmojis,
      'rules': rules.map((r) => r.toJson()).toList(),
      'leads': leads.map((l) => l.toJson()).toList(),
      'goals': goals.map((g) => g.toJson()).toList(),
      'sops': sops.map((s) => s.toJson()).toList(),
      'announcements': announcements.map((a) => a.toJson()).toList(),
      'ordersToProcess': ordersToProcess,
      'pendingReturns': pendingReturns,
      'lowStockProducts': lowStockProducts,
      'customerFollowUps': customerFollowUps,
      'ecomChecklist': ecomChecklist.map((e) => e.toJson()).toList(),
      'clinicChecklist': clinicChecklist.map((e) => e.toJson()).toList(),
      'bugs': bugs.map((b) => b.toJson()).toList(),
      'deploySteps': deploySteps.map((d) => d.toJson()).toList(),
      'invoices': invoices.map((i) => i.toJson()).toList(),
      'contentPipeline': contentPipeline.map((c) => c.toJson()).toList(),
    };
    await prefs.setString('taskora_ops_v3_$_wsKey', jsonEncode(payload));
  }

  // ---------------- Task Approval, Assignee & Comments ----------------
  TaskOpsMeta metaFor(String taskId) => taskMeta[taskId] ?? TaskOpsMeta();
  List<TaskComment> commentsFor(String taskId) => comments[taskId] ?? const [];

  int get pendingApprovalCount => taskMeta.values.where((m) => m.approvalStatus == 'pending').length;

  Future<void> setAssignee(String taskId, String assignee) async {
    final m = taskMeta.putIfAbsent(taskId, () => TaskOpsMeta());
    m.assignee = assignee.trim();
    m.updatedAt = DateTime.now();
    notifyListeners();
    await _save();
  }

  String emojiFor(String taskId) => taskMeta[taskId]?.emoji ?? '';

  Future<void> setTaskEmoji(String taskId, String emoji) async {
    final m = taskMeta.putIfAbsent(taskId, () => TaskOpsMeta());
    m.emoji = emoji.trim();
    m.updatedAt = DateTime.now();
    notifyListeners();
    await _save();
  }

  String visualForProject(String projectId) => projectVisuals[projectId] ?? '';

  Future<void> setProjectVisual(String projectId, String visual) async {
    if (visual.trim().isEmpty) {
      projectVisuals.remove(projectId);
    } else {
      projectVisuals[projectId] = visual.trim();
    }
    notifyListeners();
    await _save();
  }

  String emojiForNote(String noteId) => noteEmojis[noteId] ?? '';

  Future<void> setNoteEmoji(String noteId, String emoji) async {
    if (emoji.trim().isEmpty) {
      noteEmojis.remove(noteId);
    } else {
      noteEmojis[noteId] = emoji.trim();
    }
    notifyListeners();
    await _save();
  }

  Future<void> submitForApproval(String taskId, {String note = '', String author = 'Team Member'}) async {
    final m = taskMeta.putIfAbsent(taskId, () => TaskOpsMeta());
    m.approvalStatus = 'pending';
    m.approvalNote = note.trim();
    m.updatedAt = DateTime.now();
    await addComment(taskId, author: author, body: note.trim().isEmpty ? 'Submitted work for manager approval.' : 'Submitted for approval: ${note.trim()}');
    Sfx.play('tap');
  }

  Future<void> reviewApproval(String taskId, {required bool approved, String note = '', String reviewer = 'Manager'}) async {
    final m = taskMeta.putIfAbsent(taskId, () => TaskOpsMeta());
    m.approvalStatus = approved ? 'approved' : 'changes_requested';
    m.approvalNote = note.trim();
    m.reviewedBy = reviewer;
    m.updatedAt = DateTime.now();
    await addComment(
      taskId,
      author: reviewer,
      body: approved
          ? (note.trim().isEmpty ? 'Approved deliverable.' : 'Approved: ${note.trim()}')
          : (note.trim().isEmpty ? 'Requested changes.' : 'Changes requested: ${note.trim()}'),
    );
    Sfx.play(approved ? 'task_complete' : 'tap');
  }

  Future<void> addComment(String taskId, {required String author, required String body}) async {
    final clean = body.trim();
    if (clean.isEmpty) return;
    final list = comments.putIfAbsent(taskId, () => []);
    list.add(TaskComment(id: _id(), taskId: taskId, author: author, body: clean, createdAt: DateTime.now()));
    notifyListeners();
    await _save();
  }

  // ---------------- Automation Rules Engine ----------------
  Future<void> toggleRule(String id) async {
    final idx = rules.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      rules[idx].enabled = !rules[idx].enabled;
      notifyListeners();
      await _save();
    }
  }

  Future<void> addRule(String name, String trigger, String action) async {
    rules.insert(0, AutomationRule(id: _id(), name: name.trim(), trigger: trigger, action: action, enabled: true));
    notifyListeners();
    await _save();
  }

  Future<void> deleteRule(String id) async {
    rules.removeWhere((r) => r.id == id);
    notifyListeners();
    await _save();
  }

  Future<int> runAutomations(WorkspaceStore store) async {
    var triggered = 0;
    final now = DateTime.now();
    for (final rule in rules.where((r) => r.enabled)) {
      if (rule.trigger == 'overdue' && rule.action == 'bump_priority') {
        final overdue = store.tasks.where((t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now) && t.priority != 'urgent').toList();
        for (final t in overdue) {
          await store.updateTask(t.id, {'priority': 'urgent'});
          triggered++;
        }
        if (overdue.isNotEmpty) {
          rule.runCount += overdue.length;
          rule.lastRunAt = now;
        }
      } else if (rule.trigger == 'approval_pending' && pendingApprovalCount > 0) {
        rule.runCount += 1;
        rule.lastRunAt = now;
        triggered++;
      }
    }
    if (triggered > 0) {
      notifyListeners();
      await _save();
    }
    return triggered;
  }

  // ---------------- Business & Ops ----------------
  Future<void> addLead(String name, String company, double value, String nextAction) async {
    leads.insert(0, CrmLead(id: _id(), name: name, company: company, value: value, nextAction: nextAction));
    notifyListeners();
    await _save();
  }

  Future<void> advanceLeadStage(CrmLead lead) async {
    const stages = ['New', 'Contacted', 'Proposal', 'Won'];
    final next = (stages.indexOf(lead.stage) + 1) % stages.length;
    lead.stage = stages[next];
    notifyListeners();
    await _save();
  }

  Future<void> addGoal(String title, double target, String unit) async {
    goals.insert(0, BusinessGoal(id: _id(), title: title, target: target, unit: unit));
    notifyListeners();
    await _save();
  }

  Future<void> bumpGoal(BusinessGoal g, double delta) async {
    g.current = (g.current + delta).clamp(0, g.target * 2);
    notifyListeners();
    await _save();
  }

  Future<void> addAnnouncement(String title, String body, String author) async {
    announcements.insert(0, Announcement(id: _id(), title: title, body: body, author: author, createdAt: DateTime.now()));
    notifyListeners();
    await _save();
  }

  Future<void> addSop(String title, String category, List<String> steps) async {
    sops.insert(0, SopItem(id: _id(), title: title, category: category, steps: steps));
    notifyListeners();
    await _save();
  }

  // ---------------- E-Commerce, Healthcare & Dev Checklists ----------------
  Future<void> adjustEcomCounter(String key, int delta) async {
    if (key == 'orders') ordersToProcess = (ordersToProcess + delta).clamp(0, 9999);
    if (key == 'returns') pendingReturns = (pendingReturns + delta).clamp(0, 9999);
    if (key == 'stock') lowStockProducts = (lowStockProducts + delta).clamp(0, 9999);
    if (key == 'followups') customerFollowUps = (customerFollowUps + delta).clamp(0, 9999);
    notifyListeners();
    await _save();
  }

  Future<void> toggleChecklistItem(List<ChecklistNode> list, ChecklistNode item) async {
    item.done = !item.done;
    Sfx.play(item.done ? 'task_complete' : 'tap');
    notifyListeners();
    await _save();
  }

  Future<void> addChecklistItem(List<ChecklistNode> list, String title, String subtitle) async {
    list.add(ChecklistNode(id: _id(), title: title.trim(), subtitle: subtitle.trim(), done: false));
    Sfx.play('task_add');
    notifyListeners();
    await _save();
  }

  Future<void> deleteChecklistItem(List<ChecklistNode> list, ChecklistNode item) async {
    list.removeWhere((x) => x.id == item.id);
    notifyListeners();
    await _save();
  }

  Future<void> addBug(String title, String severity, String area) async {
    bugs.insert(0, BugItem(id: _id(), title: title, severity: severity, area: area));
    notifyListeners();
    await _save();
  }

  Future<void> cycleBugStatus(BugItem bug) async {
    const statuses = ['open', 'triaged', 'fixed'];
    bug.status = statuses[(statuses.indexOf(bug.status) + 1) % statuses.length];
    notifyListeners();
    await _save();
  }

  Future<void> resetDeployChecklist() async {
    for (final s in deploySteps) {
      s.done = false;
    }
    notifyListeners();
    await _save();
  }

  // ---------------- Freelancer & Marketing ----------------
  Future<void> addInvoice(String clientName, String project, double amount) async {
    invoices.insert(0, ClientInvoice(id: _id(), clientName: clientName, project: project, amount: amount));
    notifyListeners();
    await _save();
  }

  Future<void> cycleInvoiceStatus(ClientInvoice inv) async {
    const statuses = ['Draft', 'Sent', 'Paid', 'Overdue'];
    inv.status = statuses[(statuses.indexOf(inv.status) + 1) % statuses.length];
    notifyListeners();
    await _save();
  }

  Future<void> addContentCard(String title, String channel) async {
    contentPipeline.insert(0, ContentCard(id: _id(), title: title, channel: channel));
    notifyListeners();
    await _save();
  }

  Future<void> advanceContentStage(ContentCard card) async {
    const stages = ['Idea', 'Script', 'Editing', 'Review', 'Approval', 'Published'];
    card.stage = stages[(stages.indexOf(card.stage) + 1) % stages.length];
    notifyListeners();
    await _save();
  }

  /// Spawns real Taskora tasks in WorkspaceStore from an industry checklist.
  Future<int> spawnChecklistTasks(WorkspaceStore store, String packName, List<ChecklistNode> items) async {
    var created = 0;
    final due = DateTime.now().add(const Duration(hours: 6));
    for (final item in items.where((i) => !i.done)) {
      await store.createTask(
        title: '[$packName] ${item.title}',
        description: item.subtitle,
        priority: 'medium',
        dueDate: due,
      );
      created++;
    }
    return created;
  }
}

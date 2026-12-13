// Typed models mirroring the Supabase schema used by the Taskora web app.

DateTime? parseDt(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}

int asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? fallback;
}

String asStr(dynamic v, [String fallback = '']) => v == null ? fallback : v.toString();

bool asBool(dynamic v) => v == true;

List<Map<String, dynamic>> asMapList(dynamic v) {
  if (v is List) {
    return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  return [];
}

List<String> asStrList(dynamic v) {
  if (v is List) return v.map((e) => e.toString()).toList();
  return [];
}

class Subtask {
  String id;
  String taskId;
  String title;
  bool isCompleted;
  int position;

  Subtask({required this.id, required this.taskId, required this.title, this.isCompleted = false, this.position = 0});

  factory Subtask.fromJson(Map<String, dynamic> j) => Subtask(
        id: asStr(j['id']),
        taskId: asStr(j['task_id']),
        title: asStr(j['title']),
        isCompleted: asBool(j['is_completed']),
        position: asInt(j['position']),
      );
}

class Task {
  String id;
  String workspaceId;
  String? projectId;
  String title;
  String description;
  String status;
  String priority;
  DateTime? startDate;
  DateTime? dueDate;
  int estimatedMinutes;
  int timeSpentMinutes;
  int position;
  bool isCompleted;
  DateTime? completedAt;
  bool isFocusFeatured;
  String repeatRule;
  DateTime? createdAt;
  List<Subtask> subtasks;

  Task({
    required this.id,
    required this.workspaceId,
    this.projectId,
    required this.title,
    this.description = '',
    this.status = 'todo',
    this.priority = 'medium',
    this.startDate,
    this.dueDate,
    this.estimatedMinutes = 30,
    this.timeSpentMinutes = 0,
    this.position = 0,
    this.isCompleted = false,
    this.completedAt,
    this.isFocusFeatured = false,
    this.repeatRule = 'never',
    this.createdAt,
    List<Subtask>? subtasks,
  }) : subtasks = subtasks ?? [];

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: asStr(j['id']),
        workspaceId: asStr(j['workspace_id']),
        projectId: j['project_id']?.toString(),
        title: asStr(j['title'], 'Untitled task'),
        description: asStr(j['description']),
        status: asStr(j['status'], 'todo'),
        priority: asStr(j['priority'], 'medium'),
        startDate: parseDt(j['start_date']),
        dueDate: parseDt(j['due_date']),
        estimatedMinutes: asInt(j['estimated_minutes'], 30),
        timeSpentMinutes: asInt(j['time_spent_minutes']),
        position: asInt(j['position']),
        isCompleted: asBool(j['is_completed']),
        completedAt: parseDt(j['completed_at']),
        isFocusFeatured: asBool(j['is_focus_featured']),
        repeatRule: asStr(j['repeat_rule'], 'never'),
        createdAt: parseDt(j['created_at']),
      );

  bool get isOverdue => !isCompleted && dueDate != null && dueDate!.isBefore(DateTime.now());
}

class Project {
  String id;
  String name;
  String description;
  String color;
  DateTime? targetDate;
  String status;
  DateTime? createdAt;

  Project({required this.id, required this.name, this.description = '', this.color = '#C5F45B', this.targetDate, this.status = 'active', this.createdAt});

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: asStr(j['id']),
        name: asStr(j['name'], 'Project'),
        description: asStr(j['description']),
        color: asStr(j['color'], '#C5F45B'),
        targetDate: parseDt(j['target_date']),
        status: asStr(j['status'], 'active'),
        createdAt: parseDt(j['created_at']),
      );
}

class Note {
  String id;
  String? projectId;
  String? folderId;
  String title;
  String content;
  List<Map<String, dynamic>> checklist;
  String? aiSummary;
  List<String> tags;
  bool isPinned;
  List<Map<String, dynamic>> versionHistory;
  DateTime? updatedAt;

  Note({
    required this.id,
    this.projectId,
    this.folderId,
    required this.title,
    this.content = '',
    List<Map<String, dynamic>>? checklist,
    this.aiSummary,
    List<String>? tags,
    this.isPinned = false,
    List<Map<String, dynamic>>? versionHistory,
    this.updatedAt,
  })  : checklist = checklist ?? [],
        tags = tags ?? [],
        versionHistory = versionHistory ?? [];

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: asStr(j['id']),
        projectId: j['project_id']?.toString(),
        folderId: j['folder_id']?.toString(),
        title: asStr(j['title'], 'Untitled note'),
        content: asStr(j['content']),
        checklist: asMapList(j['checklist_items']),
        aiSummary: j['ai_summary']?.toString(),
        tags: asStrList(j['tags']),
        isPinned: asBool(j['is_pinned']),
        versionHistory: asMapList(j['version_history']),
        updatedAt: parseDt(j['updated_at']),
      );
}

class CalendarEvent {
  String id;
  String? taskId;
  String title;
  String eventType;
  DateTime startAt;
  DateTime endAt;
  int? reminderMinutes;
  String color;

  CalendarEvent({required this.id, this.taskId, required this.title, this.eventType = 'event', required this.startAt, required this.endAt, this.reminderMinutes, this.color = '#C5F45B'});

  factory CalendarEvent.fromJson(Map<String, dynamic> j) {
    final start = parseDt(j['start_at']) ?? DateTime.now();
    return CalendarEvent(
      id: asStr(j['id']),
      taskId: j['task_id']?.toString(),
      title: asStr(j['title'], 'Event'),
      eventType: asStr(j['event_type'], 'event'),
      startAt: start,
      endAt: parseDt(j['end_at']) ?? start.add(const Duration(hours: 1)),
      reminderMinutes: j['reminder_minutes'] == null ? null : asInt(j['reminder_minutes']),
      color: asStr(j['color'], '#C5F45B'),
    );
  }
}

class FocusSession {
  String id;
  String? taskId;
  String taskTitle;
  String mode;
  int plannedMinutes;
  int actualMinutes;
  int completedSessions;
  DateTime? startedAt;
  String status;

  FocusSession({required this.id, this.taskId, this.taskTitle = '', this.mode = 'pomodoro', this.plannedMinutes = 25, this.actualMinutes = 0, this.completedSessions = 0, this.startedAt, this.status = 'completed'});

  factory FocusSession.fromJson(Map<String, dynamic> j) => FocusSession(
        id: asStr(j['id']),
        taskId: j['task_id']?.toString(),
        taskTitle: asStr(j['task_title']),
        mode: asStr(j['mode'], 'pomodoro'),
        plannedMinutes: asInt(j['planned_minutes'], 25),
        actualMinutes: asInt(j['actual_minutes']),
        completedSessions: asInt(j['completed_sessions']),
        startedAt: parseDt(j['started_at']),
        status: asStr(j['status'], 'completed'),
      );
}

class ActivityLog {
  String id;
  String actorType;
  String actorName;
  String action;
  String entityType;
  String entityTitle;
  String summary;
  DateTime? createdAt;

  ActivityLog({required this.id, this.actorType = 'user', this.actorName = '', this.action = '', this.entityType = '', this.entityTitle = '', this.summary = '', this.createdAt});

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        id: asStr(j['id']),
        actorType: asStr(j['actor_type'], 'user'),
        actorName: asStr(j['actor_name']),
        action: asStr(j['action']),
        entityType: asStr(j['entity_type']),
        entityTitle: asStr(j['entity_title']),
        summary: asStr(j['summary']),
        createdAt: parseDt(j['created_at']),
      );
}

class AppNotification {
  String id;
  String type;
  String title;
  String body;
  String actionUrl;
  bool isRead;
  DateTime? createdAt;

  AppNotification({required this.id, this.type = 'info', required this.title, this.body = '', this.actionUrl = '', this.isRead = false, this.createdAt});

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: asStr(j['id']),
        type: asStr(j['type'], 'info'),
        title: asStr(j['title']),
        body: asStr(j['body']),
        actionUrl: asStr(j['action_url']),
        isRead: asBool(j['is_read']),
        createdAt: parseDt(j['created_at']),
      );
}

class Reminder {
  String id;
  String? taskId;
  DateTime remindAt;
  String label;
  bool isSent;

  Reminder({required this.id, this.taskId, required this.remindAt, this.label = '', this.isSent = false});

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: asStr(j['id']),
        taskId: j['task_id']?.toString(),
        remindAt: parseDt(j['remind_at']) ?? DateTime.now(),
        label: asStr(j['label']),
        isSent: asBool(j['is_sent']),
      );
}

class TaskDraft {
  String id;
  bool selected;
  String title;
  String? dueDate; // yyyy-MM-dd
  String dueLabel;
  String priority;
  String projectName;
  List<String> subtasks;

  TaskDraft({required this.id, this.selected = true, required this.title, this.dueDate, this.dueLabel = 'Flexible', this.priority = 'medium', this.projectName = 'General', List<String>? subtasks})
      : subtasks = subtasks ?? [];

  factory TaskDraft.fromJson(Map<String, dynamic> j, [int idx = 0]) => TaskDraft(
        id: asStr(j['id'], 'draft-${DateTime.now().millisecondsSinceEpoch}-$idx'),
        selected: j['selected'] == null ? true : asBool(j['selected']),
        title: asStr(j['title'], 'Extracted task'),
        dueDate: j['due_date']?.toString(),
        dueLabel: asStr(j['due_label'], j['due_date']?.toString() ?? 'Flexible'),
        priority: asStr(j['priority'], 'medium'),
        projectName: asStr(j['project_name'], 'General'),
        subtasks: asStrList(j['subtasks']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'selected': selected,
        'title': title,
        'due_date': dueDate,
        'due_label': dueLabel,
        'priority': priority,
        'project_name': projectName,
        'subtasks': subtasks,
      };
}

class AiCapture {
  String id;
  String captureType;
  String rawText;
  String status;
  List<TaskDraft> drafts;
  String providerId;
  DateTime? createdAt;

  AiCapture({required this.id, this.captureType = 'text', this.rawText = '', this.status = 'unprocessed', List<TaskDraft>? drafts, this.providerId = '', this.createdAt}) : drafts = drafts ?? [];

  factory AiCapture.fromJson(Map<String, dynamic> j) {
    final items = asMapList(j['extracted_items']);
    return AiCapture(
      id: asStr(j['id']),
      captureType: asStr(j['capture_type'], 'text'),
      rawText: asStr(j['raw_text']),
      status: asStr(j['status'], 'unprocessed'),
      drafts: [for (var i = 0; i < items.length; i++) TaskDraft.fromJson(items[i], i)],
      providerId: asStr(j['provider_id']),
      createdAt: parseDt(j['created_at']),
    );
  }
}

class AiActionRequest {
  String id;
  String title;
  String summary;
  String status;
  List<Map<String, dynamic>> actions;
  DateTime? createdAt;

  AiActionRequest({required this.id, this.title = '', this.summary = '', this.status = 'pending', List<Map<String, dynamic>>? actions, this.createdAt}) : actions = actions ?? [];

  factory AiActionRequest.fromJson(Map<String, dynamic> j) => AiActionRequest(
        id: asStr(j['id']),
        title: asStr(j['title'], 'AI proposed changes'),
        summary: asStr(j['summary']),
        status: asStr(j['status'], 'pending'),
        actions: asMapList(j['actions_json']),
        createdAt: parseDt(j['created_at']),
      );
}

class AiPlan {
  String id;
  String planType;
  String planDate;
  String summary;
  List<Map<String, dynamic>> blocks;
  String status;
  DateTime? createdAt;

  AiPlan({required this.id, this.planType = 'daily', this.planDate = '', this.summary = '', List<Map<String, dynamic>>? blocks, this.status = 'proposed', this.createdAt}) : blocks = blocks ?? [];

  factory AiPlan.fromJson(Map<String, dynamic> j) => AiPlan(
        id: asStr(j['id']),
        planType: asStr(j['plan_type'], 'daily'),
        planDate: asStr(j['plan_date']),
        summary: asStr(j['summary']),
        blocks: asMapList(j['blocks_json']),
        status: asStr(j['status'], 'proposed'),
        createdAt: parseDt(j['created_at']),
      );
}

/// Local deterministic task extractor used when no AI provider is connected.
/// Port of src/lib/aiFallback.ts.
List<TaskDraft> parseCaptureLocally(String rawText, {DateTime? now}) {
  final splitter = RegExp(r'(?:,\s*and\s+|,\s+|\.\s+|\n+|;\s+)', caseSensitive: false);
  final prefix = RegExp(r'^(i need to|need to|please|remember to|todo:)\s+', caseSensitive: false);
  var parts = rawText.split(splitter).map((s) => s.replaceFirst(prefix, '').trim()).where((s) => s.length >= 3).toList();
  if (parts.isEmpty && rawText.trim().isNotEmpty) parts = [rawText.trim()];
  final n = now ?? DateTime.now();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  String iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  final out = <TaskDraft>[];
  for (var i = 0; i < parts.length && i < 8; i++) {
    final chunk = parts[i];
    final lower = chunk.toLowerCase();
    var priority = 'medium';
    if (lower.contains('urgent') || lower.contains('asap') || lower.contains('today')) priority = 'high';
    if (lower.contains('by thursday') || lower.contains('by friday') || lower.contains('deadline')) priority = 'high';

    var dueLabel = 'This week';
    String? dueDate;
    if (lower.contains('tomorrow')) {
      dueLabel = 'Tomorrow';
      dueDate = iso(DateTime(n.year, n.month, n.day + 1));
    } else if (lower.contains('today')) {
      dueLabel = 'Today';
      dueDate = iso(n);
    } else if (lower.contains('next week')) {
      dueLabel = 'Next week';
      dueDate = iso(DateTime(n.year, n.month, n.day + 7));
    }
    var title = chunk[0].toUpperCase() + chunk.substring(1);
    if (title.endsWith('.')) title = title.substring(0, title.length - 1);
    out.add(TaskDraft(id: 'draft-$stamp-$i', title: title, dueDate: dueDate, dueLabel: dueLabel, priority: priority));
  }
  return out;
}

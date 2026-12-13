import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import '../notify_service.dart';
import '../sound.dart';
import '../widgets/toast.dart';

typedef JsonMap = Map<String, dynamic>;

/// Port of the web WorkspaceContext: all workspace data + CRUD against Supabase.
class WorkspaceStore extends ChangeNotifier {
  final SupabaseClient sb = Supabase.instance.client;

  String? uid;
  String? fullName;
  bool isPro = false;
  bool loading = false;

  static const int freeMaxWorkspaces = 1;
  static const int freeMaxProjects = 3;
  static const int freeMaxOpenTasks = 25;
  static const int freeMaxAiDaily = 10;

  List<JsonMap> workspaces = [];
  String? activeWorkspaceId;
  List<JsonMap> members = [];
  List<JsonMap> invitations = [];
  List<JsonMap> myPendingInvitations = [];
  List<Project> projects = [];
  List<Task> tasks = [];
  List<JsonMap> recurringTasks = [];
  List<JsonMap> taskTemplates = [];
  List<JsonMap> folders = [];
  List<Note> notes = [];
  List<CalendarEvent> events = [];
  List<JsonMap> attachments = [];
  List<FocusSession> focusSessions = [];
  List<ActivityLog> activityLogs = [];
  List<AppNotification> notifications = [];
  List<Reminder> reminders = [];
  List<JsonMap> integrations = [];
  List<JsonMap> aiProviders = [];
  List<JsonMap> aiModels = [];
  List<JsonMap> aiConnections = [];
  final Set<String> localConnectedProviders = {};
  final Map<String, String> localProviderModels = {};
  String? _localActiveProviderId;
  JsonMap? aiPreferences;
  JsonMap? aiPermissions;
  List<AiCapture> aiCaptures = [];
  List<JsonMap> aiConversations = [];
  List<AiActionRequest> aiActionRequests = [];
  List<AiPlan> aiPlans = [];
  JsonMap? userPreferences;

  Timer? _reminderTimer;
  bool _checking = false;

  JsonMap? get activeWorkspace {
    if (workspaces.isEmpty) return null;
    return workspaces.firstWhere((w) => w['id'] == activeWorkspaceId, orElse: () => workspaces.first);
  }

  String? get wsId => activeWorkspace?['id']?.toString();
  int get unreadCount => notifications.where((n) => !n.isRead).length;
  Project? projectById(String? id) => id == null ? null : projects.where((p) => p.id == id).firstOrNull;
  Task? taskById(String? id) => id == null ? null : tasks.where((t) => t.id == id).firstOrNull;

  Future<void> bind(String? userId, String? name, {bool isPro = false}) async {
    fullName = name ?? fullName;
    this.isPro = isPro;
    if (userId == uid) return;
    uid = userId;
    _reminderTimer?.cancel();
    if (uid == null) {
      _clear();
      notifyListeners();
      return;
    }
    await refreshAll();
    _reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) => checkDueReminders());
    checkDueReminders();
  }

  void _clear() {
    workspaces = [];
    activeWorkspaceId = null;
    members = [];
    invitations = [];
    myPendingInvitations = [];
    projects = [];
    tasks = [];
    recurringTasks = [];
    taskTemplates = [];
    folders = [];
    notes = [];
    events = [];
    attachments = [];
    focusSessions = [];
    activityLogs = [];
    notifications = [];
    reminders = [];
    integrations = [];
    aiCaptures = [];
    aiConversations = [];
    aiActionRequests = [];
    aiPlans = [];
    userPreferences = null;
    aiPreferences = null;
    aiPermissions = null;
  }

  Future<List<JsonMap>> _q(Future<List<JsonMap>> f) async {
    try {
      return await f;
    } catch (e) {
      debugPrint('query failed: $e');
      return [];
    }
  }

  Future<JsonMap?> _one(Future<JsonMap?> f) async {
    try {
      return await f;
    } catch (e) {
      debugPrint('query failed: $e');
      return null;
    }
  }

  Future<void> refreshAll() async {
    final u = uid;
    if (u == null) return;
    loading = true;
    notifyListeners();
    try {
      final results = await Future.wait<dynamic>([
        _q(sb.from('workspaces').select().order('created_at', ascending: true)),
        _one(sb.from('user_preferences').select().eq('user_id', u).maybeSingle()),
        _q(sb.from('ai_providers').select().order('sort_order', ascending: true)),
        _q(sb.from('ai_models').select()),
        _q(sb.from('user_ai_connections_safe').select().eq('user_id', u)),
        _one(sb.from('ai_preferences').select().eq('user_id', u).maybeSingle()),
        _one(sb.from('ai_permissions').select().eq('user_id', u).maybeSingle()),
      ]);
      var wsList = results[0] as List<JsonMap>;
      final myEmail = sb.auth.currentUser?.email?.trim().toLowerCase();
      if (myEmail != null && myEmail.isNotEmpty) {
        myPendingInvitations = await _q(
          sb.from('workspace_invitations').select().ilike('email', myEmail).eq('status', 'pending').order('created_at', ascending: false),
        );
      } else {
        myPendingInvitations = [];
      }
      if (wsList.isEmpty) {
        try {
          final created = await sb.from('workspaces').insert({'name': '${fullName ?? 'My'} Workspace', 'owner_id': u}).select().single();
          await sb.from('workspace_members').upsert({'workspace_id': created['id'], 'user_id': u, 'role': 'owner'});
          wsList = [created];
        } catch (e) {
          debugPrint('workspace create failed: $e');
        }
      }
      workspaces = wsList;
      userPreferences = results[1] as JsonMap?;
      aiProviders = results[2] as List<JsonMap>;
      aiModels = results[3] as List<JsonMap>;
      aiConnections = results[4] as List<JsonMap>;
      aiPreferences = results[5] as JsonMap?;
      aiPermissions = results[6] as JsonMap?;

      await _loadLocalAiState();

      final prefWs = userPreferences?['active_workspace_id']?.toString();
      activeWorkspaceId = (prefWs != null && wsList.any((w) => w['id'] == prefWs)) ? prefWs : (wsList.isNotEmpty ? wsList.first['id']?.toString() : null);
      if (activeWorkspaceId != null) await refreshScoped(activeWorkspaceId!, u);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshScoped(String ws, String u) async {
    final r = await Future.wait<List<JsonMap>>([
      _q(sb.from('workspace_members').select('*, profile:profiles(*)').eq('workspace_id', ws)),
      _q(sb.from('workspace_invitations').select().eq('workspace_id', ws).order('created_at', ascending: false)),
      _q(sb.from('projects').select().eq('workspace_id', ws).order('created_at', ascending: true)),
      _q(sb.from('tasks').select().eq('workspace_id', ws).order('position', ascending: true).order('created_at', ascending: false)),
      _q(sb.from('subtasks').select().order('position', ascending: true)),
      _q(sb.from('recurring_tasks').select().eq('workspace_id', ws).order('created_at', ascending: false)),
      _q(sb.from('task_templates').select().eq('workspace_id', ws).order('created_at', ascending: false)),
      _q(sb.from('folders').select().eq('workspace_id', ws).order('created_at', ascending: true)),
      _q(sb.from('notes').select().eq('workspace_id', ws).order('is_pinned', ascending: false).order('updated_at', ascending: false)),
      _q(sb.from('calendar_events').select().eq('workspace_id', ws).order('start_at', ascending: true)),
      _q(sb.from('attachments').select().eq('workspace_id', ws).order('created_at', ascending: false)),
      _q(sb.from('focus_sessions').select().eq('owner_id', u).order('started_at', ascending: false).limit(60)),
      _q(sb.from('activity_logs').select().eq('workspace_id', ws).order('created_at', ascending: false).limit(60)),
      _q(sb.from('notifications').select().eq('user_id', u).order('created_at', ascending: false).limit(40)),
      _q(sb.from('reminders').select().eq('workspace_id', ws).order('remind_at', ascending: true)),
      _q(sb.from('integrations').select().eq('workspace_id', ws)),
      _q(sb.from('ai_inbox_captures').select().eq('workspace_id', ws).order('created_at', ascending: false)),
      _q(sb.from('ai_conversations').select().eq('user_id', u).order('updated_at', ascending: false)),
      _q(sb.from('ai_action_requests').select().eq('user_id', u).order('created_at', ascending: false)),
      _q(sb.from('ai_plans').select().eq('user_id', u).order('created_at', ascending: false).limit(20)),
    ]);
    final subMap = <String, List<Subtask>>{};
    for (final s in r[4].map(Subtask.fromJson)) {
      subMap.putIfAbsent(s.taskId, () => []).add(s);
    }
    members = r[0];
    invitations = r[1];
    projects = r[2].map(Project.fromJson).toList();
    tasks = r[3].map((j) => Task.fromJson(j)..subtasks = subMap[j['id']?.toString()] ?? []).toList();
    recurringTasks = r[5];
    taskTemplates = r[6];
    folders = r[7];
    notes = r[8].map(Note.fromJson).toList();
    events = r[9].map(CalendarEvent.fromJson).toList();
    attachments = r[10];
    focusSessions = r[11].map(FocusSession.fromJson).toList();
    activityLogs = r[12].map(ActivityLog.fromJson).toList();
    notifications = r[13].map(AppNotification.fromJson).toList();
    reminders = r[14].map(Reminder.fromJson).toList();
    integrations = r[15];
    aiCaptures = r[16].map(AiCapture.fromJson).toList();
    aiConversations = r[17];
    aiActionRequests = r[18].map(AiActionRequest.fromJson).toList();
    aiPlans = r[19].map(AiPlan.fromJson).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------- workspace
  Future<void> logActivity({String actorType = 'user', String? actorName, required String action, required String entityType, String? entityId, required String entityTitle, required String summary}) async {
    if (uid == null || wsId == null) return;
    try {
      final row = await sb.from('activity_logs').insert({
        'workspace_id': wsId,
        'actor_id': uid,
        'actor_type': actorType,
        'actor_name': actorName ?? fullName ?? 'You',
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'entity_title': entityTitle,
        'summary': summary,
      }).select().single();
      activityLogs.insert(0, ActivityLog.fromJson(row));
      notifyListeners();
    } catch (e) {
      debugPrint('activity log failed: $e');
    }
  }

  Future<void> switchWorkspace(String id) async {
    if (uid == null) return;
    activeWorkspaceId = id;
    notifyListeners();
    try {
      await sb.from('user_preferences').upsert({'user_id': uid, 'active_workspace_id': id}, onConflict: 'user_id');
    } catch (_) {}
    await refreshScoped(id, uid!);
  }

  Future<void> createWorkspace(String name) async {
    if (uid == null) return;
    if (!isPro && workspaces.length >= freeMaxWorkspaces) {
      throw Exception('Free plan allows $freeMaxWorkspaces workspace. Upgrade to Pro via WhatsApp for unlimited workspaces.');
    }
    final row = await sb.from('workspaces').insert({'name': name, 'owner_id': uid}).select().single();
    await sb.from('workspace_members').insert({'workspace_id': row['id'], 'user_id': uid, 'role': 'owner'});
    workspaces.add(row);
    await switchWorkspace(row['id'].toString());
  }

  // ---------------------------------------------------------------- tasks
  Future<Task?> createTask({
    required String title,
    String description = '',
    String priority = 'medium',
    String status = 'todo',
    String? projectId,
    DateTime? dueDate,
    DateTime? startDate,
    int estimatedMinutes = 30,
    String repeatRule = 'never',
    List<String> subtasks = const [],
  }) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    if (!isPro && tasks.where((t) => !t.isCompleted).length >= freeMaxOpenTasks) {
      throw Exception('Free plan limit ($freeMaxOpenTasks open tasks) reached. Upgrade to Pro in Settings.');
    }
    final row = await sb.from('tasks').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'title': title.trim().isEmpty ? 'Untitled task' : title.trim(),
      'description': description,
      'priority': priority,
      'status': status,
      'project_id': projectId,
      'due_date': dueDate?.toUtc().toIso8601String(),
      'start_date': startDate?.toUtc().toIso8601String(),
      'estimated_minutes': estimatedMinutes,
      'repeat_rule': repeatRule,
    }).select().single();
    final task = Task.fromJson(row);
    final clean = subtasks.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (clean.isNotEmpty) {
      final rows = [for (var i = 0; i < clean.length; i++) {'task_id': task.id, 'owner_id': uid, 'title': clean[i], 'position': i}];
      final sData = await sb.from('subtasks').insert(rows).select();
      task.subtasks = sData.map(Subtask.fromJson).toList();
    }
    tasks.insert(0, task);
    Sfx.play('task_add');
    notifyListeners();
    await logActivity(action: 'created', entityType: 'task', entityId: task.id, entityTitle: task.title, summary: 'Created task "${task.title}"');
    return task;
  }

  Future<void> updateTask(String id, JsonMap patch) async {
    final row = await sb.from('tasks').update(patch).eq('id', id).select().single();
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx >= 0) {
      final subs = tasks[idx].subtasks;
      tasks[idx] = Task.fromJson(row)..subtasks = subs;
    }
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    final target = taskById(id);
    await sb.from('tasks').delete().eq('id', id);
    tasks.removeWhere((t) => t.id == id);
    notifyListeners();
    if (target != null) {
      await logActivity(action: 'deleted', entityType: 'task', entityId: id, entityTitle: target.title, summary: 'Deleted task "${target.title}"');
    }
  }

  Future<void> toggleTaskComplete(Task t) async {
    final next = !t.isCompleted;
    await updateTask(t.id, {
      'is_completed': next,
      'status': next ? 'done' : 'todo',
      'completed_at': next ? DateTime.now().toUtc().toIso8601String() : null,
    });
    if (next) {
      Sfx.play('task_complete');
      await logActivity(action: 'completed', entityType: 'task', entityId: t.id, entityTitle: t.title, summary: 'Completed "${t.title}"');
    }
  }

  Future<void> addSubtask(String taskId, String title) async {
    final task = taskById(taskId);
    if (task == null || uid == null) return;
    final row = await sb.from('subtasks').insert({'task_id': taskId, 'owner_id': uid, 'title': title, 'position': task.subtasks.length}).select().single();
    task.subtasks.add(Subtask.fromJson(row));
    notifyListeners();
  }

  Future<void> toggleSubtask(Subtask s) async {
    final next = !s.isCompleted;
    await sb.from('subtasks').update({'is_completed': next}).eq('id', s.id);
    s.isCompleted = next;
    if (next) Sfx.play('task_add');
    notifyListeners();
  }

  Future<void> deleteSubtask(Subtask s) async {
    await sb.from('subtasks').delete().eq('id', s.id);
    taskById(s.taskId)?.subtasks.removeWhere((x) => x.id == s.id);
    notifyListeners();
  }

  Future<void> saveTaskTags(String taskId, List<String> names) async {
    if (uid == null || wsId == null) return;
    final unique = names.map((n) => n.trim().replaceFirst('#', '')).where((n) => n.isNotEmpty).toSet();
    for (final name in unique) {
      try {
        final tag = await sb.from('tags').upsert({'workspace_id': wsId, 'owner_id': uid, 'name': name}, onConflict: 'workspace_id,name').select('id').single();
        await sb.from('task_tags').upsert({'task_id': taskId, 'tag_id': tag['id']}, onConflict: 'task_id,tag_id');
      } catch (e) {
        debugPrint('tag save failed: $e');
      }
    }
  }

  Future<void> createReminder({String? taskId, String? eventId, required DateTime remindAt, required String label}) async {
    if (uid == null || wsId == null) return;
    final row = await sb.from('reminders').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'task_id': taskId,
      'event_id': eventId,
      'remind_at': remindAt.toUtc().toIso8601String(),
      'label': label,
    }).select().single();
    reminders.add(Reminder.fromJson(row));
    notifyListeners();
  }

  // ---------------------------------------------------------------- recurring & templates
  Future<void> createRecurringTask(JsonMap input) async {
    if (uid == null || wsId == null) return;
    final row = await sb.from('recurring_tasks').insert({'workspace_id': wsId, 'owner_id': uid, ...input}).select().single();
    recurringTasks.insert(0, row);
    notifyListeners();
  }

  Future<void> toggleRecurringTask(JsonMap item) async {
    final row = await sb.from('recurring_tasks').update({'is_active': item['is_active'] != true}).eq('id', item['id']).select().single();
    final i = recurringTasks.indexWhere((r) => r['id'] == item['id']);
    if (i >= 0) recurringTasks[i] = row;
    notifyListeners();
  }

  Future<void> deleteRecurringTask(String id) async {
    await sb.from('recurring_tasks').delete().eq('id', id);
    recurringTasks.removeWhere((r) => r['id'] == id);
    notifyListeners();
  }

  Future<void> createTaskTemplate(JsonMap input) async {
    if (uid == null || wsId == null) return;
    final row = await sb.from('task_templates').insert({'workspace_id': wsId, 'owner_id': uid, ...input}).select().single();
    taskTemplates.insert(0, row);
    notifyListeners();
  }

  Future<int> applyTaskTemplate(JsonMap tpl) async {
    var count = 0;
    for (final item in asMapList(tpl['tasks_json'])) {
      await createTask(title: asStr(item['title'], 'Task'), priority: asStr(item['priority'], 'medium'), estimatedMinutes: asInt(item['estimated_minutes'], 30));
      count++;
    }
    return count;
  }

  Future<void> deleteTaskTemplate(String id) async {
    await sb.from('task_templates').delete().eq('id', id);
    taskTemplates.removeWhere((t) => t['id'] == id);
    notifyListeners();
  }

  // ---------------------------------------------------------------- projects
  Future<Project?> createProject({required String name, String color = '#C5F45B', String description = '', DateTime? targetDate}) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    if (!isPro && projects.where((p) => p.status == 'active').length >= freeMaxProjects) {
      throw Exception('Free plan limit ($freeMaxProjects active projects) reached. Upgrade to Pro in Settings.');
    }
    final row = await sb.from('projects').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'name': name.trim().isEmpty ? 'New Project' : name.trim(),
      'color': color,
      'description': description,
      'target_date': targetDate == null ? null : _dateOnly(targetDate),
    }).select().single();
    final p = Project.fromJson(row);
    projects.add(p);
    notifyListeners();
    await logActivity(action: 'created', entityType: 'project', entityId: p.id, entityTitle: p.name, summary: 'Created project "${p.name}"');
    return p;
  }

  Future<void> updateProject(String id, JsonMap patch) async {
    final row = await sb.from('projects').update(patch).eq('id', id).select().single();
    final i = projects.indexWhere((p) => p.id == id);
    if (i >= 0) projects[i] = Project.fromJson(row);
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    await sb.from('projects').delete().eq('id', id);
    projects.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // ---------------------------------------------------------------- notes
  Future<JsonMap?> createFolder(String name, [String color = '#C5F45B']) async {
    if (uid == null || wsId == null) return null;
    final row = await sb.from('folders').insert({'workspace_id': wsId, 'owner_id': uid, 'name': name, 'color': color}).select().single();
    folders.add(row);
    notifyListeners();
    return row;
  }

  Future<Note?> saveNote({String? id, required String title, required String content, List<Map<String, dynamic>> checklist = const [], List<String> tags = const [], bool isPinned = false, String? folderId, String? projectId, String? aiSummary}) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    if (id != null) {
      final existing = notes.where((n) => n.id == id).firstOrNull;
      final history = existing == null
          ? <Map<String, dynamic>>[]
          : [
              {'saved_at': DateTime.now().toUtc().toIso8601String(), 'title': existing.title, 'content': existing.content},
              ...existing.versionHistory,
            ].take(10).toList();
      final row = await sb.from('notes').update({
        'title': title,
        'content': content,
        'checklist_items': checklist,
        'tags': tags,
        'is_pinned': isPinned,
        'folder_id': folderId,
        'project_id': projectId,
        'ai_summary': aiSummary,
        'version_history': history,
      }).eq('id', id).select().single();
      final n = Note.fromJson(row);
      final i = notes.indexWhere((x) => x.id == id);
      if (i >= 0) notes[i] = n;
      notifyListeners();
      return n;
    }
    final row = await sb.from('notes').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'title': title.trim().isEmpty ? 'Untitled note' : title,
      'content': content,
      'checklist_items': checklist,
      'tags': tags,
      'is_pinned': isPinned,
      'folder_id': folderId,
      'project_id': projectId,
      'ai_summary': aiSummary,
    }).select().single();
    final n = Note.fromJson(row);
    notes.insert(0, n);
    notifyListeners();
    await logActivity(action: 'created', entityType: 'note', entityId: n.id, entityTitle: n.title, summary: 'Created note "${n.title}"');
    return n;
  }

  Future<void> deleteNote(String id) async {
    await sb.from('notes').delete().eq('id', id);
    notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // ---------------------------------------------------------------- calendar
  Future<CalendarEvent?> createEvent({required String title, String eventType = 'event', required DateTime startAt, required DateTime endAt, String? taskId, int? reminderMinutes, String color = '#C5F45B'}) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    final row = await sb.from('calendar_events').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'title': title,
      'event_type': eventType,
      'start_at': startAt.toUtc().toIso8601String(),
      'end_at': endAt.toUtc().toIso8601String(),
      'task_id': taskId,
      'reminder_minutes': reminderMinutes,
      'color': color,
    }).select().single();
    final ev = CalendarEvent.fromJson(row);
    events.add(ev);
    events.sort((a, b) => a.startAt.compareTo(b.startAt));
    if (reminderMinutes != null) {
      final at = startAt.subtract(Duration(minutes: reminderMinutes));
      if (at.isAfter(DateTime.now())) {
        try {
          await createReminder(eventId: ev.id, remindAt: at, label: 'Upcoming: $title');
        } catch (_) {}
      }
    }
    notifyListeners();
    return ev;
  }

  Future<void> deleteEvent(String id) async {
    await sb.from('calendar_events').delete().eq('id', id);
    events.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  // ---------------------------------------------------------------- files
  Future<JsonMap?> uploadFile({
    required String fileName,
    required Uint8List bytes,
    String? projectId,
    String? taskId,
    String? noteId,
  }) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    if (bytes.length > 25 * 1024 * 1024) throw Exception('File exceeds 25 MB limit');
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath = '$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await sb.storage.from('taskora-files').uploadBinary(storagePath, bytes);

    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    final mime = switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'pdf' => 'application/pdf',
      'txt' => 'text/plain',
      _ => 'application/octet-stream',
    };

    final row = await sb.from('attachments').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'project_id': projectId,
      'task_id': taskId,
      'note_id': noteId,
      'file_name': fileName,
      'storage_path': storagePath,
      'mime_type': mime,
      'size_bytes': bytes.length,
    }).select().single();
    attachments.insert(0, row);
    Sfx.play('task_add');
    notifyListeners();
    return row;
  }

  Future<void> deleteAttachment(JsonMap att) async {
    try {
      await sb.storage.from('taskora-files').remove([att['storage_path'].toString()]);
    } catch (_) {}
    await sb.from('attachments').delete().eq('id', att['id']);
    attachments.removeWhere((a) => a['id'] == att['id']);
    notifyListeners();
  }

  Future<String?> signedFileUrl(String path) async {
    try {
      return await sb.storage.from('taskora-files').createSignedUrl(path, 300);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------- focus
  Future<void> saveFocusSession({String? taskId, required String taskTitle, required String mode, required int plannedMinutes, required int actualMinutes, int completedSessions = 1, int targetSessions = 4, required DateTime startedAt}) async {
    if (uid == null || wsId == null) return;
    final row = await sb.from('focus_sessions').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'task_id': taskId,
      'task_title': taskTitle,
      'mode': mode,
      'planned_minutes': plannedMinutes,
      'actual_minutes': actualMinutes,
      'completed_sessions': completedSessions,
      'target_sessions': targetSessions,
      'started_at': startedAt.toUtc().toIso8601String(),
      'ended_at': DateTime.now().toUtc().toIso8601String(),
      'status': 'completed',
    }).select().single();
    focusSessions.insert(0, FocusSession.fromJson(row));
    final t = taskById(taskId);
    if (t != null && actualMinutes > 0) {
      await updateTask(t.id, {'time_spent_minutes': t.timeSpentMinutes + actualMinutes});
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- notifications & reminders
  Future<void> dispatchNotification({required String type, required String title, required String body, required String actionUrl}) async {
    if (uid == null) return;
    try {
      final row = await sb.from('notifications').insert({
        'user_id': uid,
        'workspace_id': wsId,
        'type': type,
        'title': title,
        'body': body,
        'action_url': actionUrl,
      }).select().single();
      notifications.insert(0, AppNotification.fromJson(row));
    } catch (e) {
      debugPrint('notification insert failed: $e');
    }
    Sfx.play('notify');
    showToast(body.isEmpty ? title : '$title - $body');
    if (userPreferences?['notify_push'] != false) {
      await NotifyService.show(title: title, body: body);
    }
    notifyListeners();
  }

  Future<void> checkDueReminders() async {
    if (_checking || uid == null || wsId == null) return;
    _checking = true;
    try {
      final now = DateTime.now();
      for (final rem in reminders.where((r) => !r.isSent && !r.remindAt.isAfter(now)).toList()) {
        final linked = taskById(rem.taskId);
        try {
          await sb.from('reminders').update({'is_sent': true}).eq('id', rem.id);
        } catch (_) {}
        rem.isSent = true;
        await dispatchNotification(
          type: 'reminder',
          title: linked != null ? 'Reminder: ${linked.title}' : (rem.label.isEmpty ? 'Task reminder' : rem.label),
          body: rem.label.isEmpty ? 'Scheduled task reminder' : rem.label,
          actionUrl: linked != null ? '/tasks/${linked.id}' : '/tasks',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> seen = {};
      try {
        seen = Map<String, dynamic>.from(jsonDecode(prefs.getString('taskora_due_notified') ?? '{}') as Map);
      } catch (_) {}
      final todayTag = '${now.year}-${now.month}-${now.day}';
      var dirty = false;
      for (final t in tasks) {
        if (t.isCompleted || t.dueDate == null) continue;
        final diff = t.dueDate!.difference(now);
        final soon = diff.inMinutes <= 60 && diff.inHours >= -24;
        if (soon && seen[t.id] != todayTag) {
          seen[t.id] = todayTag;
          dirty = true;
          await dispatchNotification(
            type: diff.isNegative ? 'warning' : 'reminder',
            title: diff.isNegative ? 'Overdue: ${t.title}' : 'Due soon: ${t.title}',
            body: diff.isNegative ? 'Tap to reschedule or complete' : 'Due within the hour',
            actionUrl: '/tasks/${t.id}',
          );
        }
      }
      if (dirty) await prefs.setString('taskora_due_notified', jsonEncode(seen));
    } catch (e) {
      debugPrint('reminder check failed: $e');
    } finally {
      _checking = false;
    }
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await sb.from('notifications').update({'is_read': true}).eq('id', id);
    } catch (_) {}
    for (final n in notifications.where((n) => n.id == id)) {
      n.isRead = true;
    }
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    if (uid == null) return;
    try {
      await sb.from('notifications').update({'is_read': true}).eq('user_id', uid!).eq('is_read', false);
    } catch (_) {}
    for (final n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  Future<void> deleteNotification(String id) async {
    try {
      await sb.from('notifications').delete().eq('id', id);
    } catch (_) {}
    notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  Future<void> clearAllNotifications() async {
    if (uid == null) return;
    try {
      await sb.from('notifications').delete().eq('user_id', uid!);
    } catch (_) {}
    notifications.clear();
    notifyListeners();
  }

  Future<bool> enableMobileNotifications() async {
    final ok = await NotifyService.requestPermission();
    await updateUserPreferences({'notify_push': ok});
    if (ok) {
      Sfx.play('notify');
      showToast('Mobile notifications enabled', tone: 'ok');
    } else {
      showToast('Notification permission denied in system settings', tone: 'er');
    }
    return ok;
  }

  Future<void> sendTestNotification() => dispatchNotification(type: 'reminder', title: 'Taskora reminder test', body: 'Task & reminder notifications are active!', actionUrl: '/notifications');

  Future<void> updateUserPreferences(JsonMap patch) async {
    if (uid == null) return;
    userPreferences = {...?userPreferences, ...patch};
    notifyListeners();
    final row = await sb.from('user_preferences').upsert({'user_id': uid, ...patch}, onConflict: 'user_id').select().single();
    userPreferences = row;
    notifyListeners();
  }

  // ---------------------------------------------------------------- collaboration
  Future<(String?, bool)> inviteTeammate(String email, String role, {List<String> projectIds = const []}) async {
    if (uid == null || wsId == null) return ('Not ready', false);
    final cleanEmail = email.trim().toLowerCase();
    final invToken = 'inv-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    final noExpiryIso = DateTime.now().toUtc().add(const Duration(days: 36500)).toIso8601String();
    try {
      JsonMap row;
      try {
        row = await sb.from('workspace_invitations').insert({
          'workspace_id': wsId,
          'email': cleanEmail,
          'role': role,
          'invited_by': uid,
          'status': 'pending',
          'token': invToken,
          'expires_at': noExpiryIso,
          if (projectIds.isNotEmpty) 'project_ids': projectIds,
        }).select().single();
      } catch (_) {
        row = await sb.from('workspace_invitations').insert({
          'workspace_id': wsId,
          'email': cleanEmail,
          'role': role,
          'invited_by': uid,
          'status': 'pending',
          'token': invToken,
          'expires_at': noExpiryIso,
        }).select().single();
      }
      invitations.insert(0, row);

      // Check if the invited email already belongs to a Taskora user.
      var foundOnTaskora = false;
      try {
        final target = await sb.from('profiles').select('id, full_name, email').ilike('email', cleanEmail).maybeSingle();
        final targetUid = target?['id']?.toString();
        if (targetUid != null && targetUid.isNotEmpty) {
          foundOnTaskora = true;
          try {
            await sb.from('workspace_members').upsert({
              'workspace_id': wsId,
              'user_id': targetUid,
              'role': role,
            });
          } catch (_) {}
          final wsName = activeWorkspace?['name']?.toString() ?? 'a workspace';
          final scope = projectIds.isEmpty ? 'full workspace access' : '${projectIds.length} selected project${projectIds.length == 1 ? '' : 's'}';
          await sb.from('notifications').insert({
            'user_id': targetUid,
            'workspace_id': wsId,
            'type': 'invite',
            'title': 'Workspace Invitation',
            'body': '${fullName ?? 'A teammate'} invited you to "$wsName" ($role · $scope).',
            'action_url': '/workspace',
          });
        }
      } catch (e) {
        debugPrint('target lookup/notify failed: $e');
      }

      notifyListeners();
      return (null, foundOnTaskora);
    } catch (e) {
      return (e.toString(), false);
    }
  }

  Future<String?> inviteMember(String email, String role) async {
    final (err, _) = await inviteTeammate(email, role);
    return err;
  }

  Future<String?> acceptInvitation(JsonMap inv) async {
    if (uid == null) return 'Not signed in';
    final token = inv['token']?.toString() ?? '';
    final targetWs = inv['workspace_id']?.toString();
    if (token.isNotEmpty) {
      final (data, err) = await invokeFn('account-manage', {'action': 'accept_invite', 'token': token});
      if (err == null) {
        myPendingInvitations.removeWhere((x) => x['id'] == inv['id']);
        activeWorkspaceId = data?['joinedWorkspaceId']?.toString() ?? targetWs;
        await refreshAll();
        return null;
      }
      // If invitation token lookup failed, check if workspace has a shareable link we can join via account-manage
      if (targetWs != null && targetWs.isNotEmpty) {
        try {
          final wsRow = await sb.from('workspaces').select('id, shareable_token, shareable_link_enabled').eq('id', targetWs).maybeSingle();
          final sToken = wsRow?['shareable_token']?.toString() ?? '';
          if (wsRow?['shareable_link_enabled'] == true && sToken.isNotEmpty) {
            final (jData, jErr) = await invokeFn('account-manage', {
              'action': 'join_share_link',
              'workspaceId': targetWs,
              'token': sToken,
            });
            if (jErr == null) {
              myPendingInvitations.removeWhere((x) => x['id'] == inv['id']);
              activeWorkspaceId = jData?['joinedWorkspaceId']?.toString() ?? targetWs;
              await refreshAll();
              return null;
            }
          }
        } catch (_) {}
      }
      return err;
    }
    return 'Invitation token missing. Ask the workspace owner to send a new invite.';
  }

  Future<void> declineInvitation(String id) async {
    try {
      await sb.from('workspace_invitations').update({'status': 'declined'}).eq('id', id);
    } catch (_) {}
    myPendingInvitations.removeWhere((x) => x['id'] == id);
    notifyListeners();
  }

  Future<String?> joinWorkspaceByToken(String rawInput, {String? workspaceIdHint}) async {
    if (uid == null) return 'Please sign in first to join a workspace.';
    var token = rawInput.trim();
    var targetWsId = workspaceIdHint?.trim() ?? '';
    if (token.isEmpty && targetWsId.isEmpty) return 'Enter a workspace link or code';

    final parsed = Uri.tryParse(token);
    if (parsed != null && (parsed.queryParameters.containsKey('join') || parsed.queryParameters.containsKey('token'))) {
      final qJoin = parsed.queryParameters['join']?.trim() ?? '';
      final qToken = parsed.queryParameters['token']?.trim() ?? '';
      if (qToken.isNotEmpty) {
        targetWsId = qJoin;
        token = qToken;
      } else if (qJoin.isNotEmpty) {
        token = qJoin;
      }
    }

    try {
      if (targetWsId.isEmpty) {
        final ws = await sb.from('workspaces').select('id').eq('shareable_token', token).eq('shareable_link_enabled', true).maybeSingle();
        if (ws == null) return 'Invite link is invalid or disabled by the workspace owner.';
        targetWsId = ws['id']?.toString() ?? '';
      }
      if (targetWsId.isEmpty) return 'Invite link is invalid or disabled by the workspace owner.';

      final (data, err) = await invokeFn('account-manage', {
        'action': 'join_share_link',
        'workspaceId': targetWsId,
        'token': token,
      });
      if (err != null) return err;
      activeWorkspaceId = data?['joinedWorkspaceId']?.toString() ?? targetWsId;
      await refreshAll();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> revokeInvitation(String id) async {
    final row = await sb.from('workspace_invitations').update({'status': 'revoked'}).eq('id', id).select().single();
    final i = invitations.indexWhere((x) => x['id'] == id);
    if (i >= 0) invitations[i] = row;
    notifyListeners();
  }

  Future<void> deleteInvitation(String id) async {
    try {
      await sb.from('workspace_invitations').delete().eq('id', id);
    } catch (_) {}
    invitations.removeWhere((x) => x['id'] == id);
    notifyListeners();
  }

  Future<int> clearRevokedInvitations() async {
    final targets = invitations.where((x) {
      final s = x['status']?.toString() ?? '';
      return s == 'revoked' || s == 'declined';
    }).toList();
    for (final t in targets) {
      try {
        await sb.from('workspace_invitations').delete().eq('id', t['id']);
      } catch (_) {}
    }
    invitations.removeWhere((x) {
      final s = x['status']?.toString() ?? '';
      return s == 'revoked' || s == 'declined';
    });
    notifyListeners();
    return targets.length;
  }

  Future<void> toggleShareLink(bool enabled) async {
    if (wsId == null) return;
    final currentToken = activeWorkspace?['shareable_token']?.toString();
    final patch = <String, dynamic>{'shareable_link_enabled': enabled};
    if (enabled && (currentToken == null || currentToken.isEmpty)) {
      patch['shareable_token'] = 'ws-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    }
    final row = await sb.from('workspaces').update(patch).eq('id', wsId!).select().single();
    final i = workspaces.indexWhere((w) => w['id'] == wsId);
    if (i >= 0) workspaces[i] = row;
    notifyListeners();
  }

  Future<void> toggleIntegration(String key, String name, String category, {JsonMap? config, bool? connect}) async {
    if (uid == null || wsId == null) return;
    final existing = integrations.where((i) => i['provider_key'] == key).firstOrNull;
    final next = connect == null
        ? (existing?['status'] == 'connected' ? 'disconnected' : 'connected')
        : (connect ? 'connected' : 'disconnected');
    final row = await sb.from('integrations').upsert({
      'workspace_id': wsId,
      'owner_id': uid,
      'provider_key': key,
      'display_name': name,
      'category': category,
      'status': next,
      'config': config ?? existing?['config'] ?? {},
      'connected_at': next == 'connected' ? DateTime.now().toUtc().toIso8601String() : null,
    }, onConflict: 'workspace_id,provider_key').select().single();
    integrations.removeWhere((i) => i['provider_key'] == key);
    integrations.add(row);
    _ghCacheKey = null;
    notifyListeners();
  }

  String? _ghCacheKey;
  DateTime? _ghCacheAt;
  String _ghCacheVal = '';

  static String normalizeGitHubRepo(String raw) {
    var s = raw.trim();
    for (final prefix in ['https://github.com/', 'http://github.com/', 'github.com/']) {
      if (s.toLowerCase().startsWith(prefix)) {
        s = s.substring(prefix.length);
        break;
      }
    }
    s = s.replaceAll(RegExp(r'\.git$', caseSensitive: false), '').replaceAll(RegExp(r'/+$'), '');
    final parts = s.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0]}/${parts[1]}';
    return s;
  }

  Future<String> fetchConnectedGitHubSummary() async {
    final gh = integrations.where((i) => i['provider_key'] == 'github' && i['status'] == 'connected').firstOrNull;
    if (gh == null) return '';
    final cfg = gh['config'] is Map ? Map<String, dynamic>.from(gh['config'] as Map) : <String, dynamic>{};
    final rawEp = asStr(cfg['endpoint']);
    final token = asStr(cfg['token']);
    if (rawEp.isEmpty) return 'GitHub is connected, but no repository (owner/repo) is set.';
    final repo = normalizeGitHubRepo(rawEp);
    if (!repo.contains('/')) {
      return 'GitHub is configured with "$repo", which is missing the owner prefix. Update it in Integrations to "owner/repo" (e.g. username/$repo) to enable live GitHub API access.';
    }
    final cacheKey = '$repo|${token.isNotEmpty}';
    if (_ghCacheKey == cacheKey && _ghCacheAt != null && DateTime.now().difference(_ghCacheAt!).inSeconds < 60 && _ghCacheVal.isNotEmpty) {
      return _ghCacheVal;
    }
    final headers = <String, String>{
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'Taskora-App',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    try {
      final res = await http.get(Uri.parse('https://api.github.com/repos/$repo'), headers: headers).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) {
        return 'GitHub repo "$repo" returned HTTP ${res.statusCode} (${token.isEmpty ? 'no PAT token configured — add a GitHub Personal Access Token for private repos' : 'check PAT permissions or repo name'}).';
      }
      final info = jsonDecode(res.body) as Map<String, dynamic>;
      final buf = StringBuffer();
      buf.writeln('GitHub Repo: ${info['full_name']} (${info['private'] == true ? 'private' : 'public'}, default branch: ${info['default_branch']}, open issues: ${info['open_issues_count']})');
      final desc = asStr(info['description']);
      if (desc.isNotEmpty) buf.writeln('Repo Description: $desc');
      final issRes = await http.get(Uri.parse('https://api.github.com/repos/$repo/issues?state=open&per_page=5'), headers: headers).timeout(const Duration(seconds: 5));
      if (issRes.statusCode == 200) {
        final list = jsonDecode(issRes.body) as List;
        if (list.isNotEmpty) {
          buf.writeln('Recent Open Issues/PRs:');
          for (final item in list.take(5)) {
            if (item is Map) buf.writeln('- #${item['number']} ${item['title']}');
          }
        }
      }
      _ghCacheKey = cacheKey;
      _ghCacheAt = DateTime.now();
      _ghCacheVal = buf.toString().trim();
      return _ghCacheVal;
    } catch (e) {
      return 'GitHub repo "$repo" configured (live fetch unavailable: $e).';
    }
  }

  // ---------------------------------------------------------------- AI
  Future<void> updateAIPreferences(JsonMap patch) async {
    if (uid == null) return;
    aiPreferences = {...?aiPreferences, ...patch};
    notifyListeners();
    try {
      aiPreferences = await sb.from('ai_preferences').upsert({'user_id': uid, ...patch}, onConflict: 'user_id').select().single();
    } catch (e) {
      showToast('Could not save AI preferences', tone: 'er');
    }
    notifyListeners();
  }

  Future<void> updateAIPermissions(JsonMap patch) async {
    if (uid == null) return;
    aiPermissions = {...?aiPermissions, ...patch};
    notifyListeners();
    try {
      aiPermissions = await sb.from('ai_permissions').upsert({'user_id': uid, ...patch}, onConflict: 'user_id').select().single();
    } catch (e) {
      showToast('Could not save AI permissions', tone: 'er');
    }
    notifyListeners();
  }

  /// Calls a Supabase Edge Function. Enforces Free plan daily AI cap unless Pro.
  Future<(JsonMap?, String?)> invokeFn(String name, JsonMap body) async {
    if (name == 'ai-gateway' && !isPro) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final now = DateTime.now();
        final dayKey = '${now.year}-${now.month}-${now.day}';
        final storedDay = prefs.getString('ai_usage_day');
        final count = storedDay == dayKey ? (prefs.getInt('ai_usage_count') ?? 0) : 0;
        if (count >= freeMaxAiDaily) {
          return (null, 'Free plan limit ($freeMaxAiDaily AI requests/day) reached. Upgrade to Pro for unlimited AI.');
        }
        await prefs.setString('ai_usage_day', dayKey);
        await prefs.setInt('ai_usage_count', count + 1);
      } catch (_) {}
    }
    try {
      final res = await sb.functions.invoke(name, body: body);
      final d = res.data;
      if (d is Map) {
        final m = Map<String, dynamic>.from(d);
        if (name == 'ai-gateway' && (m['reply']?.toString().isEmpty ?? true) && (m['tasks'] == null) && (m['subtasks'] == null)) {
          return await _directFreeAiFallback(body);
        }
        return (m, null);
      }
      if (d is String && d.isNotEmpty) {
        try {
          final j = jsonDecode(d);
          if (j is Map) return (Map<String, dynamic>.from(j), null);
        } catch (_) {}
      }
      if (name == 'ai-gateway') return await _directFreeAiFallback(body);
      return (<String, dynamic>{}, null);
    } on FunctionException catch (e) {
      if (name == 'ai-gateway') {
        final fb = await _directFreeAiFallback(body);
        if (fb.$1 != null) return fb;
      }
      var msg = e.reasonPhrase ?? 'Function error (${e.status})';
      final det = e.details;
      if (det is Map) {
        msg = (det['message'] ?? det['error'] ?? msg).toString();
      } else if (det is String && det.isNotEmpty) {
        msg = det;
      }
      return (null, msg);
    } catch (e) {
      if (name == 'ai-gateway') {
        final fb = await _directFreeAiFallback(body);
        if (fb.$1 != null) return fb;
      }
      return (null, e.toString());
    }
  }

  Future<void> _loadLocalAiState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      localConnectedProviders.clear();
      localProviderModels.clear();
      for (final prov in aiProviders) {
        final pid = prov['id']?.toString() ?? '';
        if (pid.isEmpty) continue;
        final k = prefs.getString('taskora_ai_key_$pid') ?? '';
        if (k.isNotEmpty) {
          localConnectedProviders.add(pid);
          final m = prefs.getString('taskora_ai_model_$pid') ?? '';
          if (m.isNotEmpty) localProviderModels[pid] = m;
        }
      }
      _localActiveProviderId = prefs.getString('taskora_active_ai_provider');
    } catch (_) {}
  }

  bool isProviderConnected(String providerId) {
    final conn = aiConnections.where((c) => c['provider_id'] == providerId).firstOrNull;
    return (conn?['status'] == 'connected') || localConnectedProviders.contains(providerId);
  }

  String providerModel(String providerId, [String fallback = '']) {
    final conn = aiConnections.where((c) => c['provider_id'] == providerId).firstOrNull;
    final remote = conn?['selected_model_slug']?.toString() ?? '';
    if (remote.isNotEmpty) return remote;
    final local = localProviderModels[providerId] ?? '';
    if (local.isNotEmpty) return local;
    return fallback;
  }

  Future<void> saveLocalAiKey(String providerId, String apiKey, {String? model, String? baseUrl}) async {
    final prefs = await SharedPreferences.getInstance();
    if (apiKey.trim().isNotEmpty && !apiKey.contains('••••')) {
      await prefs.setString('taskora_ai_key_$providerId', apiKey.trim());
      localConnectedProviders.add(providerId);
    } else if (providerId == 'taskora_default') {
      localConnectedProviders.add(providerId);
    }
    if (model != null && model.trim().isNotEmpty) {
      await prefs.setString('taskora_ai_model_$providerId', model.trim());
      localProviderModels[providerId] = model.trim();
    }
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      await prefs.setString('taskora_ai_url_$providerId', baseUrl.trim());
    }
    _localActiveProviderId = providerId;
    await prefs.setString('taskora_active_ai_provider', providerId);
    notifyListeners();
  }

  Future<String?> getLocalAiKey(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('taskora_ai_key_$providerId');
  }

  static const Map<String, List<String>> builtInProviderModels = {
    'taskora_default': ['auto-free'],
    'openrouter': [
      'openrouter/free',
      'meta-llama/llama-3.3-70b-instruct:free',
      'google/gemma-3-27b-it:free',
      'deepseek/deepseek-r1:free',
      'qwen/qwen3-32b:free',
    ],
    'gemini': ['gemini-2.5-flash', 'gemini-2.5-flash-lite', 'gemini-2.0-flash'],
    'groq': ['llama-3.3-70b-versatile', 'llama-3.1-8b-instant', 'openai/gpt-oss-120b', 'whisper-large-v3-turbo'],
    'mistral': ['mistral-small-latest', 'open-mistral-nemo', 'codestral-latest'],
    'deepseek': ['deepseek-chat', 'deepseek-reasoner'],
    'openai': ['gpt-4o-mini', 'gpt-4o'],
    'anthropic': ['claude-sonnet-4-20250514', 'claude-3-5-haiku-latest'],
    'custom': ['custom-model'],
  };

  List<String> modelsForProvider(String providerId) {
    final set = <String>{};
    for (final m in aiModels) {
      if (m['provider_id']?.toString() == providerId) {
        final id = m['id']?.toString() ?? '';
        if (id.isNotEmpty) set.add(id);
      }
    }
    for (final id in (builtInProviderModels[providerId] ?? const <String>[])) {
      set.add(id);
    }
    final current = providerModel(providerId);
    if (current.isNotEmpty) set.add(current);
    return set.toList();
  }

  Future<void> selectProviderAndModel(String providerId, String modelSlug) async {
    final prefs = await SharedPreferences.getInstance();
    if (modelSlug.trim().isNotEmpty) {
      await prefs.setString('taskora_ai_model_$providerId', modelSlug.trim());
      localProviderModels[providerId] = modelSlug.trim();
    }
    _localActiveProviderId = providerId;
    await prefs.setString('taskora_active_ai_provider', providerId);
    await updateAIPreferences({'default_provider_id': providerId, 'default_model_slug': modelSlug.trim()});
    notifyListeners();
  }

  Future<(bool, String)> testDirectAiProvider({required String providerId, String? apiKey, String? modelSlug, String? baseUrl}) async {
    final prefs = await SharedPreferences.getInstance();
    var targetProv = providerId;
    var key = (apiKey != null && apiKey.trim().isNotEmpty && !apiKey.contains('••••'))
        ? apiKey.trim()
        : (prefs.getString('taskora_ai_key_$providerId') ?? '');
    if (targetProv == 'taskora_default') {
      final resolved = _resolveClientProvider(prefs, preferredId: targetProv, preferredModel: modelSlug);
      targetProv = resolved.$1;
      key = resolved.$2;
    }
    final rawModel = (modelSlug != null && modelSlug.trim().isNotEmpty)
        ? modelSlug.trim()
        : (prefs.getString('taskora_ai_model_$targetProv') ?? _defaultFreeModel(targetProv));
    final model = _sanitizeModelForProvider(targetProv, rawModel);
    final url = (baseUrl != null && baseUrl.trim().isNotEmpty) ? baseUrl.trim() : (prefs.getString('taskora_ai_url_$targetProv') ?? '');
    try {
      final text = await _callFreeLlm(providerId: targetProv, apiKey: key, model: model, baseUrl: url, prompt: 'Reply with: Taskora AI connection OK');
      if (text != null && text.isNotEmpty) return (true, '$targetProv ($model): $text');
      return (false, 'Empty response from $targetProv');
    } catch (e) {
      return (false, e.toString());
    }
  }

  String _defaultFreeModel(String providerId) {
    switch (providerId.toLowerCase()) {
      case 'openrouter':
        return 'openrouter/free';
      case 'groq':
        return 'llama-3.3-70b-versatile';
      case 'gemini':
        return 'gemini-2.5-flash';
      case 'mistral':
        return 'mistral-small-latest';
      case 'deepseek':
        return 'deepseek-chat';
      case 'openai':
        return 'gpt-4o-mini';
      case 'anthropic':
        return 'claude-sonnet-4-20250514';
      default:
        return 'openai';
    }
  }

  String _sanitizeModelForProvider(String providerId, String? candidate, {bool forText = true}) {
    final m = (candidate ?? '').trim();
    if (m.isEmpty || m == 'auto-free' || (forText && m.contains('whisper'))) {
      return _defaultFreeModel(providerId);
    }
    return m;
  }

  (String, String, String, String) _resolveClientProvider(
    SharedPreferences prefs, {
    String? preferredId,
    String? preferredModel,
    bool forVoice = false,
  }) {
    final req = (preferredId ?? activeProviderId).trim();
    final priority = forVoice
        ? [req, 'groq', 'gemini', 'openrouter', 'mistral', 'deepseek', 'openai', 'anthropic', 'custom']
        : (req == 'taskora_default' || req.isEmpty)
            ? ['openrouter', 'gemini', 'groq', 'mistral', 'deepseek', 'openai', 'anthropic', 'custom']
            : [req, 'openrouter', 'gemini', 'groq', 'mistral', 'deepseek', 'openai', 'anthropic', 'custom'];

    for (final pid in priority) {
      if (pid.isEmpty || pid == 'taskora_default') continue;
      final k = prefs.getString('taskora_ai_key_$pid') ?? '';
      if (k.isNotEmpty) {
        final rawM = (pid == req && preferredModel != null && preferredModel.trim().isNotEmpty)
            ? preferredModel.trim()
            : (prefs.getString('taskora_ai_model_$pid') ?? '');
        final m = _sanitizeModelForProvider(pid, rawM, forText: true);
        final u = prefs.getString('taskora_ai_url_$pid') ?? '';
        return (pid, k, m, u);
      }
    }
    return ('pollinations_free', '', 'openai', '');
  }

  Future<(JsonMap?, String?)> _directFreeAiFallback(JsonMap body) async {
    final mode = body['mode']?.toString() ?? 'chat';
    final provId = body['providerId']?.toString() ?? activeProviderId;
    final prefs = await SharedPreferences.getInstance();
    final (effectiveProv, key, model, baseUrl) = _resolveClientProvider(
      prefs,
      preferredId: provId,
      preferredModel: body['modelSlug']?.toString(),
      forVoice: mode == 'extract',
    );

    final wsSummary = 'Projects: ${projects.length}, Open tasks: ${tasks.where((t) => !t.isCompleted).length}';
    try {
      if (mode == 'extract') {
        final rawText = body['text']?.toString() ?? '';
        final prompt = 'Extract actionable tasks from this note as a JSON array of objects with keys: title, priority (low|medium|high|urgent), estimated_minutes (int). Return ONLY valid JSON array.\nNote:\n$rawText';
        final out = await _callFreeLlm(providerId: effectiveProv, apiKey: key, model: model, baseUrl: baseUrl, prompt: prompt);
        if (out != null) {
          final parsed = _extractJsonList(out);
          if (parsed.isNotEmpty) return ({'tasks': parsed, 'providerUsed': effectiveProv}, null);
        }
        return (null, 'Using local smart extractor');
      }
      if (mode == 'suggest_subtasks') {
        final title = body['title']?.toString() ?? '';
        final prompt = 'Break down this task into 3 to 5 concise subtasks. Return ONLY a JSON array of strings.\nTask: $title';
        final out = await _callFreeLlm(providerId: effectiveProv, apiKey: key, model: model, baseUrl: baseUrl, prompt: prompt);
        if (out != null) {
          final start = out.indexOf('[');
          final end = out.lastIndexOf(']');
          if (start >= 0 && end > start) {
            final arr = jsonDecode(out.substring(start, end + 1)) as List;
            return ({'subtasks': arr.map((e) => e.toString()).toList()}, null);
          }
        }
        return (null, 'Could not generate subtasks');
      }
      final msg = body['message']?.toString() ?? 'Help me organize my day.';
      final appContext = body['appContext']?.toString() ?? wsSummary;
      final hist = (body['history'] is List)
          ? (body['history'] as List).whereType<Map>().map((m) => '${m['role']}: ${m['content']}').join('\n')
          : '';
      final prompt = '''
You are Taskora AI Assistant. You have full visibility into the user's workspace, tasks, projects, notes, calendar, focus sessions, and Business Plus operations.
Workspace Details:
$appContext

Recent Chat History:
$hist

User: $msg
Give a concise, accurate, actionable answer based on the actual tasks and workspace details above.
''';
      final reply = await _callFreeLlm(providerId: effectiveProv, apiKey: key, model: model, baseUrl: baseUrl, prompt: prompt);
      if (reply != null && reply.isNotEmpty) {
        return ({'reply': reply, 'contextSummary': '$wsSummary · via $effectiveProv'}, null);
      }
      return (null, 'AI provider returned empty response');
    } catch (e) {
      return (null, e.toString());
    }
  }

  Future<void> renameConversation(String convId, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    try {
      await sb.from('ai_conversations').update({'title': clean}).eq('id', convId);
    } catch (_) {}
    final idx = aiConversations.indexWhere((c) => c['id'].toString() == convId);
    if (idx >= 0) aiConversations[idx] = {...aiConversations[idx], 'title': clean};
    notifyListeners();
  }

  Future<void> deleteConversation(String convId) async {
    try {
      await sb.from('ai_messages').delete().eq('conversation_id', convId);
    } catch (_) {}
    try {
      await sb.from('ai_conversations').delete().eq('id', convId);
    } catch (_) {}
    aiConversations.removeWhere((c) => c['id'].toString() == convId);
    notifyListeners();
  }

  Future<String> generateChatTitle(String message) async {
    final clean = message.trim();
    if (clean.isEmpty) return 'New Chat';
    try {
      final prefs = await SharedPreferences.getInstance();
      final (effectiveProv, key, model, baseUrl) = _resolveClientProvider(prefs);
      final title = await _callFreeLlm(
        providerId: effectiveProv,
        apiKey: key,
        model: model,
        baseUrl: baseUrl,
        prompt: 'Generate a short 3 to 5 word title (no quotes, no punctuation) for this chat message:\n$clean',
      );
      if (title != null && title.trim().isNotEmpty && title.trim().length <= 48) {
        return title.replaceAll('"', '').trim();
      }
    } catch (_) {}
    final words = clean.split(RegExp(r'\s+')).take(5).join(' ');
    return words.length > 36 ? '${words.substring(0, 36)}…' : words;
  }

  List<Map<String, dynamic>> _extractJsonList(String raw) {
    try {
      final start = raw.indexOf('[');
      final end = raw.lastIndexOf(']');
      if (start < 0 || end <= start) return [];
      final decoded = jsonDecode(raw.substring(start, end + 1));
      if (decoded is List) {
        return decoded.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<String?> _callOpenAICompat({
    required String label,
    required String url,
    required String apiKey,
    required String model,
    required String prompt,
    Map<String, String> extraHeaders = const {},
  }) async {
    final res = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
        ...extraHeaders,
      },
      body: jsonEncode({
        'model': model,
        'messages': [{'role': 'user', 'content': prompt}],
      }),
    ).timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final j = jsonDecode(res.body) as Map;
      return j['choices']?[0]?['message']?['content']?.toString().trim();
    }
    throw Exception('$label ${res.statusCode}: ${res.body}');
  }

  Future<String?> _callFreeLlm({required String providerId, required String apiKey, required String model, String? baseUrl, required String prompt}) async {
    final id = providerId.toLowerCase();
    final key = apiKey.trim();
    final chosenModel = _sanitizeModelForProvider(id, model);

    if (id.contains('openrouter') && key.isNotEmpty) {
      try {
        return await _callOpenAICompat(
          label: 'OpenRouter',
          url: (baseUrl != null && baseUrl.isNotEmpty) ? '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions' : 'https://openrouter.ai/api/v1/chat/completions',
          apiKey: key,
          model: chosenModel,
          prompt: prompt,
          extraHeaders: {'HTTP-Referer': 'https://taskora.app', 'X-Title': 'Taskora'},
        );
      } catch (e) {
        if (chosenModel != 'meta-llama/llama-3.3-70b-instruct:free') {
          return await _callOpenAICompat(
            label: 'OpenRouter',
            url: 'https://openrouter.ai/api/v1/chat/completions',
            apiKey: key,
            model: 'meta-llama/llama-3.3-70b-instruct:free',
            prompt: prompt,
            extraHeaders: {'HTTP-Referer': 'https://taskora.app', 'X-Title': 'Taskora'},
          );
        }
        rethrow;
      }
    }
    if (id.contains('groq') && key.isNotEmpty) {
      try {
        return await _callOpenAICompat(
          label: 'Groq',
          url: 'https://api.groq.com/openai/v1/chat/completions',
          apiKey: key,
          model: chosenModel,
          prompt: prompt,
        );
      } catch (e) {
        if (chosenModel != 'llama-3.3-70b-versatile') {
          return await _callOpenAICompat(
            label: 'Groq',
            url: 'https://api.groq.com/openai/v1/chat/completions',
            apiKey: key,
            model: 'llama-3.3-70b-versatile',
            prompt: prompt,
          );
        }
        rethrow;
      }
    }
    if (id.contains('gemini') && key.isNotEmpty) {
      Future<String?> callGem(String gm) async {
        final res = await http.post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/${Uri.encodeComponent(gm)}:generateContent?key=${Uri.encodeComponent(key)}'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [{'parts': [{'text': prompt}]}],
          }),
        ).timeout(const Duration(seconds: 25));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final j = jsonDecode(res.body) as Map;
          return j['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim();
        }
        throw Exception('Gemini ${res.statusCode}: ${res.body}');
      }
      try {
        return await callGem(chosenModel);
      } catch (e) {
        if (chosenModel != 'gemini-2.0-flash') return await callGem('gemini-2.0-flash');
        rethrow;
      }
    }
    if (id.contains('mistral') && key.isNotEmpty) {
      return await _callOpenAICompat(
        label: 'Mistral',
        url: 'https://api.mistral.ai/v1/chat/completions',
        apiKey: key,
        model: chosenModel,
        prompt: prompt,
      );
    }
    if (id.contains('deepseek') && key.isNotEmpty) {
      return await _callOpenAICompat(
        label: 'DeepSeek',
        url: 'https://api.deepseek.com/v1/chat/completions',
        apiKey: key,
        model: chosenModel,
        prompt: prompt,
      );
    }
    if (id.contains('openai') && key.isNotEmpty) {
      return await _callOpenAICompat(
        label: 'OpenAI',
        url: 'https://api.openai.com/v1/chat/completions',
        apiKey: key,
        model: chosenModel,
        prompt: prompt,
      );
    }
    if (id.contains('anthropic') && key.isNotEmpty) {
      final res = await http.post(
        Uri.parse('https://api.anthropic.com/v1/messages'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': chosenModel,
          'max_tokens': 2048,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      ).timeout(const Duration(seconds: 25));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final j = jsonDecode(res.body) as Map;
        final content = j['content'];
        if (content is List && content.isNotEmpty) {
          return content.map((c) => c is Map ? (c['text']?.toString() ?? '') : '').join().trim();
        }
      }
      throw Exception('Anthropic ${res.statusCode}: ${res.body}');
    }
    if (id.contains('custom') && key.isNotEmpty && baseUrl != null && baseUrl.trim().isNotEmpty) {
      final b = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final u = b.endsWith('/chat/completions') ? b : '$b/chat/completions';
      return await _callOpenAICompat(
        label: 'Custom',
        url: u,
        apiKey: key,
        model: chosenModel,
        prompt: prompt,
      );
    }
    // Keyless Free Fallback: Pollinations Text API
    final res = await http.post(
      Uri.parse('https://text.pollinations.ai/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'messages': [{'role': 'user', 'content': prompt}],
        'model': 'openai',
      }),
    ).timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.body.trim();
    }
    throw Exception('Free AI ${res.statusCode}');
  }

  Future<AiCapture?> createAICapture({required String captureType, required String rawText, required String status, required List<TaskDraft> drafts, required String providerId}) async {
    if (uid == null || wsId == null) throw Exception('Workspace not ready yet');
    final row = await sb.from('ai_inbox_captures').insert({
      'workspace_id': wsId,
      'owner_id': uid,
      'capture_type': captureType,
      'raw_text': rawText,
      'status': status,
      'extracted_items': drafts.map((d) => d.toJson()).toList(),
      'provider_id': providerId,
    }).select().single();
    final c = AiCapture.fromJson(row);
    aiCaptures.insert(0, c);
    notifyListeners();
    return c;
  }

  Future<void> updateAICapture(String id, JsonMap patch) async {
    final row = await sb.from('ai_inbox_captures').update(patch).eq('id', id).select().single();
    final i = aiCaptures.indexWhere((c) => c.id == id);
    if (i >= 0) aiCaptures[i] = AiCapture.fromJson(row);
    notifyListeners();
  }

  Future<(String, List<Map<String, dynamic>>)> askAgentForActions(String userPrompt, {String opsContext = ''}) async {
    final prefs = await SharedPreferences.getInstance();
    final (effectiveProv, key, model, baseUrl) = _resolveClientProvider(prefs, forVoice: true);

    final openTasks = tasks.where((t) => !t.isCompleted).take(20).map((t) => '- "${t.title}" (priority:${t.priority}, id:${t.id})').join('\n');
    final projList = projects.take(15).map((p) => '- "${p.name}" (id:${p.id})').join('\n');

    final systemPrompt = '''
You are Taskora Voice & Business Ops Agent. You manage the user's tasks, projects, notes, and Business Plus ops.
When the user gives long or messy details, distill them into PRECISE, concise, actionable tasks with clear titles, priorities (low|medium|high|urgent), estimated_minutes, optional project_name, and optional subtasks (list of strings).
Return ONLY valid JSON with this exact shape:
{
  "reply": "Short spoken-friendly executive summary of what you did.",
  "actions": [
    {"type": "create_task", "title": "...", "description": "...", "priority": "high", "estimated_minutes": 30, "due_days_from_now": 0, "project_name": "...", "subtasks": ["..."]},
    {"type": "complete_task", "title_match": "..."},
    {"type": "create_project", "name": "...", "description": "..."},
    {"type": "save_note", "title": "...", "content": "..."},
    {"type": "add_lead", "name": "...", "company": "...", "value": 1000, "next_action": "..."},
    {"type": "add_bug", "title": "...", "severity": "high", "area": "..."},
    {"type": "add_invoice", "client_name": "...", "project": "...", "amount": 500},
    {"type": "add_goal", "title": "...", "target": 100, "unit": ""}
  ]
}
Workspace Projects:
$projList
Open Tasks:
$openTasks
$opsContext
User Request:
$userPrompt
''';

    try {
      final raw = await _callFreeLlm(providerId: effectiveProv, apiKey: key, model: model, baseUrl: baseUrl, prompt: systemPrompt);
      if (raw != null && raw.isNotEmpty) {
        final s = raw.indexOf('{');
        final e = raw.lastIndexOf('}');
        if (s >= 0 && e > s) {
          final parsed = jsonDecode(raw.substring(s, e + 1));
          if (parsed is Map) {
            final reply = parsed['reply']?.toString().trim() ?? 'Done.';
            final acts = (parsed['actions'] is List)
                ? (parsed['actions'] as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
                : <Map<String, dynamic>>[];
            return (reply, acts);
          }
        }
        return (raw, <Map<String, dynamic>>[]);
      }
    } catch (_) {}

    // Reliable local fallback if offline or LLM returns non-JSON
    final drafts = parseCaptureLocally(userPrompt);
    if (drafts.isNotEmpty) {
      return (
        'Created ${drafts.length} precise task${drafts.length == 1 ? '' : 's'} from your request.',
        [
          for (final d in drafts)
            {
              'type': 'create_task',
              'title': d.title,
              'priority': d.priority,
              'estimated_minutes': 30,
            }
        ],
      );
    }
    return ('Captured your note.', [{'type': 'save_note', 'title': 'Agent Note', 'content': userPrompt}]);
  }

  String get activeProviderId {
    final remote = aiPreferences?['default_provider_id']?.toString();
    if (remote != null && remote.isNotEmpty && remote != 'taskora_default') return remote;
    if (_localActiveProviderId != null && _localActiveProviderId!.isNotEmpty) return _localActiveProviderId!;
    return remote ?? 'taskora_default';
  }
  String get activeProviderName => aiProviders.where((p) => p['id'] == activeProviderId).firstOrNull?['name']?.toString() ?? 'Taskora AI';

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }
}

String _dateOnly(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String dateOnlyIso(DateTime d) => _dateOnly(d);

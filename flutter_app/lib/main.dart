import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'notify_service.dart';
import 'screens/ai_screens.dart';
import 'screens/auth_screens.dart';
import 'screens/dashboard_screen.dart';
import 'screens/focus_collab_screens.dart';
import 'screens/inbox_notes_files_screens.dart';
import 'screens/ops_screens.dart';
import 'screens/projects_calendar_screens.dart';
import 'screens/settings_screens.dart';
import 'screens/tasks_screens.dart';
import 'state/auth_state.dart';
import 'state/ops_store.dart';
import 'state/theme_state.dart';
import 'state/workspace_state.dart';
import 'widgets/common.dart';
import 'widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  await NotifyService.init();

  final theme = ThemeState();
  await theme.loadLocal();
  final auth = AuthStore(theme);
  await auth.init();

  runApp(TaskoraApp(theme: theme, auth: auth));
}

class TaskoraApp extends StatefulWidget {
  const TaskoraApp({super.key, required this.theme, required this.auth});
  final ThemeState theme;
  final AuthStore auth;

  @override
  State<TaskoraApp> createState() => _TaskoraAppState();
}

class _TaskoraAppState extends State<TaskoraApp> {
  late final WorkspaceStore _workspace = WorkspaceStore();
  late final OpsStore _ops = OpsStore();
  late final GoRouter _router = _buildRouter(widget.auth);

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_syncWorkspace);
    _workspace.addListener(_syncOps);
    _syncWorkspace();
    _syncOps();
  }

  void _syncWorkspace() {
    _workspace.bind(widget.auth.user?.id, widget.auth.displayName, isPro: widget.auth.isPro);
  }

  void _syncOps() {
    _ops.bindWorkspace(_workspace.wsId);
  }

  @override
  void dispose() {
    widget.auth.removeListener(_syncWorkspace);
    _workspace.removeListener(_syncOps);
    _workspace.dispose();
    _ops.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.theme),
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider.value(value: _workspace),
        ChangeNotifierProvider.value(value: _ops),
      ],
      child: Consumer<ThemeState>(
        builder: (_, t, __) => MaterialApp.router(
          title: 'Taskora',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messengerKey,
          theme: buildTheme(t.palette),
          routerConfig: _router,
        ),
      ),
    );
  }
}

GoRouter _buildRouter(AuthStore auth) {
  const publicPaths = {'/welcome', '/sign-in', '/sign-up'};
  return GoRouter(
    initialLocation: auth.user != null ? '/dashboard' : '/welcome',
    refreshListenable: auth,
    redirect: (_, state) {
      if (state.uri.scheme == 'taskora' && state.uri.host == 'workspace') {
        final j = state.uri.queryParameters['join'] ?? '';
        final tok = state.uri.queryParameters['token'] ?? '';
        final q = <String>[
          if (j.isNotEmpty) 'join=${Uri.encodeComponent(j)}',
          if (tok.isNotEmpty) 'token=${Uri.encodeComponent(tok)}',
        ].join('&');
        return '/workspace${q.isEmpty ? '' : '?$q'}';
      }
      if (auth.loading) return null;
      final loggedIn = auth.user != null;
      final path = state.uri.path;
      final isPublic = publicPaths.contains(path) || path == '/';
      if (!loggedIn && !isPublic) return '/welcome';
      if (loggedIn && isPublic) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/sign-in', builder: (_, __) => const SignInScreen()),
      GoRoute(path: '/sign-up', builder: (_, __) => const CreateAccountScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const FirstRunSetupScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => TaskoraShellView(
          currentIndex: navigationShell.currentIndex,
          onSelect: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
          child: navigationShell,
        ),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/tasks', builder: (_, __) => const MyTasksScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/assistant', builder: (_, s) => AssistantScreen(taskId: s.uri.queryParameters['taskId']))]),
          StatefulShellBranch(routes: [GoRoute(path: '/calendar', builder: (_, __) => const CalendarMonthScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/more', builder: (_, __) => const MenuScreen())]),
        ],
      ),

      // AI Inbox
      GoRoute(path: '/inbox', builder: (_, __) => const AiInboxScreen()),
      GoRoute(path: '/inbox/text', builder: (_, __) => const TextCaptureScreen()),
      GoRoute(path: '/inbox/voice', builder: (_, __) => const VoiceCaptureScreen()),
      GoRoute(path: '/inbox/review', builder: (_, __) => const ExtractionReviewScreen()),
      GoRoute(path: '/inbox/review/:id', builder: (_, s) => ExtractionReviewScreen(captureId: s.pathParameters['id'])),

      // Tasks
      GoRoute(path: '/tasks/new', builder: (_, s) => NewTaskScreen(initialProjectId: s.uri.queryParameters['projectId'])),
      GoRoute(path: '/tasks/board', builder: (_, __) => const TaskBoardScreen()),
      GoRoute(path: '/tasks/recurring', builder: (_, __) => const RecurringTemplatesScreen()),
      GoRoute(path: '/tasks/:id', builder: (_, s) => TaskDetailScreen(taskId: s.pathParameters['id']!)),

      // Projects & Timeline
      GoRoute(path: '/projects', builder: (_, __) => const ProjectsScreen()),
      GoRoute(path: '/projects/:id', builder: (_, s) => ProjectOverviewScreen(projectId: s.pathParameters['id']!)),
      GoRoute(path: '/projects/:id/timeline', builder: (_, s) => ProjectTimelineScreen(projectId: s.pathParameters['id'])),
      GoRoute(path: '/timeline', builder: (_, __) => const ProjectTimelineScreen()),

      // Calendar
      GoRoute(path: '/calendar/day', builder: (_, s) => CalendarDayScreen(dateIso: s.uri.queryParameters['date'])),
      GoRoute(path: '/calendar/new', builder: (_, s) => NewEventScreen(dateIso: s.uri.queryParameters['date'])),

      // Notes & Files
      GoRoute(path: '/notes', builder: (_, __) => const NotesScreen()),
      GoRoute(path: '/notes/new', builder: (_, __) => const NoteEditorScreen()),
      GoRoute(path: '/notes/:id', builder: (_, s) => NoteEditorScreen(noteId: s.pathParameters['id'])),
      GoRoute(path: '/files', builder: (_, __) => const FilesScreen()),

      // AI
      GoRoute(path: '/planner', builder: (_, __) => const PlannerScreen()),
      GoRoute(path: '/agent', builder: (_, __) => const VoiceOpsAgentScreen()),
      GoRoute(path: '/ai/providers', builder: (_, __) => const ProviderSelectorScreen()),
      GoRoute(path: '/ai/approve', builder: (_, __) => const ApproveAiActionsScreen()),
      GoRoute(path: '/ai/approve/:id', builder: (_, s) => ApproveAiActionsScreen(requestId: s.pathParameters['id'])),
      GoRoute(path: '/ai/connections', builder: (_, __) => const AiConnectionsScreen()),
      GoRoute(path: '/ai/connect/:providerId', builder: (_, s) => ConnectProviderScreen(providerId: s.pathParameters['providerId']!)),
      GoRoute(path: '/ai/permissions', builder: (_, __) => const AiPermissionsScreen()),

      // Focus & Analytics
      GoRoute(path: '/focus', builder: (_, s) => FocusModeScreen(taskId: s.uri.queryParameters['taskId'])),
      GoRoute(path: '/focus/history', builder: (_, __) => const FocusHistoryScreen()),
      GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsScreen()),

      // Collaboration & Settings
      GoRoute(path: '/workspace', builder: (_, s) => SharedWorkspaceScreen(joinToken: s.uri.queryParameters['join'], tokenParam: s.uri.queryParameters['token'])),
      GoRoute(path: '/activity', builder: (_, __) => const ActivityFeedScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/integrations', builder: (_, __) => const IntegrationsScreen()),
      GoRoute(path: '/appearance', builder: (_, __) => const AppearanceScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(path: '/subscription', builder: (_, __) => const SubscriptionScreen()),
      GoRoute(path: '/wizard', builder: (_, __) => const CustomizationWizardScreen()),
      GoRoute(path: '/packs', builder: (_, state) => IndustryHubScreen(initialPack: state.uri.queryParameters['pack'] ?? 'business')),
      GoRoute(path: '/automations', builder: (_, __) => const AutomationsScreen()),
      GoRoute(path: '/search', builder: (_, __) => const GlobalSearchScreen()),
    ],
  );
}

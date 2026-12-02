import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { ProtectedRoute } from './components/AppShell';
import { AuthProvider } from './context/AuthContext';
import { ThemeProvider } from './context/ThemeContext';
import { ToastProvider } from './context/ToastContext';
import { WorkspaceProvider } from './context/WorkspaceContext';

// Auth & Onboarding
import { WelcomeScreen } from './screens/auth/WelcomeScreen';
import { SignInScreen } from './screens/auth/SignInScreen';
import { CreateAccountScreen } from './screens/auth/CreateAccountScreen';
import { FirstRunSetupScreen } from './screens/auth/FirstRunSetupScreen';

// Dashboard & AI Inbox
import { DashboardScreen } from './screens/dashboard/DashboardScreen';
import { AiInboxScreen } from './screens/inbox/AiInboxScreen';
import { TextCaptureScreen } from './screens/inbox/TextCaptureScreen';
import { VoiceCaptureScreen } from './screens/inbox/VoiceCaptureScreen';
import { ExtractionReviewScreen } from './screens/inbox/ExtractionReviewScreen';

// Tasks
import { MyTasksScreen } from './screens/tasks/MyTasksScreen';
import { TaskDetailScreen } from './screens/tasks/TaskDetailScreen';
import { NewTaskScreen } from './screens/tasks/NewTaskScreen';
import { TaskBoardScreen } from './screens/tasks/TaskBoardScreen';
import { RecurringTemplatesScreen } from './screens/tasks/RecurringTemplatesScreen';

// Projects
import { ProjectsScreen } from './screens/projects/ProjectsScreen';
import { ProjectOverviewScreen } from './screens/projects/ProjectOverviewScreen';
import { ProjectTimelineScreen } from './screens/projects/ProjectTimelineScreen';

// Calendar
import { CalendarMonthScreen } from './screens/calendar/CalendarMonthScreen';
import { CalendarDayScreen } from './screens/calendar/CalendarDayScreen';
import { NewEventScreen } from './screens/calendar/NewEventScreen';

// Notes & Files
import { NotesScreen } from './screens/notes/NotesScreen';
import { NoteEditorScreen } from './screens/notes/NoteEditorScreen';
import { FilesScreen } from './screens/files/FilesScreen';

// AI & Focus & Analytics
import { PlannerScreen } from './screens/ai/PlannerScreen';
import { AssistantScreen } from './screens/ai/AssistantScreen';
import { ProviderSelectorScreen } from './screens/ai/ProviderSelectorScreen';
import { ApproveAiActionsScreen } from './screens/ai/ApproveAiActionsScreen';
import { AiConnectionsScreen } from './screens/ai/AiConnectionsScreen';
import { ConnectProviderScreen } from './screens/ai/ConnectProviderScreen';
import { AiPermissionsScreen } from './screens/ai/AiPermissionsScreen';
import { FocusModeScreen } from './screens/focus/FocusModeScreen';
import { FocusHistoryScreen } from './screens/focus/FocusHistoryScreen';
import { AnalyticsScreen } from './screens/analytics/AnalyticsScreen';

// Collaboration & Settings
import { SharedWorkspaceScreen } from './screens/collaboration/SharedWorkspaceScreen';
import { ActivityFeedScreen } from './screens/collaboration/ActivityFeedScreen';
import { NotificationsScreen } from './screens/collaboration/NotificationsScreen';
import { IntegrationsScreen } from './screens/settings/IntegrationsScreen';
import { MenuScreen } from './screens/settings/MenuScreen';
import { AppearanceScreen } from './screens/settings/AppearanceScreen';
import { SettingsScreen } from './screens/settings/SettingsScreen';
import { ProfileScreen } from './screens/settings/ProfileScreen';
import { PrivacyScreen } from './screens/settings/PrivacyScreen';
import { SubscriptionScreen } from './screens/settings/SubscriptionScreen';

const P: React.FC<{ children: React.ReactNode }> = ({ children }) => <ProtectedRoute>{children}</ProtectedRoute>;

export const AppRoutes: React.FC = () => (
  <Routes>
    {/* Public Auth */}
    <Route path="/welcome" element={<WelcomeScreen />} />
    <Route path="/sign-in" element={<SignInScreen />} />
    <Route path="/sign-up" element={<CreateAccountScreen />} />

    {/* Protected Routes */}
    <Route path="/setup" element={<P><FirstRunSetupScreen /></P>} />
    <Route path="/dashboard" element={<P><DashboardScreen /></P>} />

    {/* AI Inbox */}
    <Route path="/inbox" element={<P><AiInboxScreen /></P>} />
    <Route path="/inbox/text" element={<P><TextCaptureScreen /></P>} />
    <Route path="/inbox/voice" element={<P><VoiceCaptureScreen /></P>} />
    <Route path="/inbox/review" element={<P><ExtractionReviewScreen /></P>} />
    <Route path="/inbox/review/:id" element={<P><ExtractionReviewScreen /></P>} />

    {/* Tasks */}
    <Route path="/tasks" element={<P><MyTasksScreen /></P>} />
    <Route path="/tasks/new" element={<P><NewTaskScreen /></P>} />
    <Route path="/tasks/board" element={<P><TaskBoardScreen /></P>} />
    <Route path="/tasks/recurring" element={<P><RecurringTemplatesScreen /></P>} />
    <Route path="/tasks/:id" element={<P><TaskDetailScreen /></P>} />

    {/* Projects */}
    <Route path="/projects" element={<P><ProjectsScreen /></P>} />
    <Route path="/projects/:id" element={<P><ProjectOverviewScreen /></P>} />
    <Route path="/projects/:id/timeline" element={<P><ProjectTimelineScreen /></P>} />
    <Route path="/timeline" element={<P><ProjectTimelineScreen /></P>} />

    {/* Calendar */}
    <Route path="/calendar" element={<P><CalendarMonthScreen /></P>} />
    <Route path="/calendar/day" element={<P><CalendarDayScreen /></P>} />
    <Route path="/calendar/new" element={<P><NewEventScreen /></P>} />

    {/* Notes & Files */}
    <Route path="/notes" element={<P><NotesScreen /></P>} />
    <Route path="/notes/new" element={<P><NoteEditorScreen /></P>} />
    <Route path="/notes/:id" element={<P><NoteEditorScreen /></P>} />
    <Route path="/files" element={<P><FilesScreen /></P>} />

    {/* AI */}
    <Route path="/planner" element={<P><PlannerScreen /></P>} />
    <Route path="/assistant" element={<P><AssistantScreen /></P>} />
    <Route path="/ai/providers" element={<P><ProviderSelectorScreen /></P>} />
    <Route path="/ai/approve" element={<P><ApproveAiActionsScreen /></P>} />
    <Route path="/ai/approve/:id" element={<P><ApproveAiActionsScreen /></P>} />
    <Route path="/ai/connections" element={<P><AiConnectionsScreen /></P>} />
    <Route path="/ai/connect" element={<P><ConnectProviderScreen /></P>} />
    <Route path="/ai/connect/:providerId" element={<P><ConnectProviderScreen /></P>} />
    <Route path="/ai/permissions" element={<P><AiPermissionsScreen /></P>} />

    {/* Focus & Analytics */}
    <Route path="/focus" element={<P><FocusModeScreen /></P>} />
    <Route path="/focus/history" element={<P><FocusHistoryScreen /></P>} />
    <Route path="/analytics" element={<P><AnalyticsScreen /></P>} />

    {/* Collaboration & Settings */}
    <Route path="/workspace" element={<P><SharedWorkspaceScreen /></P>} />
    <Route path="/activity" element={<P><ActivityFeedScreen /></P>} />
    <Route path="/notifications" element={<P><NotificationsScreen /></P>} />
    <Route path="/integrations" element={<P><IntegrationsScreen /></P>} />
    <Route path="/more" element={<P><MenuScreen /></P>} />
    <Route path="/appearance" element={<P><AppearanceScreen /></P>} />
    <Route path="/settings" element={<P><SettingsScreen /></P>} />
    <Route path="/profile" element={<P><ProfileScreen /></P>} />
    <Route path="/privacy" element={<P><PrivacyScreen /></P>} />
    <Route path="/subscription" element={<P><SubscriptionScreen /></P>} />

    {/* Default */}
    <Route path="/" element={<Navigate to="/welcome" replace />} />
    <Route path="*" element={<Navigate to="/dashboard" replace />} />
  </Routes>
);

export function App() {
  return (
    <BrowserRouter>
      <ToastProvider>
        <ThemeProvider>
          <AuthProvider>
            <WorkspaceProvider>
              <AppRoutes />
            </WorkspaceProvider>
          </AuthProvider>
        </ThemeProvider>
      </ToastProvider>
    </BrowserRouter>
  );
}

export default App;

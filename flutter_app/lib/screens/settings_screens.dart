import 'dart:convert';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../billing_service.dart';
import '../models.dart';
import '../state/auth_state.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/common.dart';
import '../widgets/legal.dart';

// ------------------------------------------------------------------ Menu / More
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthStore>();
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      tab: 'more',
      title: 'Workspace',
      actions: [
        if (auth.savedAccounts.length > 1)
          TIconButton(Icons.switch_account_outlined, tooltip: 'Switch account', onTap: () => pushTo(context, '/profile')),
        TIconButton(Icons.settings_outlined, onTap: () => pushTo(context, '/settings')),
      ],
      children: [
        TCard(
          onTap: () => pushTo(context, '/profile'),
          child: Row(children: [
            Avatar(name: auth.displayName, url: auth.profile?['avatar_url']?.toString(), size: 50),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(auth.displayName, style: TText.b(p)), Text(asStr(ws.activeWorkspace?['name'], 'Personal Workspace'), style: TText.sm(p))])),
            Tag(auth.planLabel, tone: auth.isPro ? 'ac' : 'default'),
          ]),
        ),
        const LabelText('Organize'),
        ListCard(children: [
          ListRow(icon: Icons.folder_outlined, title: 'Projects', subtitle: '${ws.projects.length} active', onTap: () => pushTo(context, '/projects')),
          ListRow(icon: Icons.note_alt_outlined, title: 'Notes', subtitle: '${ws.notes.length} notes', onTap: () => pushTo(context, '/notes')),
          ListRow(icon: Icons.inbox_rounded, title: 'AI Inbox', subtitle: '${ws.aiCaptures.length} captures', onTap: () => pushTo(context, '/inbox')),
          ListRow(icon: Icons.folder_copy_outlined, title: 'Files', subtitle: '${ws.attachments.length} uploaded', onTap: () => pushTo(context, '/files')),
          ListRow(icon: Icons.timeline_rounded, title: 'Timeline', onTap: () => pushTo(context, '/timeline')),
        ]),
        const LabelText('Focus & AI'),
        ListCard(children: [
          ListRow(icon: Icons.search_rounded, title: 'Global Search', onTap: () => pushTo(context, '/search')),
          ListRow(icon: Icons.work_outline_rounded, title: 'Workspace Packs', onTap: () => pushTo(context, '/packs')),
          ListRow(icon: Icons.bolt_rounded, title: 'Automations', onTap: () => pushTo(context, '/automations')),
          ListRow(icon: Icons.center_focus_strong_rounded, title: 'Focus Mode', onTap: () => pushTo(context, '/focus')),
          ListRow(icon: Icons.bar_chart_rounded, title: 'Analytics', onTap: () => pushTo(context, '/analytics')),
          ListRow(icon: Icons.auto_awesome_rounded, title: 'AI Daily Planner', onTap: () => pushTo(context, '/planner')),
          ListRow(icon: Icons.record_voice_over_rounded, title: 'Voice & Ops Agent', onTap: () => pushTo(context, '/agent')),
          ListRow(icon: Icons.hub_rounded, title: 'LLM Connected', onTap: () => pushTo(context, '/ai/connections')),
        ]),
        const LabelText('Team & Preferences'),
        ListCard(children: [
          ListRow(icon: Icons.group_outlined, title: 'Shared Space', onTap: () => pushTo(context, '/workspace')),
          ListRow(icon: Icons.bolt_rounded, title: 'Activity Feed', onTap: () => pushTo(context, '/activity')),
          ListRow(icon: Icons.palette_outlined, title: 'Appearance', onTap: () => pushTo(context, '/appearance')),
          ListRow(icon: Icons.extension_outlined, title: 'Integrations', onTap: () => pushTo(context, '/integrations')),
          ListRow(icon: Icons.workspace_premium_outlined, title: 'Subscription', onTap: () => pushTo(context, '/subscription')),
          ListRow(icon: Icons.settings_outlined, title: 'Settings', onTap: () => pushTo(context, '/settings')),
        ]),
        TButton('Sign out', kind: BtnKind.danger, icon: Icons.logout_rounded, onPressed: () async {
          await auth.signOut();
          if (context.mounted) goTo(context, '/welcome');
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Appearance
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.watch<ThemeState>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Appearance',
      dock: Row(children: [
        Expanded(child: TButton('Reset', kind: BtnKind.dark, onPressed: t.reset)),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: TButton('Save theme', onPressed: () async {
            final err = await t.saveRemote();
            showToast(err ?? 'Theme saved', tone: err == null ? 'ok' : 'er');
          }),
        ),
      ]),
      children: [
        const FieldLabel('Mode'),
        Seg<String>(options: const [('dark', 'Dark'), ('light', 'Light')], value: t.mode, onChanged: (m) => t.update((s) => s.mode = m)),
        const FieldLabel('Presets'),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.5,
          children: [
            for (final preset in themePresets)
              TCard(
                color: hexColor(preset.bg),
                borderColor: t.presetName == preset.name ? p.ac : p.line,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => t.applyPreset(preset),
                child: Row(children: [
                  Container(width: 22, height: 22, decoration: BoxDecoration(color: hexColor(preset.accent), borderRadius: BorderRadius.circular(7))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(preset.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: preset.mode == 'light' ? const Color(0xFF111111) : Colors.white, fontWeight: FontWeight.w800))),
                ]),
              ),
          ],
        ),
        const FieldLabel('Accent color'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final hex in accentSwatches)
            GestureDetector(
              onTap: () => t.update((s) => s.accentHex = hex),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: hexColor(hex), shape: BoxShape.circle, border: Border.all(color: t.accentHex.toUpperCase() == hex.toUpperCase() ? Colors.white : Colors.transparent, width: 3)),
              ),
            ),
        ]),
        const FieldLabel('Density & corners'),
        Seg<String>(options: const [('compact', 'Compact'), ('comfortable', 'Default'), ('spacious', 'Spacious')], value: t.density, onChanged: (v) => t.update((s) => s.density = v)),
        Seg<String>(options: const [('sharp', 'Sharp'), ('rounded', 'Rounded'), ('pill', 'Pill')], value: t.corners, onChanged: (v) => t.update((s) => s.corners = v)),
        ListCard(children: [
          ListRow(title: 'Sound effects & haptics', subtitle: 'Subtle audio/haptic cues for actions', trailing: TSwitch(value: t.soundEnabled, onChanged: (v) => t.update((s) => s.soundEnabled = v))),
          ListRow(title: 'Reduce motion', subtitle: 'Disable transition animations', trailing: TSwitch(value: t.reduceMotion, onChanged: (v) => t.update((s) => s.reduceMotion = v))),
        ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ Settings
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Settings',
      children: [
        ListCard(children: [
          ListRow(icon: Icons.person_outline_rounded, title: 'Profile & account', subtitle: asStr(auth.user?.email), onTap: () => pushTo(context, '/profile')),
          ListRow(icon: Icons.palette_outlined, title: 'Appearance', onTap: () => pushTo(context, '/appearance')),
          ListRow(icon: Icons.notifications_none_rounded, title: 'Notifications', onTap: () => pushTo(context, '/notifications')),
          ListRow(icon: Icons.lock_outline_rounded, title: 'Privacy & data', onTap: () => pushTo(context, '/privacy')),
          ListRow(icon: Icons.workspace_premium_outlined, title: 'Subscription', subtitle: auth.planLabel, onTap: () => pushTo(context, '/subscription')),
          ListRow(icon: Icons.extension_outlined, title: 'Integrations', onTap: () => pushTo(context, '/integrations')),
        ]),
        ListCard(children: [
          ListRow(
            title: 'Allow mobile notifications',
            subtitle: 'Send due task & reminder alerts to your phone',
            trailing: TSwitch(value: ws.userPreferences?['notify_push'] != false, onChanged: (v) => v ? ws.enableMobileNotifications() : ws.updateUserPreferences({'notify_push': false})),
          ),
        ]),
        const SectionHeader('Account Center'),
        ListCard(children: [
          for (final acc in auth.savedAccounts)
            ListRow(
              leading: Avatar(name: acc.fullName, url: acc.avatarUrl, size: 38),
              title: acc.fullName.isEmpty ? acc.email : acc.fullName,
              subtitle: acc.email,
              trailing: acc.userId == auth.user?.id
                  ? const Tag('Active', tone: 'ac')
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      TButton('Switch', small: true, expand: false, onPressed: () async {
                        final err = await auth.switchAccount(acc);
                        showToast(err ?? 'Switched to ${acc.fullName.isEmpty ? acc.email : acc.fullName}', tone: err == null ? 'ok' : 'er');
                        if (err != null && context.mounted) goTo(context, '/sign-in');
                      }),
                      const SizedBox(width: 6),
                      TIconButton(Icons.delete_outline_rounded, tooltip: 'Remove account', onTap: () => auth.removeSavedAccount(acc.userId)),
                    ]),
            ),
          ListRow(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Add another account',
            subtitle: 'Sign in with a second account for instant switching',
            onTap: () async {
              await auth.signOutKeepSaved();
              if (context.mounted) goTo(context, '/sign-in');
            },
          ),
        ]),
        TButton('Sign out', kind: BtnKind.danger, icon: Icons.logout_rounded, onPressed: () async {
          await auth.signOut();
          if (context.mounted) goTo(context, '/welcome');
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Profile
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  bool _init = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final auth = context.read<AuthStore>();
    _name.text = asStr(auth.profile?['full_name'], auth.displayName);
    _bio.text = asStr(auth.profile?['bio']);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Profile',
      actions: [
        TIconButton(Icons.settings_outlined, tooltip: 'Settings', onTap: () => pushTo(context, '/settings')),
      ],
      dock: TButton(_saving ? 'Saving…' : 'Save changes', loading: _saving, onPressed: () async {
        setState(() => _saving = true);
        final err = await auth.updateProfile({'full_name': _name.text.trim(), 'bio': _bio.text.trim()});
        setState(() => _saving = false);
        showToast(err ?? 'Profile updated', tone: err == null ? 'ok' : 'er');
      }),
      children: [
        Center(
          child: Pressable(
            onTap: () => _pickAvatarSheet(context, auth),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(name: auth.displayName, url: auth.profile?['avatar_url']?.toString(), size: 84),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: p.ac,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.bg, width: 2.5),
                    ),
                    child: Icon(Icons.camera_alt_rounded, size: 14, color: p.onac),
                  ),
                ),
              ],
            ),
          ),
        ),
        Center(child: Text(asStr(auth.user?.email), style: TText.sm(p))),
        const FieldLabel('Default Avatars'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final key in defaultAvatars.keys)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Pressable(
                  onTap: () async {
                    final err = await auth.updateProfile({'avatar_url': 'avatar:$key'});
                    showToast(err ?? 'Avatar updated', tone: err == null ? 'ok' : 'er');
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: auth.profile?['avatar_url']?.toString() == 'avatar:$key' ? p.ac : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: Avatar(name: auth.displayName, url: 'avatar:$key', size: 44),
                  ),
                ),
              ),
          ]),
        ),
        TInput(controller: _name, label: 'Full name', hint: 'Your name'),
        TInput(controller: _bio, label: 'Bio', hint: 'Role or focus…', maxLines: 3),
        const SectionHeader('Account Center'),
        ListCard(children: [
          for (final acc in auth.savedAccounts)
            ListRow(
              leading: Avatar(name: acc.fullName, url: acc.avatarUrl, size: 38),
              title: acc.fullName.isEmpty ? acc.email : acc.fullName,
              subtitle: acc.email,
              trailing: acc.userId == auth.user?.id
                  ? const Tag('Active', tone: 'ac')
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      TButton('Switch', small: true, expand: false, onPressed: () async {
                        final err = await auth.switchAccount(acc);
                        showToast(err ?? 'Switched to ${acc.fullName.isEmpty ? acc.email : acc.fullName}', tone: err == null ? 'ok' : 'er');
                        if (err != null && context.mounted) goTo(context, '/sign-in');
                      }),
                      const SizedBox(width: 6),
                      TIconButton(Icons.delete_outline_rounded, tooltip: 'Remove account', onTap: () => auth.removeSavedAccount(acc.userId)),
                    ]),
            ),
          ListRow(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Add another account',
            subtitle: 'Sign in with a second account for instant switching',
            onTap: () async {
              await auth.signOutKeepSaved();
              if (context.mounted) goTo(context, '/sign-in');
            },
          ),
        ]),
        TButton('Sign out', kind: BtnKind.danger, icon: Icons.logout_rounded, onPressed: () async {
          await auth.signOut();
          if (context.mounted) goTo(context, '/welcome');
        }),
      ],
    );
  }

  Future<void> _pickAvatarSheet(BuildContext context, AuthStore auth) {
    final p = context.palR;
    return showTSheet(
      context,
      title: 'Profile Photo & Avatars',
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TButton('Upload Photo from Device', icon: Icons.photo_library_outlined, onPressed: () async {
          final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
          if (res == null || res.files.isEmpty) return;
          final f = res.files.first;
          final bytes = f.bytes;
          if (bytes == null) return;
          if (bytes.length > 1500000) {
            showToast('Please choose an image under 1.5 MB', tone: 'wn');
            return;
          }
          final ext = (f.extension ?? 'png').toLowerCase();
          final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : ext == 'webp' ? 'image/webp' : 'image/png';
          final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';
          final err = await auth.updateProfile({'avatar_url': dataUri});
          if (ctx.mounted) Navigator.pop(ctx);
          showToast(err ?? 'Profile photo updated', tone: err == null ? 'ok' : 'er');
        }),
        const SizedBox(height: 16),
        Text('Or choose a default avatar', style: TText.sm(p)),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final key in defaultAvatars.keys)
            Pressable(
              onTap: () async {
                final err = await auth.updateProfile({'avatar_url': 'avatar:$key'});
                if (ctx.mounted) Navigator.pop(ctx);
                showToast(err ?? 'Avatar updated', tone: err == null ? 'ok' : 'er');
              },
              child: Avatar(name: auth.displayName, url: 'avatar:$key', size: 52),
            ),
        ]),
        if ((auth.profile?['avatar_url']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 16),
          TButton('Use Initials Only', kind: BtnKind.dark, onPressed: () async {
            final err = await auth.updateProfile({'avatar_url': ''});
            if (ctx.mounted) Navigator.pop(ctx);
            showToast(err ?? 'Reset to initials', tone: err == null ? 'ok' : 'er');
          }),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ Privacy
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<WorkspaceStore>();
    final auth = context.watch<AuthStore>();
    return AppScaffold(
      back: true,
      backTo: '/settings',
      title: 'Privacy & data',
      children: [
        ListCard(children: [
          ListRow(title: 'Share data with AI providers', trailing: TSwitch(value: ws.aiPreferences?['share_data_with_ai'] != false, onChanged: (v) => ws.updateAIPreferences({'share_data_with_ai': v}))),
          ListRow(title: 'Keep AI action log', trailing: TSwitch(value: ws.aiPreferences?['keep_action_log'] != false, onChanged: (v) => ws.updateAIPreferences({'keep_action_log': v}))),
          ListRow(title: 'Biometric lock', trailing: TSwitch(value: ws.userPreferences?['biometric_lock_enabled'] == true, onChanged: (v) => ws.updateUserPreferences({'biometric_lock_enabled': v}))),
          ListRow(icon: Icons.description_outlined, title: 'Privacy Policy & Terms', onTap: () => showLegalSheet(context, privacyFirst: true)),
        ]),
        TButton('Delete account', kind: BtnKind.danger, icon: Icons.delete_forever_rounded, onPressed: () async {
          if (!await confirmDialog(context, title: 'Delete account', message: 'Permanently delete your account and workspace data?', confirm: 'Delete', danger: true)) return;
          final (_, err) = await ws.invokeFn('account-manage', {'action': 'delete_account'});
          if (err != null) {
            showToast(err, tone: 'er');
            return;
          }
          await auth.signOut();
          if (context.mounted) goTo(context, '/welcome');
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ Subscription
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const String _proWhatsappPhone = '923098444501';
  static const String _proWhatsappDisplay = '+92 309 8444501';
  final BillingService _billing = BillingService();
  bool _loadingPay = false;

  @override
  void initState() {
    super.initState();
    _billing.init(
      onProUnlocked: () async {
        final auth = context.read<AuthStore>();
        await auth.updateProfile({'subscription_tier': 'pro'});
        if (mounted) context.read<WorkspaceStore>().isPro = true;
      },
      onMessage: (m, tone) => showToast(m, tone: tone),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _billing.dispose();
    super.dispose();
  }

  Future<void> _payWithGooglePlay() async {
    setState(() => _loadingPay = true);
    final err = await _billing.buyPro();
    if (!mounted) return;
    setState(() => _loadingPay = false);
    if (err != null) showToast(err, tone: 'info');
  }

  Future<void> _contactWhatsApp(BuildContext context, AuthStore auth, WorkspaceStore ws) async {
    final msg = Uri.encodeComponent(
      'Hi Taskora Team! I would like to upgrade my account to Taskora Pro.\n'
      'Name: ${auth.displayName}\n'
      'Email: ${asStr(auth.user?.email)}\n'
      'Workspace: ${asStr(ws.activeWorkspace?['name'], 'Personal')}',
    );
    final waUri = Uri.parse('https://wa.me/$_proWhatsappPhone?text=$msg');
    if (await canLaunchUrl(waUri)) {
      await launchUrl(waUri, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(const ClipboardData(text: '+$_proWhatsappPhone'));
      showToast('Copied $_proWhatsappDisplay — message on WhatsApp to activate Pro', tone: 'info');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthStore>();
    final ws = context.watch<WorkspaceStore>();
    final isPro = auth.isPro;
    final tier = auth.planTier;
    final tierLabel = tier == 'business_plus'
        ? 'Business Plus'
        : tier == 'business'
            ? 'Business'
            : tier == 'pro'
                ? 'Pro'
                : 'Free';

    return AppScaffold(
      back: true,
      backTo: '/settings',
      title: 'Subscription',
      dock: isPro
          ? null
          : Column(mainAxisSize: MainAxisSize.min, children: [
              if (_billing.proProduct != null) ...[
                TButton(
                  'Upgrade with Google Pay (${_billing.proProduct!.price})',
                  icon: Icons.account_balance_wallet_outlined,
                  loading: _loadingPay,
                  onPressed: _payWithGooglePlay,
                ),
                const SizedBox(height: 8),
              ],
              TButton(
                'Contact on WhatsApp for Pro',
                kind: _billing.proProduct != null ? BtnKind.dark : BtnKind.primary,
                icon: Icons.chat_rounded,
                onPressed: () => _contactWhatsApp(context, auth, ws),
              ),
            ]),
      children: [
        TCard(
          highlight: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('CURRENT PLAN', style: TText.lab(p).copyWith(color: p.onac)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: p.onac, borderRadius: BorderRadius.circular(99)),
                child: Text(isPro ? 'ACTIVE' : 'STARTER', style: TextStyle(color: p.ac, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 4),
            Text('Taskora $tierLabel', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.onac)),
            const SizedBox(height: 6),
            Text(
              isPro
                  ? 'All $tierLabel workspaces, unlimited team members, priority AI & cloud sync unlocked.'
                  : 'Starter plan with 1 workspace, 3 projects, 25 open tasks & 10 AI requests/day. Upgrade to Pro for unlimited access.',
              style: TextStyle(color: p.onac.withValues(alpha: 0.82), fontWeight: FontWeight.w600),
            ),
          ]),
        ),
        const LabelText('Plans & Pricing'),
        _PlanCard(
          name: 'Free',
          price: '\$0',
          cadence: 'forever',
          badge: isPro ? null : 'Current',
          badgeTone: 'default',
          subtitle: 'For individuals getting started',
          bullets: const [
            '1 personal workspace & up to 3 active projects',
            'Up to 25 open tasks & 10 AI requests/day',
            'Unified Capture, Notes, Calendar & Focus Timer',
            'Task Emojis, Project Logos & Checklists',
          ],
        ),
        _PlanCard(
          name: 'Taskora Pro',
          price: '\$3.99',
          cadence: '/month',
          badge: tier == 'pro' ? 'Active' : 'Popular',
          badgeTone: tier == 'pro' ? 'ok' : 'ac',
          highlighted: tier == 'pro',
          subtitle: 'For power users & solo operators',
          bullets: const [
            'Unlimited workspaces, projects, tasks & file uploads',
            'Unlimited AI Assistant & Task Buddy Voice Agent',
            'Custom LLM connections (OpenRouter, Groq, Gemini)',
            'In-app Automations & priority WhatsApp onboarding',
          ],
          footer: Row(children: [
            Icon(Icons.support_agent_rounded, color: p.ac, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('WhatsApp Pro Desk', style: TText.sm(p)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(_proWhatsappDisplay, maxLines: 1, softWrap: false, style: TText.b(p).copyWith(color: p.ac)),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            TButton('Copy', kind: BtnKind.dark, small: true, expand: false, onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: '+$_proWhatsappPhone'));
              showToast('Copied $_proWhatsappDisplay', tone: 'ok');
            }),
          ]),
        ),
        _PlanCard(
          name: 'Business',
          price: '\$9.99',
          cadence: '/user/month',
          badge: tier == 'business' ? 'Active' : 'Teams',
          badgeTone: tier == 'business' ? 'ok' : 'bl',
          highlighted: tier == 'business',
          subtitle: 'For teams, clinics & agencies',
          bullets: const [
            'Everything in Pro, plus shared team workspaces',
            'Role-based invites & project-scoped access links',
            'Manager Approval Workflows & Task Discussions',
            'CRM Pipeline, Client Invoices & SOP Manager',
          ],
        ),
        _PlanCard(
          name: 'Business Plus',
          price: '\$15',
          cadence: '/user/month',
          badge: tier == 'business_plus' ? 'Active' : 'Top Plan',
          badgeTone: tier == 'business_plus' ? 'ok' : 'ac',
          highlighted: tier == 'business_plus',
          subtitle: 'For multi-workspace operations',
          bullets: const [
            'Everything in Business, plus Multi-Account Center',
            'All 5 Industry Packs (Business, E-Com, Clinic, Dev, Agency)',
            'Global Cross-Workspace Search & Velocity Analytics',
            'Dedicated onboarding & priority WhatsApp support',
          ],
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.name,
    required this.price,
    required this.cadence,
    required this.subtitle,
    required this.bullets,
    this.badge,
    this.badgeTone = 'default',
    this.highlighted = false,
    this.footer,
  });

  final String name;
  final String price;
  final String cadence;
  final String subtitle;
  final List<String> bullets;
  final String? badge;
  final String badgeTone;
  final bool highlighted;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TCard(
      glass: true,
      borderColor: highlighted ? p.ac : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(name, style: TText.h2(p))),
          if (badge != null) Tag(badge!, tone: badgeTone),
        ]),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(price, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: highlighted ? p.ac : p.tx)),
          const SizedBox(width: 4),
          Text(cadence, style: TText.sm(p)),
        ]),
        const SizedBox(height: 4),
        Text(subtitle, style: TText.sm(p)),
        const SizedBox(height: 12),
        for (final b in bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_circle_rounded, size: 16, color: highlighted ? p.ac : p.ok),
              const SizedBox(width: 8),
              Expanded(child: Text(b, style: TText.sm(p).copyWith(color: p.tx))),
            ]),
          ),
        if (footer != null) ...[
          const SizedBox(height: 10),
          footer!,
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ Mandatory First-Run Setup Wizard Popup
Future<void> showMandatorySetupWizard(BuildContext context, String userId) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Setup Wizard',
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogCtx, _, __) => PopScope(
      canPop: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(
                  color: dialogCtx.pal.s1.withValues(alpha: 0.96),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(color: dialogCtx.pal.line),
                  ),
                  child: _SetupWizardBody(
                    userId: userId,
                    onCompleted: () {
                      if (dialogCtx.mounted) Navigator.of(dialogCtx, rootNavigator: true).pop();
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class CustomizationWizardScreen extends StatelessWidget {
  const CustomizationWizardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthStore>().user?.id ?? '';
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: context.pal.bg,
        body: SafeArea(
          child: _SetupWizardBody(
            userId: uid,
            onCompleted: () => goBack(context, '/dashboard'),
          ),
        ),
      ),
    );
  }
}

class _SetupWizardBody extends StatefulWidget {
  final String userId;
  final VoidCallback onCompleted;
  const _SetupWizardBody({required this.userId, required this.onCompleted});
  @override
  State<_SetupWizardBody> createState() => _SetupWizardBodyState();
}

class _SetupWizardBodyState extends State<_SetupWizardBody> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  int _step = 0;
  bool _saving = false;
  bool _init = false;

  static const _roles = ['Student', 'Developer', 'Designer', 'Founder', 'Product Lead'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final auth = context.read<AuthStore>();
    _name.text = asStr(auth.profile?['full_name'], auth.displayName);
    _bio.text = asStr(auth.profile?['bio']);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthStore>();
      final theme = context.read<ThemeState>();
      if (_name.text.trim().isNotEmpty) {
        await auth.updateProfile({'full_name': _name.text.trim(), 'bio': _bio.text.trim()});
      }
      await theme.saveRemote();
      if (widget.userId.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('taskora_wizard_done_${widget.userId}', true);
      }
      showToast('Workspace setup complete!', tone: 'ok');
      if (mounted) widget.onCompleted();
    } catch (e) {
      showToast(e.toString(), tone: 'er');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.watch<ThemeState>();
    final ws = context.watch<WorkspaceStore>();
    const titles = ['Profile & Role', 'Theme & Colors', 'Layout & Feel', 'Notifications & AI'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(Icons.auto_fix_high_rounded, bg: p.ac, color: p.onac),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Personalize Taskora', style: TText.h2(p)),
            Text('Required first-time setup · Step ${_step + 1} of 4', style: TText.sm(p)),
          ])),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (var i = 0; i < 4; i++) ...[
            Expanded(child: TProgressBar(value: i <= _step ? 1 : 0)),
            if (i < 3) const SizedBox(width: 6),
          ],
        ]),
        const SizedBox(height: 8),
        Text(titles[_step], style: TText.lab(p).copyWith(color: p.ac)),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_step == 0) ...[
                TInput(controller: _name, label: 'Display name', hint: 'Your name', icon: Icons.person_outline_rounded),
                const SizedBox(height: 12),
                const FieldLabel('Quick role preset'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final role in _roles)
                    TChip(role, selected: _bio.text == role, onTap: () => setState(() => _bio.text = role)),
                ]),
                const SizedBox(height: 12),
                TInput(controller: _bio, label: 'Focus / bio', hint: 'What are you working on?', maxLines: 2),
              ] else if (_step == 1) ...[
                const FieldLabel('Mode'),
                Seg<String>(options: const [('dark', 'Dark'), ('light', 'Light')], value: t.mode, onChanged: (m) => t.update((s) => s.mode = m)),
                const SizedBox(height: 12),
                const FieldLabel('Theme preset'),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.5,
                  children: [
                    for (final preset in themePresets)
                      TCard(
                        color: hexColor(preset.bg),
                        borderColor: t.presetName == preset.name ? p.ac : p.line,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        onTap: () => t.applyPreset(preset),
                        child: Row(children: [
                          Container(width: 22, height: 22, decoration: BoxDecoration(color: hexColor(preset.accent), borderRadius: BorderRadius.circular(7))),
                          const SizedBox(width: 10),
                          Expanded(child: Text(preset.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: preset.mode == 'light' ? const Color(0xFF111111) : Colors.white, fontWeight: FontWeight.w800))),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const FieldLabel('Accent swatch'),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final hex in accentSwatches)
                    GestureDetector(
                      onTap: () => t.update((s) => s.accentHex = hex),
                      child: Container(width: 36, height: 36, decoration: BoxDecoration(color: hexColor(hex), shape: BoxShape.circle, border: Border.all(color: t.accentHex.toUpperCase() == hex.toUpperCase() ? Colors.white : Colors.transparent, width: 3))),
                    ),
                ]),
              ] else if (_step == 2) ...[
                const FieldLabel('Spacing density'),
                Seg<String>(options: const [('compact', 'Compact'), ('comfortable', 'Default'), ('spacious', 'Spacious')], value: t.density, onChanged: (v) => t.update((s) => s.density = v)),
                const SizedBox(height: 12),
                const FieldLabel('Corner style'),
                Seg<String>(options: const [('sharp', 'Sharp'), ('rounded', 'Rounded'), ('pill', 'Pill')], value: t.corners, onChanged: (v) => t.update((s) => s.corners = v)),
                const SizedBox(height: 12),
                const FieldLabel('Text size'),
                Seg<String>(options: const [('small', 'Small'), ('medium', 'Medium'), ('large', 'Large')], value: t.fontScale, onChanged: (v) => t.update((s) => s.fontScale = v)),
                const SizedBox(height: 12),
                ListCard(children: [
                  ListRow(title: 'Sound effects & haptics', trailing: TSwitch(value: t.soundEnabled, onChanged: (v) => t.update((s) => s.soundEnabled = v))),
                  ListRow(title: 'Reduce motion', trailing: TSwitch(value: t.reduceMotion, onChanged: (v) => t.update((s) => s.reduceMotion = v))),
                ]),
              ] else ...[
                ListCard(children: [
                  ListRow(
                    title: 'Allow mobile notifications',
                    subtitle: 'Alert on due tasks & timers',
                    trailing: TSwitch(value: ws.userPreferences?['notify_push'] != false, onChanged: (v) => v ? ws.enableMobileNotifications() : ws.updateUserPreferences({'notify_push': false})),
                  ),
                  ListRow(title: 'AI Inbox auto-extract', subtitle: 'Parse captures automatically', trailing: TSwitch(value: ws.aiPreferences?['auto_extract_inbox'] != false, onChanged: (v) => ws.updateAIPreferences({'auto_extract_inbox': v}))),
                ]),
                if (ws.aiProviders.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const FieldLabel('Default AI provider'),
                  ChipRow(children: [
                    for (final prov in ws.aiProviders)
                      TChip(asStr(prov['name']), selected: ws.activeProviderId == asStr(prov['id']), onTap: () => ws.updateAIPreferences({'default_provider_id': prov['id'], 'default_model_slug': prov['default_model_slug']})),
                  ]),
                ],
                const SizedBox(height: 12),
                TCard(
                  highlight: true,
                  child: Row(children: [
                    Icon(Icons.auto_fix_high_rounded, color: p.onac),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Preview ready! Tap Finish & Apply to save your setup across all devices.', style: TextStyle(color: p.onac, fontWeight: FontWeight.w700))),
                  ]),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          if (_step > 0) ...[
            Expanded(child: TButton('Back', kind: BtnKind.dark, onPressed: () => setState(() => _step--))),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: _step < 3
                ? TButton('Next: ${titles[_step + 1]}', onPressed: () {
                    if (_step == 0 && _name.text.trim().isEmpty) {
                      showToast('Enter your display name to continue', tone: 'er');
                      return;
                    }
                    setState(() => _step++);
                  })
                : TButton(_saving ? 'Saving…' : 'Finish & Apply', icon: Icons.check_rounded, loading: _saving, onPressed: _finish),
          ),
        ]),
      ]),
    );
  }
}

// ------------------------------------------------------------------ Integrations
class IntegrationsScreen extends StatelessWidget {
  const IntegrationsScreen({super.key});
  static const _catalog = [
    ('google_calendar', 'Google Calendar', 'Calendar', Icons.calendar_today_rounded, 'iCal / ICS feed URL', 'https://calendar.google.com/calendar/ical/...'),
    ('slack', 'Slack', 'Messaging', Icons.tag_rounded, 'Incoming Webhook URL', 'https://hooks.slack.com/services/...'),
    ('github', 'GitHub', 'Developer', Icons.code_rounded, 'Repository (owner/repo) or PAT', 'owner/repo'),
    ('notion', 'Notion', 'Notes', Icons.description_outlined, 'Database ID / Integration token', 'ntn_...'),
  ];

  void _openConfig(BuildContext context, WorkspaceStore ws, (String, String, String, IconData, String, String) item, JsonMap? existing) {
    final cfg = existing?['config'] is Map ? Map<String, dynamic>.from(existing!['config'] as Map) : <String, dynamic>{};
    final endpoint = TextEditingController(text: asStr(cfg['endpoint']));
    final token = TextEditingController(text: asStr(cfg['token']));
    final isConn = existing?['status'] == 'connected';

    showTSheet(context, title: 'Configure ${item.$2}', builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TInput(controller: endpoint, label: item.$5, hint: item.$6),
      const SizedBox(height: 12),
      TInput(controller: token, label: item.$1 == 'github' ? 'GitHub Personal Access Token (PAT)' : 'Secret / Token (optional)', hint: item.$1 == 'github' ? 'github_pat_... (needed for private repos)' : 'Optional auth token', obscure: true),
      if (item.$1 == 'github') ...[
        const SizedBox(height: 10),
        Text(
          'Use owner/repo (e.g. octocat/hello-world). Public repos work without a token; for private repos, generate a free Fine-grained PAT in GitHub Settings → Developer settings → Personal access tokens.',
          style: TText.sm(ctx.pal),
        ),
      ],
      const SizedBox(height: 16),
      TButton('Save & connect', onPressed: () async {
        final rawEp = endpoint.text.trim();
        final ep = item.$1 == 'github' ? WorkspaceStore.normalizeGitHubRepo(rawEp) : rawEp;
        if (ep.isEmpty && token.text.trim().isEmpty) {
          showToast('Enter ${item.$5} to connect', tone: 'er');
          return;
        }
        await ws.toggleIntegration(item.$1, item.$2, item.$3, connect: true, config: {'endpoint': ep, 'token': token.text.trim()});
        if (ctx.mounted) Navigator.pop(ctx);
        showToast('${item.$2} connected', tone: 'ok');
      }),
      if (isConn) ...[
        const SizedBox(height: 10),
        TButton('Disconnect', kind: BtnKind.danger, onPressed: () async {
          await ws.toggleIntegration(item.$1, item.$2, item.$3, connect: false);
          if (ctx.mounted) Navigator.pop(ctx);
          showToast('${item.$2} disconnected', tone: 'info');
        }),
      ],
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<WorkspaceStore>();
    return AppScaffold(
      back: true,
      backTo: '/more',
      title: 'Integrations',
      children: [
        ListCard(children: [
          for (final item in _catalog)
            Builder(builder: (_) {
              final existing = ws.integrations.where((i) => i['provider_key'] == item.$1).firstOrNull;
              final conn = existing?['status'] == 'connected';
              final cfg = existing?['config'];
              final endpoint = cfg is Map ? asStr(cfg['endpoint']) : '';
              return ListRow(
                icon: item.$4,
                title: item.$2,
                subtitle: conn && endpoint.isNotEmpty ? endpoint : item.$3,
                trailing: TButton(conn ? 'Configured' : 'Connect', kind: conn ? BtnKind.primary : BtnKind.dark, small: true, expand: false, onPressed: () => _openConfig(context, ws, item, existing)),
                onTap: () => _openConfig(context, ws, item, existing),
              );
            }),
        ]),
      ],
    );
  }
}

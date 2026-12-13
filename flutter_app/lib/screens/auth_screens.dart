import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../sound.dart';
import '../state/auth_state.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import '../widgets/common.dart';
import '../widgets/legal.dart';

// ------------------------------------------------------------------ Welcome
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const int _slideCount = 6;
  final _page = PageController();
  int _slide = 0;
  bool _paused = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_paused || !mounted || !_page.hasClients) return;
      final next = (_slide + 1) % _slideCount;
      _page.animateToPage(next, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  void _go(int idx) {
    final target = (idx % _slideCount + _slideCount) % _slideCount;
    if (target == _slide) return;
    Sfx.play('tab_switch');
    _page.animateToPage(target, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  static const _slideTitles = [
    'Your work.\nYour flow.',
    'Capture ideas\nin seconds.',
    'Deep focus,\nzero clutter.',
    'Projects & notes\nin one place.',
    'Built for teams\n& operators.',
    'Fast, private\n& always synced.',
  ];
  static const _slideSubtitles = [
    'One calm workspace for tasks, focus, and daily execution.',
    'Turn messy thoughts and notes into structured, actionable tasks.',
    'Built-in Pomodoro sessions and gentle sound cues keep you moving.',
    'Organize files, milestones, and timelines without switching apps.',
    'Approvals, checklists, and workspace packs tailored to your team.',
    'Seamless dark & light themes across mobile, tablet, and desktop.',
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.done_all_rounded, color: p.onac, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text('TASKORA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: p.tx)),
                  const Spacer(),
                  TChip('Skip', selected: false, onTap: () => pushTo(context, '/sign-in')),
                ]),
                const SizedBox(height: 12),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.1),
                            radius: 0.85,
                            colors: [p.ac.withValues(alpha: 0.14), Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onPanDown: (_) => setState(() => _paused = true),
                    onPanEnd: (_) => setState(() => _paused = false),
                    onPanCancel: () => setState(() => _paused = false),
                    child: PageView(
                      controller: _page,
                      onPageChanged: (i) => setState(() => _slide = i),
                      children: [
                        // Slide 1: Focus & Tasks
                        Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                            child: TCard(
                              color: p.s1,
                              padding: const EdgeInsets.all(18),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Row(children: [
                                  Text('TODAY\'S BRIEF', style: TText.lab(p).copyWith(color: p.ac)),
                                  const Spacer(),
                                  const Tag('3 of 4 done', tone: 'ac'),
                                ]),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
                                  child: Row(children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(7)),
                                      child: Icon(Icons.check_rounded, size: 15, color: p.onac),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text('Finalize Q4 product roadmap', style: TText.b(p))),
                                    const Tag('Done', tone: 'ok'),
                                  ]),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
                                  child: Row(children: [
                                    Container(width: 22, height: 22, decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), border: Border.all(color: p.mu, width: 2))),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text('Review design system tokens', style: TText.b(p))),
                                    const Tag('2:00 PM', tone: 'bl'),
                                  ]),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: p.ac.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: p.ac.withValues(alpha: 0.28))),
                                  child: Row(children: [
                                    IconTile(Icons.auto_awesome_rounded, bg: p.ac, color: p.onac),
                                    const SizedBox(width: 12),
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('AI Assistant', style: TText.b(p)),
                                      Text('3 schedule updates ready to approve', style: TText.sm(p)),
                                    ])),
                                  ]),
                                ),
                              ]),
                            ),
                          ),
                        ),
                        // Slide 2: Conversation & Voice Capture
                        Center(
                          child: TCard(
                            color: p.s1,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Row(children: [
                                IconTile(Icons.mic_rounded, bg: p.ac, color: p.onac),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('VOICE & INBOX CAPTURE', style: TText.lab(p).copyWith(color: p.ac)),
                                  const SizedBox(height: 2),
                                  Text('"Send deck Thursday, book sync"', style: TText.b(p)),
                                ])),
                              ]),
                              const SizedBox(height: 16),
                              Row(children: [
                                for (final h in [14.0, 26.0, 18.0, 32.0, 22.0, 28.0, 16.0, 24.0, 14.0])
                                  Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 2.5), height: h, decoration: BoxDecoration(color: p.ac.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(9)))),
                              ]),
                              const SizedBox(height: 16),
                              const Wrap(spacing: 6, runSpacing: 6, children: [
                                Tag('2 structured tasks', tone: 'ac'),
                                Tag('Auto-scheduled', tone: 'ok'),
                              ]),
                            ]),
                          ),
                        ),
                        // Slide 3: Deep Focus
                        Center(
                          child: TCard(
                            highlight: true,
                            padding: const EdgeInsets.all(20),
                            child: Row(children: [
                              ProgressRing(
                                pct: 68,
                                size: 84,
                                color: p.onac,
                                track: p.onac.withValues(alpha: 0.2),
                                child: Text('25:00', style: TextStyle(color: p.onac, fontWeight: FontWeight.w800, fontSize: 16)),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                  Text('DEEP FOCUS', style: TextStyle(color: p.onac.withValues(alpha: 0.72), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
                                  const SizedBox(height: 4),
                                  Text('Distraction-free blocks built around deadlines', style: TextStyle(color: p.onac, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25)),
                                  const SizedBox(height: 6),
                                  Text('Pomodoro · Time logs · Ambient cues', style: TextStyle(color: p.onac.withValues(alpha: 0.8), fontSize: 12.5, fontWeight: FontWeight.w600)),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                        // Slide 4: Velocity & Timeline
                        Center(
                          child: TCard(
                            color: p.s1,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Row(children: [
                                const IconTile(Icons.calendar_today_rounded),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Architecture Review', style: TText.b(p)), Text('Tomorrow · 10:00 – 11:00', style: TText.sm(p))])),
                                const Tag('Synced', tone: 'bl'),
                              ]),
                              const SizedBox(height: 16),
                              Text('VELOCITY & TIMELINE', style: TText.lab(p).copyWith(color: p.ac)),
                              const SizedBox(height: 8),
                              const TProgressBar(value: 0.78),
                              const SizedBox(height: 8),
                              Row(children: [Text('Launch Sprint · On track', style: TText.sm(p)), const Spacer(), Text('78%', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800, fontSize: 13))]),
                            ]),
                          ),
                        ),
                        // Slide 5: Teams & Approvals
                        Center(
                          child: TCard(
                            color: p.s1,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Row(children: [
                                Text('TEAMS & APPROVALS', style: TText.lab(p).copyWith(color: p.ac)),
                                const Spacer(),
                                const Tag('Live Sync', tone: 'ok'),
                              ]),
                              const SizedBox(height: 14),
                              Row(children: [
                                const Avatar(name: 'Alex Morgan', size: 38),
                                const SizedBox(width: 8),
                                const Avatar(name: 'Sara Khan', size: 38),
                                const SizedBox(width: 8),
                                const Avatar(name: 'Zain Ali', size: 38),
                                const SizedBox(width: 12),
                                Expanded(child: Text('Real-time updates with zero invite expiry', style: TText.sm(p))),
                              ]),
                              const SizedBox(height: 14),
                              const Wrap(spacing: 6, runSpacing: 6, children: [Tag('Owner', tone: 'ac'), Tag('Editor', tone: 'bl'), Tag('Activity Feed')]),
                            ]),
                          ),
                        ),
                        // Slide 6: Multi-Account & Themes
                        Center(
                          child: TCard(
                            color: p.s1,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Text('MULTI-PROVIDER AI & THEMES', style: TText.lab(p).copyWith(color: p.ac)),
                              const SizedBox(height: 8),
                              Text('Gemini, Groq, OpenRouter, Claude & OpenAI', style: TText.h2(p)),
                              const SizedBox(height: 12),
                              const Wrap(spacing: 6, runSpacing: 6, children: [
                                Tag('Gemini', tone: 'ac'),
                                Tag('Groq', tone: 'ok'),
                                Tag('Claude', tone: 'pu'),
                                Tag('OpenAI', tone: 'bl'),
                              ]),
                              const SizedBox(height: 12),
                              Text('Switch accounts instantly and sync 12 dark & light themes across every device.', style: TText.sm(p)),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slideCount; i++)
                GestureDetector(
                  onTap: () => _go(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 6,
                    width: _slide == i ? 28 : 8,
                    decoration: BoxDecoration(color: _slide == i ? p.ac : p.s3, borderRadius: BorderRadius.circular(9)),
                  ),
                ),
            ]),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              child: Column(
                key: ValueKey(_slide),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _slideTitles[_slide],
                    style: TextStyle(fontSize: 34, height: 1.06, fontWeight: FontWeight.w700, letterSpacing: -1.0, color: p.tx),
                  ),
                  const SizedBox(height: 8),
                  Text(_slideSubtitles[_slide], style: TText.body(p).copyWith(color: p.mu)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TButton('Create account', onPressed: () => pushTo(context, '/sign-up')),
            const SizedBox(height: 10),
            TButton('Sign in', kind: BtnKind.ghost, onPressed: () => pushTo(context, '/sign-in')),
          ]),
        ),
        ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Sign In
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _showPw = false;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _err = null);
    if (_email.text.trim().isEmpty || _pw.text.isEmpty) {
      Sfx.play('error');
      setState(() => _err = 'Please enter your email and password.');
      return;
    }
    setState(() => _busy = true);
    final err = await context.read<AuthStore>().signIn(_email.text, _pw.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      Sfx.play('error');
      setState(() => _err = err);
    } else {
      showToast('Signed in successfully', tone: 'ok');
      goTo(context, '/dashboard');
    }
  }

  void _openReset() {
    final c = TextEditingController(text: _email.text);
    showTSheet(context, title: 'Reset password', builder: (ctx) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TInput(controller: c, label: 'Email', hint: 'you@example.com', icon: Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 16),
        TButton('Send reset link', onPressed: () async {
          if (c.text.trim().isEmpty) return;
          final err = await context.read<AuthStore>().resetPassword(c.text);
          if (ctx.mounted) Navigator.pop(ctx);
          showToast(err ?? 'Password reset link sent to your email', tone: err == null ? 'ok' : 'er');
        }),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppScaffold(
      back: true,
      backTo: '/welcome',
      children: [
        Text('Welcome back', style: TText.h1(p).copyWith(fontSize: 32)),
        Text('Sign in to pick up where you left off.', style: TText.body(p).copyWith(color: p.mu)),
        if (_err != null)
          TCard(borderColor: p.er, padding: const EdgeInsets.all(12), child: Text(_err!, style: TextStyle(color: p.er, fontWeight: FontWeight.w700))),
        TInput(controller: _email, label: 'Email', hint: 'alex@levelhubai.com', icon: Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress),
        TInput(
          controller: _pw,
          label: 'Password',
          hint: '••••••••••',
          icon: Icons.lock_outline_rounded,
          obscure: !_showPw,
          onSubmitted: (_) => _submit(),
          suffix: TextButton(onPressed: () => setState(() => _showPw = !_showPw), child: Text(_showPw ? 'Hide' : 'Show', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800))),
        ),
        Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _openReset, child: Text('Forgot password?', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800)))),
        TButton(_busy ? 'Signing in…' : 'Sign in', loading: _busy, onPressed: _submit),
        Row(children: [
          Expanded(child: Divider(color: p.line)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or continue with', style: TText.sm(p))),
          Expanded(child: Divider(color: p.line)),
        ]),
        TButton('Continue with Google', kind: BtnKind.dark, leading: const GoogleLogoIcon(size: 20), onPressed: () async {
          final err = await context.read<AuthStore>().signInWithOAuth(OAuthProvider.google);
          if (err != null && mounted) showToast(err, tone: 'er');
        }),
        Center(
          child: TextButton(
            onPressed: () => pushTo(context, '/sign-up'),
            child: RichText(text: TextSpan(text: 'New to Taskora? ', style: TText.body(p).copyWith(color: p.mu), children: [TextSpan(text: 'Create account', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800))])),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Create Account
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _agreed = true;
  bool _busy = false;
  bool _verifyNotice = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  int get _pwScore {
    final s = _pw.text;
    var n = 0;
    if (s.length >= 6) n++;
    if (s.length >= 10) n++;
    if (RegExp(r'[A-Z]').hasMatch(s) && RegExp(r'[0-9]').hasMatch(s)) n++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(s)) n++;
    return n;
  }

  Future<void> _submit() async {
    setState(() => _err = null);
    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty || _pw.text.length < 6) {
      Sfx.play('error');
      setState(() => _err = 'Enter your name, valid email, and a password of at least 6 characters.');
      return;
    }
    if (!_agreed) {
      Sfx.play('error');
      setState(() => _err = 'Please agree to the Terms and Privacy Policy.');
      return;
    }
    setState(() => _busy = true);
    final (err, needsVerify) = await context.read<AuthStore>().signUp(_name.text, _email.text, _pw.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      Sfx.play('error');
      setState(() => _err = err);
    } else if (needsVerify) {
      setState(() => _verifyNotice = true);
      showToast('Check your email to verify your account', tone: 'ok');
    } else {
      showToast('Account created! Let’s customize your workspace.', tone: 'ok');
      goTo(context, '/wizard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final score = _pwScore;
    final label = _pw.text.isEmpty ? 'Enter password' : score <= 1 ? 'Weak' : score == 2 ? 'Fair' : score == 3 ? 'Good' : 'Strong';
    final color = score <= 1 ? p.er : score == 2 ? p.wn : p.ok;
    return AppScaffold(
      back: true,
      backTo: '/welcome',
      children: [
        Text('Create your workspace', style: TText.h1(p).copyWith(fontSize: 30)),
        Text('Free to start. Your data stays yours.', style: TText.body(p).copyWith(color: p.mu)),
        if (_err != null) TCard(borderColor: p.er, padding: const EdgeInsets.all(12), child: Text(_err!, style: TextStyle(color: p.er, fontWeight: FontWeight.w700))),
        if (_verifyNotice)
          TCard(
            borderColor: p.ac,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Verify your email', style: TText.b(p).copyWith(color: p.ac)),
              const SizedBox(height: 6),
              Text('We sent a confirmation link to ${_email.text}. Click it to activate your account, then sign in.', style: TText.sm(p)),
              const SizedBox(height: 12),
              TButton('Go to Sign in', small: true, onPressed: () => goTo(context, '/sign-in')),
            ]),
          ),
        TInput(controller: _name, label: 'Full name', hint: 'Alex Morgan', icon: Icons.person_outline_rounded),
        TInput(controller: _email, label: 'Email', hint: 'alex@levelhubai.com', icon: Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress),
        TInput(controller: _pw, label: 'Password', hint: '••••••••••', icon: Icons.lock_outline_rounded, obscure: true, onChanged: (_) => setState(() {})),
        Row(children: [
          for (var i = 1; i <= 4; i++) ...[
            Expanded(child: TProgressBar(value: (_pw.text.isNotEmpty && score >= i) ? 1 : 0, color: color)),
            const SizedBox(width: 6),
          ],
          Text(label, style: TextStyle(color: _pw.text.isEmpty ? p.mu : color, fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TCheck(checked: _agreed, onTap: () => setState(() => _agreed = !_agreed)),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => showLegalSheet(context),
              child: RichText(
                text: TextSpan(
                  style: TText.sm(p),
                  children: [
                    const TextSpan(text: 'I agree to the '),
                    TextSpan(text: 'Terms & Privacy Policy', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
                    const TextSpan(text: ', including how AI providers I connect may process my data.'),
                  ],
                ),
              ),
            ),
          ),
        ]),
        TButton(_busy ? 'Creating account…' : 'Create account', loading: _busy, onPressed: _submit),
        Row(children: [
          Expanded(child: Divider(color: p.line)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or continue with', style: TText.sm(p))),
          Expanded(child: Divider(color: p.line)),
        ]),
        TButton('Continue with Google', kind: BtnKind.dark, leading: const GoogleLogoIcon(size: 20), onPressed: () async {
          final err = await context.read<AuthStore>().signInWithOAuth(OAuthProvider.google);
          if (err != null && mounted) showToast(err, tone: 'er');
        }),
      ],
    );
  }
}

// ------------------------------------------------------------------ First Run Setup
class FirstRunSetupScreen extends StatefulWidget {
  const FirstRunSetupScreen({super.key});
  @override
  State<FirstRunSetupScreen> createState() => _FirstRunSetupScreenState();
}

class _FirstRunSetupScreenState extends State<FirstRunSetupScreen> {
  bool _seed = true;
  bool _saving = false;

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      await context.read<ThemeState>().saveRemote();
      if (!mounted) return;
      final ws = context.read<WorkspaceStore>();
      await ws.updateUserPreferences({'onboarding_completed': true});
      if (_seed) {
        final proj = await ws.createProject(name: 'Getting Started', color: context.read<ThemeState>().accentHex, description: 'Initial workspace checklist');
        await ws.createTask(
          title: 'Explore Taskora Dashboard & AI Inbox',
          priority: 'high',
          projectId: proj?.id,
          dueDate: DateTime.now().add(const Duration(days: 1)),
          estimatedMinutes: 25,
          subtasks: ['Review today focus', 'Try AI text capture'],
        );
      }
      showToast('Workspace ready!', tone: 'ok');
      if (mounted) goTo(context, '/dashboard');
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
    return AppScaffold(
      titleWidget: Row(children: [
        Expanded(child: Text('STEP 2 OF 3', style: TText.lab(p))),
        TextButton(onPressed: () => goTo(context, '/dashboard'), child: Text('Skip', style: TextStyle(color: p.ac, fontWeight: FontWeight.w800))),
      ]),
      dock: TButton(_saving ? 'Preparing workspace…' : 'Open my workspace', loading: _saving, onPressed: _finish),
      children: [
        Row(children: [
          const Expanded(child: TProgressBar(value: 1)),
          const SizedBox(width: 6),
          const Expanded(child: TProgressBar(value: 0.6)),
          const SizedBox(width: 6),
          const Expanded(child: TProgressBar(value: 0)),
        ]),
        Text('Make it yours', style: TText.h1(p)),
        Text('Pick a theme. You can change every colour later.', style: TText.body(p).copyWith(color: p.mu)),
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
                  Container(width: 24, height: 24, decoration: BoxDecoration(color: hexColor(preset.accent), borderRadius: BorderRadius.circular(8))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(preset.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: preset.mode == 'light' ? const Color(0xFF111111) : Colors.white, fontWeight: FontWeight.w800))),
                ]),
              ),
          ],
        ),
        TCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Add starter checklist', style: TText.b(p)), Text('Creates a sample project & task', style: TText.sm(p))])),
            TSwitch(value: _seed, onChanged: (v) => setState(() => _seed = v)),
          ]),
        ),
        const SectionHeader('Connect an AI', action: 'Optional'),
        ListCard(children: [
          ListRow(icon: Icons.auto_awesome_rounded, title: 'Gemini / Google', subtitle: 'Free tier available', trailing: TButton('Connect', small: true, expand: false, onPressed: () => pushTo(context, '/ai/connect/gemini'))),
          ListRow(icon: Icons.bolt_rounded, title: 'Groq (Llama / Whisper)', subtitle: 'Fast free tier + voice', trailing: TButton('Connect', kind: BtnKind.dark, small: true, expand: false, onPressed: () => pushTo(context, '/ai/connect/groq'))),
          ListRow(icon: Icons.hub_rounded, title: 'Claude / OpenAI', subtitle: 'Bring your own key', trailing: TButton('Browse', kind: BtnKind.dark, small: true, expand: false, onPressed: () => pushTo(context, '/ai/connections'))),
        ]),
      ],
    );
  }
}

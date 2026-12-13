import 'package:flutter/material.dart';

import '../state/theme_state.dart';
import 'common.dart';

void showLegalSheet(BuildContext context, {bool privacyFirst = false}) {
  final p = context.palR;
  showTSheet(
    context,
    title: privacyFirst ? 'Privacy Policy & Terms' : 'Terms & Privacy Policy',
    builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('1. Your Data & Ownership', style: TText.b(p)),
      const SizedBox(height: 4),
      Text('All tasks, projects, notes, calendar events, and files you create in Taskora belong to you and are synced securely via Supabase with Row Level Security.', style: TText.sm(p)),
      const SizedBox(height: 12),
      Text('2. AI Providers & API Keys', style: TText.b(p)),
      const SizedBox(height: 4),
      Text('Bring-your-own-key credentials are encrypted server-side with AES-GCM. AI actions require your approval unless you switch to Trusted Mode in AI Permissions.', style: TText.sm(p)),
      const SizedBox(height: 12),
      Text('3. Account Deletion & Export', style: TText.b(p)),
      const SizedBox(height: 4),
      Text('You can permanently delete your account and associated workspace data at any time from Settings → Privacy & data.', style: TText.sm(p)),
      const SizedBox(height: 16),
      TButton('Close', small: true, onPressed: () => Navigator.pop(ctx)),
    ]),
  );
}

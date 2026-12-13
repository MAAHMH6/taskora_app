import 'package:flutter/material.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Global toast (floating SnackBar). tone: info | ok | er | wn
void showToast(String message, {String tone = 'info'}) {
  final m = messengerKey.currentState;
  if (m == null) return;
  final color = switch (tone) {
    'ok' => const Color(0xFF4ADE80),
    'er' => const Color(0xFFF87171),
    'wn' => const Color(0xFFFBBF24),
    _ => const Color(0xFFC5F45B),
  };
  final icon = switch (tone) {
    'ok' => Icons.check_circle_rounded,
    'er' => Icons.error_rounded,
    'wn' => Icons.warning_rounded,
    _ => Icons.info_rounded,
  };
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
    backgroundColor: const Color(0xFF1C1C1C),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: color.withValues(alpha: 0.5))),
    duration: const Duration(milliseconds: 2600),
    content: Row(children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
    ]),
  ));
}

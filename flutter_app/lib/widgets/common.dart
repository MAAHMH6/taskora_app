import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../sound.dart';
import '../state/theme_state.dart';

export 'toast.dart';

// ------------------------------------------------------------------ helpers
String fmtShortDate(DateTime? d) {
  if (d == null) return 'No date';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  if (diff > 1 && diff < 7) return DateFormat('EEEE').format(d);
  return DateFormat('d MMM').format(d);
}

String fmtTime(DateTime d) => DateFormat('HH:mm').format(d);
String fmtDateTime(DateTime d) => '${fmtShortDate(d)} · ${fmtTime(d)}';
String fmtAgo(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('d MMM').format(d);
}

String priorityTone(String p) => switch (p) { 'urgent' => 'er', 'high' => 'wn', 'medium' => 'bl', _ => 'default' };
String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Push a detail route (keeps back stack).
void pushTo(BuildContext context, String location) {
  Sfx.play('tap');
  context.push(location);
}

/// Replace current location (tab-level navigation).
void goTo(BuildContext context, String location) {
  Sfx.play('tab_switch');
  context.go(location);
}

void goBack(BuildContext context, [String fallback = '/dashboard']) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

List<Widget> gapped(List<Widget> children, double gap) {
  final out = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    if (i > 0) out.add(SizedBox(height: gap));
    out.add(children[i]);
  }
  return out;
}

// ------------------------------------------------------------------ text styles
class TText {
  static TextStyle h1(Palette p) => TextStyle(fontSize: 30 * p.fontScale, fontWeight: FontWeight.w700, letterSpacing: -0.75, color: p.tx, height: 1.12);
  static TextStyle h2(Palette p) => TextStyle(fontSize: 20 * p.fontScale, fontWeight: FontWeight.w700, letterSpacing: -0.35, color: p.tx, height: 1.2);
  static TextStyle b(Palette p) => TextStyle(fontSize: 16 * p.fontScale, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: p.tx);
  static TextStyle body(Palette p) => TextStyle(fontSize: 15.5 * p.fontScale, fontWeight: FontWeight.w400, color: p.tx, height: 1.45);
  static TextStyle sm(Palette p) => TextStyle(fontSize: 13.5 * p.fontScale, fontWeight: FontWeight.w500, color: p.mu, height: 1.35);
  static TextStyle lab(Palette p) => TextStyle(fontSize: 11.5 * p.fontScale, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: p.mu);
}

// ------------------------------------------------------------------ pressable wrapper (scale on press)
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.97});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeState>();
    if (widget.onTap == null && widget.onLongPress == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: t.motion(120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ------------------------------------------------------------------ card
class TCard extends StatelessWidget {
  const TCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
    this.onTap,
    this.onLongPress,
    this.highlight = false,
    this.glass = false,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool highlight;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = highlight
        ? p.ac
        : glass
            ? (color ?? p.s1).withValues(alpha: p.dark ? 0.62 : 0.74)
            : (color ?? p.s1);
    final edge = highlight
        ? p.ac
        : glass
            ? (borderColor ?? (p.dark ? Colors.white.withValues(alpha: 0.11) : Colors.white.withValues(alpha: 0.72)))
            : (borderColor ?? p.line);

    Widget box = AnimatedContainer(
      duration: context.read<ThemeState>().motion(200),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(p.pad),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(p.r),
        border: Border.all(color: edge, width: glass ? 1.1 : 1),
        boxShadow: [
          if (!highlight)
            BoxShadow(
              color: Colors.black.withValues(alpha: p.dark ? 0.16 : 0.045),
              blurRadius: glass ? 22 : 12,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: DefaultTextStyle.merge(style: TextStyle(color: highlight ? p.onac : p.tx), child: child),
    );
    if (glass && !highlight) {
      box = ClipRRect(
        borderRadius: BorderRadius.circular(p.r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: box,
        ),
      );
    }
    if (onTap == null && onLongPress == null) return box;
    return Pressable(onTap: onTap, onLongPress: onLongPress, scale: 0.985, child: box);
  }
}

// ------------------------------------------------------------------ tag
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.tone = 'default', this.onTap});
  final String text;
  final String tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = tone == 'default' ? p.mu : p.tone(tone);
    final w = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tone == 'default' ? p.s2 : c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text, style: TextStyle(color: tone == 'default' ? p.mu : c, fontSize: 11.5, fontWeight: FontWeight.w800)),
    );
    return onTap == null ? w : Pressable(onTap: onTap, child: w);
  }
}

// ------------------------------------------------------------------ buttons
enum BtnKind { primary, dark, ghost, danger }

class GoogleLogoIcon extends StatelessWidget {
  const GoogleLogoIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: CustomPaint(painter: _GoogleGPainter()));
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.21;
    final rect = Rect.fromCircle(center: Offset(s / 2, s / 2), radius: (s - stroke) / 2);

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    canvas.drawArc(rect, -2.55, 1.85, false, arcPaint(const Color(0xFFEA4335)));
    // Yellow left arc
    canvas.drawArc(rect, 2.55, 1.18, false, arcPaint(const Color(0xFFFBBC05)));
    // Green bottom arc
    canvas.drawArc(rect, 0.72, 1.83, false, arcPaint(const Color(0xFF34A853)));
    // Blue right arc
    canvas.drawArc(rect, -0.10, 0.85, false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset(s * 0.50, s * 0.50), Offset(s * 0.96, s * 0.50), barPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TButton extends StatelessWidget {
  const TButton(this.label, {super.key, this.onPressed, this.icon, this.leading, this.kind = BtnKind.primary, this.loading = false, this.small = false, this.expand = true});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final BtnKind kind;
  final bool loading;
  final bool small;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final disabled = onPressed == null || loading;
    final (bg, fg, border) = switch (kind) {
      BtnKind.primary => (p.ac, p.onac, p.ac),
      BtnKind.dark => (p.s2, p.tx, p.line),
      BtnKind.ghost => (Colors.transparent, p.tx, p.dark ? const Color(0xFF3A3A3A) : const Color(0xFFD0D0C8)),
      BtnKind.danger => (p.er.withValues(alpha: 0.12), p.er, p.er.withValues(alpha: 0.4)),
    };
    final h = small ? 40.0 : 54.0;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
        else if (leading != null)
          leading!
        else if (icon != null)
          Icon(icon, size: small ? 17 : 20, color: fg),
        if ((loading || leading != null || icon != null) && label.isNotEmpty) const SizedBox(width: 10),
        if (label.isNotEmpty) Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: small ? 13.5 : 15.5))),
      ],
    );
    return Opacity(
      opacity: disabled && !loading ? 0.5 : 1,
      child: Pressable(
        onTap: disabled
            ? null
            : () {
                Sfx.play('tap');
                onPressed!();
              },
        scale: 0.96,
        child: Container(
          height: h,
          padding: EdgeInsets.symmetric(horizontal: small ? 14 : 20),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(small ? p.rSm : p.r * 0.9), border: Border.all(color: border)),
          child: content,
        ),
      ),
    );
  }
}

class TIconButton extends StatelessWidget {
  const TIconButton(this.icon, {super.key, this.onTap, this.badge = false, this.tooltip, this.filled = true});
  final IconData icon;
  final VoidCallback? onTap;
  final bool badge;
  final String? tooltip;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: tooltip,
      button: true,
      child: Pressable(
        onTap: onTap,
        scale: 0.9,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: filled ? p.s2 : Colors.transparent, borderRadius: BorderRadius.circular(14)),
          child: Stack(alignment: Alignment.center, children: [
            Icon(icon, color: p.tx, size: 22),
            if (badge)
              Positioned(top: 10, right: 11, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: p.ac, shape: BoxShape.circle))),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ checkbox
class TCheck extends StatelessWidget {
  const TCheck({super.key, required this.checked, required this.onTap, this.size = 24});
  final bool checked;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.read<ThemeState>();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AnimatedScale(
          scale: checked ? 1.0 : 0.94,
          duration: t.motion(200),
          curve: Curves.elasticOut,
          child: AnimatedContainer(
            duration: t.motion(180),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: checked ? p.ac : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: checked ? p.ac : p.mu.withValues(alpha: 0.6), width: 2),
            ),
            child: checked ? Icon(Icons.check_rounded, size: size * 0.7, color: p.onac) : null,
          ),
        ),
      ),
    );
  }
}

class TSwitch extends StatelessWidget {
  const TSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Switch(
      value: value,
      onChanged: (v) {
        Sfx.play('tap');
        onChanged(v);
      },
      activeThumbColor: p.onac,
      activeTrackColor: p.ac,
      inactiveThumbColor: p.mu,
      inactiveTrackColor: p.s3,
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    );
  }
}

// ------------------------------------------------------------------ inputs
class TInput extends StatelessWidget {
  const TInput({super.key, this.controller, this.hint, this.icon, this.obscure = false, this.maxLines = 1, this.minLines, this.keyboardType, this.onChanged, this.suffix, this.label, this.autofocus = false, this.onSubmitted, this.textInputAction});
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final bool obscure;
  final int? maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  final String? label;
  final bool autofocus;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final field = TextField(
      controller: controller,
      obscureText: obscure,
      maxLines: obscure ? 1 : maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      textInputAction: textInputAction,
      style: TextStyle(color: p.tx, fontWeight: FontWeight.w600, fontSize: 15 * p.fontScale),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.mu.withValues(alpha: 0.8), fontWeight: FontWeight.w500),
        prefixIcon: icon == null ? null : Icon(icon, color: p.mu, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: p.s1,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(p.rSm + 2), borderSide: BorderSide(color: p.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(p.rSm + 2), borderSide: BorderSide(color: p.ac, width: 1.6)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(p.rSm + 2), borderSide: BorderSide(color: p.line)),
      ),
    );
    if (label == null) return field;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8, left: 2), child: Text(label!, style: TText.sm(p).copyWith(color: p.tx))),
      field,
    ]);
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(padding: const EdgeInsets.only(bottom: 8, left: 2), child: Text(text, style: TText.sm(p).copyWith(color: p.tx)));
  }
}

/// Tappable field that looks like an input (for date/time/select pickers).
class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.text, this.icon, required this.onTap, this.placeholder = false});
  final String text;
  final IconData? icon;
  final VoidCallback onTap;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: p.s1, borderRadius: BorderRadius.circular(p.rSm + 2), border: Border.all(color: p.line)),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, color: p.mu, size: 20), const SizedBox(width: 10)],
          Expanded(child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(color: placeholder ? p.mu : p.tx, fontWeight: FontWeight.w600))),
          Icon(Icons.expand_more_rounded, color: p.mu),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ segmented / chips
class Seg<T> extends StatelessWidget {
  const Seg({super.key, required this.options, required this.value, required this.onChanged});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.read<ThemeState>();
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.s2, borderRadius: BorderRadius.circular(p.rSm + 2)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (o.$1 != value) {
                  Sfx.play('tab_switch');
                  onChanged(o.$1);
                }
              },
              child: AnimatedContainer(
                duration: t.motion(220),
                curve: Curves.easeOutCubic,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: o.$1 == value ? p.ac : Colors.transparent, borderRadius: BorderRadius.circular(p.rSm)),
                child: Text(o.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: o.$1 == value ? p.onac : p.mu)),
              ),
            ),
          ),
      ]),
    );
  }
}

class TChip extends StatelessWidget {
  const TChip(this.label, {super.key, required this.selected, required this.onTap, this.icon, this.count});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.read<ThemeState>();
    return Pressable(
      onTap: () {
        Sfx.play('tap');
        onTap();
      },
      scale: 0.94,
      child: AnimatedContainer(
        duration: t.motion(200),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: selected ? p.ac : p.s2, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: selected ? p.onac : p.tx), const SizedBox(width: 6)],
          Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: selected ? p.onac : p.tx)),
          if (count != null && count! > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: selected ? p.onac : p.ac, borderRadius: BorderRadius.circular(99)),
              child: Text('$count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: selected ? p.ac : p.onac)),
            ),
          ],
        ]),
      ),
    );
  }
}

class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [for (var i = 0; i < children.length; i++) Padding(padding: EdgeInsets.only(right: i == children.length - 1 ? 0 : 8), child: children[i])]),
    );
  }
}

// ------------------------------------------------------------------ list items
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Expanded(child: Text(title, style: TText.h2(p))),
        if (action != null) GestureDetector(onTap: onAction, child: Text(action!, style: TextStyle(color: p.ac, fontWeight: FontWeight.w800, fontSize: 13))),
      ]),
    );
  }
}

class LabelText extends StatelessWidget {
  const LabelText(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 4, left: 2), child: Text(text.toUpperCase(), style: TText.lab(context.pal)));
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 40, this.color, this.bg});
  final IconData icon;
  final double size;
  final Color? color;
  final Color? bg;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg ?? p.s2, borderRadius: BorderRadius.circular(p.rSm)),
      child: Icon(icon, color: color ?? p.ac, size: size * 0.5),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({super.key, this.icon, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.titleStyle, this.danger = false});
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final TextStyle? titleStyle;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        if (leading != null) ...[leading!, const SizedBox(width: 12)] else if (icon != null) ...[IconTile(icon!, color: danger ? p.er : null), const SizedBox(width: 12)],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle ?? TText.b(p).copyWith(color: danger ? p.er : p.tx)),
            if (subtitle != null && subtitle!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TText.sm(p))),
          ]),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!] else if (onTap != null) Icon(Icons.chevron_right_rounded, color: p.mu),
      ]),
    );
    if (onTap == null) return row;
    return Pressable(onTap: onTap, scale: 0.985, child: row);
  }
}

/// A card holding list rows separated by dividers.
class ListCard extends StatelessWidget {
  const ListCard({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(Divider(height: 1, thickness: 1, color: p.line));
      items.add(children[i]);
    }
    return TCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2), child: Column(children: items));
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.subtitle, this.icon = Icons.inbox_rounded, this.action});
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(children: [
        IconTile(icon, size: 52),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: TText.b(p)),
        if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(subtitle!, textAlign: TextAlign.center, style: TText.sm(p))),
        if (action != null) Padding(padding: const EdgeInsets.only(top: 14), child: action!),
      ]),
    );
  }
}

const defaultAvatars = <String, (IconData, Color, Color)>{
  'lime_bolt': (Icons.bolt_rounded, Color(0xFFC5F45B), Color(0xFF090909)),
  'ocean_wave': (Icons.water_drop_rounded, Color(0xFF38BDF8), Color(0xFF082F49)),
  'royal_crown': (Icons.workspace_premium_rounded, Color(0xFFA78BFA), Color(0xFF1E103C)),
  'sunset_orb': (Icons.wb_sunny_rounded, Color(0xFFFB923C), Color(0xFF331403)),
  'emerald_leaf': (Icons.eco_rounded, Color(0xFF4ADE80), Color(0xFF052E16)),
  'indigo_spark': (Icons.auto_awesome_rounded, Color(0xFF818CF8), Color(0xFF1E1B4B)),
  'coral_flame': (Icons.local_fire_department_rounded, Color(0xFFFB7185), Color(0xFF3B0718)),
  'mono_prism': (Icons.diamond_rounded, Color(0xFFE5E5EA), Color(0xFF090909)),
  'gold_trophy': (Icons.emoji_events_rounded, Color(0xFFFACC15), Color(0xFF291D00)),
  'mint_rocket': (Icons.rocket_launch_rounded, Color(0xFF2DD4BF), Color(0xFF042F2E)),
  'sky_cloud': (Icons.cloud_rounded, Color(0xFF60A5FA), Color(0xFF0F172A)),
  'violet_moon': (Icons.nightlight_round, Color(0xFFC084FC), Color(0xFF2E1065)),
  'amber_coffee': (Icons.local_cafe_rounded, Color(0xFFFBBF24), Color(0xFF271702)),
  'teal_compass': (Icons.explore_rounded, Color(0xFF14B8A6), Color(0xFF022C22)),
  'crimson_heart': (Icons.favorite_rounded, Color(0xFFF43F5E), Color(0xFF4C0519)),
  'slate_shield': (Icons.shield_rounded, Color(0xFF94A3B8), Color(0xFF0F172A)),
};

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.name, this.url, this.size = 40});
  final String? name;
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final parts = (name ?? 'U').trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.isEmpty ? 'U' : parts.take(2).map((s) => s[0].toUpperCase()).join();
    final u = url ?? '';
    Widget content;
    Color bg = p.ac;
    if (u.startsWith('avatar:')) {
      final key = u.substring(7);
      final preset = defaultAvatars[key];
      if (preset != null) {
        bg = preset.$2;
        content = Icon(preset.$1, size: size * 0.52, color: preset.$3);
      } else {
        content = Text(initials, style: TextStyle(color: p.onac, fontWeight: FontWeight.w800, fontSize: size * 0.36));
      }
    } else if (u.startsWith('data:image') && u.contains(',')) {
      try {
        final bytes = base64Decode(u.split(',').last);
        content = Image.memory(bytes, width: size, height: size, fit: BoxFit.cover);
      } catch (_) {
        content = Text(initials, style: TextStyle(color: p.onac, fontWeight: FontWeight.w800, fontSize: size * 0.36));
      }
    } else if (u.isNotEmpty) {
      content = Image.network(u, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Text(initials, style: TextStyle(color: p.onac, fontWeight: FontWeight.w800, fontSize: size * 0.36)));
    } else {
      content = Text(initials, style: TextStyle(color: p.onac, fontWeight: FontWeight.w800, fontSize: size * 0.36));
    }
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: content,
    );
  }
}

// ------------------------------------------------------------------ progress
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.pct, this.size = 92, this.stroke = 9, this.child, this.color, this.track});
  final double pct; // 0..100
  final double size;
  final double stroke;
  final Widget? child;
  final Color? color;
  final Color? track;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: pct.clamp(0, 100)),
      duration: context.read<ThemeState>().motion(700),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v / 100, color ?? p.ac, track ?? p.s3, stroke),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track, this.stroke);
  final double value;
  final Color color;
  final Color track;
  final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final bg = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, bg);
    if (value > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value || old.color != color || old.track != track;
}

class TProgressBar extends StatelessWidget {
  const TProgressBar({super.key, required this.value, this.color, this.height = 6});
  final double value; // 0..1
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: height,
        color: p.s3,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: context.read<ThemeState>().motion(600),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FractionallySizedBox(widthFactor: v, child: Container(color: color ?? p.ac)),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ entrance animation
/// Fades + slides children in with a stagger (staggered page entrance).
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    final t = context.read<ThemeState>();
    if (t.reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + math.min(index, 8) * 45),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: c)),
      child: child,
    );
  }
}

// ------------------------------------------------------------------ sheets & dialogs
Future<T?> showTSheet<T>(BuildContext context, {required String title, required Widget Function(BuildContext) builder}) {
  final p = context.palR;
  final radius = BorderRadius.vertical(top: Radius.circular(p.r + 6));
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: p.dark ? 0.56 : 0.34),
    builder: (ctx) => ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: p.s1.withValues(alpha: p.dark ? 0.88 : 0.94),
            borderRadius: radius,
            border: Border(top: BorderSide(color: p.dark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.8))),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.mu.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(9)))),
              Text(title, style: TText.h2(p)),
              const SizedBox(height: 16),
              builder(ctx),
            ]),
          ),
        ),
      ),
    ),
  );
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String confirm = 'Confirm', bool danger = false}) async {
  final p = context.palR;
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.s1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(p.r)),
      title: Text(title, style: TText.h2(p)),
      content: Text(message, style: TText.body(p).copyWith(color: p.mu)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: p.mu, fontWeight: FontWeight.w700))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirm, style: TextStyle(color: danger ? p.er : p.ac, fontWeight: FontWeight.w800))),
      ],
    ),
  );
  return res == true;
}

Future<DateTime?> pickDate(BuildContext context, {DateTime? initial}) {
  final now = DateTime.now();
  return showDatePicker(context: context, initialDate: initial ?? now, firstDate: DateTime(now.year - 3), lastDate: DateTime(now.year + 5));
}

Future<TimeOfDay?> pickTime(BuildContext context, {TimeOfDay? initial}) => showTimePicker(context: context, initialTime: initial ?? TimeOfDay.now());

// ------------------------------------------------------------------ scaffold + tab bar
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.tab,
    this.title,
    this.titleWidget,
    this.back = false,
    this.backTo,
    this.actions = const [],
    this.children,
    this.child,
    this.dock,
    this.fab,
    this.gap,
    this.padding,
    this.onRefresh,
  });

  final String? tab;
  final String? title;
  final Widget? titleWidget;
  final bool back;
  final String? backTo;
  final List<Widget> actions;
  final List<Widget>? children;
  final Widget? child;
  final Widget? dock;
  final Widget? fab;
  final double? gap;
  final EdgeInsets? padding;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final hasTop = title != null || titleWidget != null || back || actions.isNotEmpty;
    Widget body;
    final inShell = TaskoraShell.maybeOf(context) != null;
    if (child != null) {
      body = Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: child!));
    } else {
      final list = ListView(
        padding: padding ?? EdgeInsets.fromLTRB(20, hasTop ? 10 : 16, 20, (tab != null ? 24 : 32) + (dock != null ? 8 : 0) + (fab != null ? 70 : 0)),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          for (final (i, w) in gapped(children ?? const [], gap ?? p.gap).indexed) w is SizedBox ? w : FadeSlideIn(index: i ~/ 2, child: w),
        ],
      );
      final centered = Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: list));
      body = onRefresh == null ? centered : RefreshIndicator(color: p.ac, backgroundColor: p.s1, onRefresh: onRefresh!, child: centered);
    }
    return Scaffold(
      backgroundColor: p.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: tab == null && dock == null,
        child: Column(children: [
          if (hasTop)
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: p.bg.withValues(alpha: 0.82),
                    border: Border(bottom: BorderSide(color: p.line)),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Row(children: [
                          if (back) TIconButton(Icons.arrow_back_ios_new_rounded, tooltip: 'Back', onTap: () => goBack(context, backTo ?? '/dashboard')),
                          if (back) const SizedBox(width: 10),
                          Expanded(child: titleWidget ?? Text(title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TText.h2(p))),
                          for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(child: body),
          if (dock != null)
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
                  decoration: BoxDecoration(
                    color: p.bg.withValues(alpha: 0.82),
                    border: Border(top: BorderSide(color: p.dark ? Colors.white.withValues(alpha: 0.08) : p.line)),
                  ),
                  child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: dock)),
                ),
              ),
            ),
        ]),
      ),
      floatingActionButton: fab,
      bottomNavigationBar: (tab == null || inShell) ? null : TabNav(active: tab!),
    );
  }
}

class TFab extends StatelessWidget {
  const TFab({super.key, required this.onTap, this.icon = Icons.add_rounded, this.label});
  final VoidCallback onTap;
  final IconData icon;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: () {
        Sfx.play('tap');
        onTap();
      },
      scale: 0.9,
      child: Container(
        height: 58,
        padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 20),
        constraints: const BoxConstraints(minWidth: 58),
        decoration: BoxDecoration(
          color: p.ac,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: p.ac.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: p.onac, size: 26),
          if (label != null) ...[const SizedBox(width: 8), Text(label!, style: TextStyle(color: p.onac, fontWeight: FontWeight.w800))],
        ]),
      ),
    );
  }
}

class TabNav extends StatelessWidget {
  const TabNav({super.key, this.active = 'home', this.activeIndex, this.onSelect});
  final String active;
  final int? activeIndex;
  final ValueChanged<int>? onSelect;

  static const _tabs = [
    ('home', '/dashboard', Icons.grid_view_rounded, 'Home'),
    ('tasks', '/tasks', Icons.check_circle_outline_rounded, 'Tasks'),
    ('ai', '/assistant', Icons.auto_awesome_rounded, 'AI'),
    ('calendar', '/calendar', Icons.calendar_today_rounded, 'Calendar'),
    ('more', '/more', Icons.menu_rounded, 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.read<ThemeState>();
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: p.tabbar.withValues(alpha: p.dark ? 0.78 : 0.86),
            border: Border(top: BorderSide(color: p.dark ? Colors.white.withValues(alpha: 0.1) : p.line)),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
          child: SizedBox(
            height: 68,
            child: Row(children: [
              for (final (idx, tab) in _tabs.indexed)
                Expanded(
                  child: Builder(builder: (context) {
                    final selected = activeIndex != null ? activeIndex == idx : active == tab.$1;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (selected) return;
                        Sfx.play('tab_switch');
                        if (onSelect != null) {
                          onSelect!(idx);
                        } else {
                          goTo(context, tab.$2);
                        }
                      },
                      child: tab.$1 == 'ai'
                          ? Center(
                              child: AnimatedScale(
                                scale: selected ? 1.08 : 1,
                                duration: t.motion(240),
                                curve: Curves.easeOutBack,
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: p.ac,
                                    borderRadius: BorderRadius.circular(17),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.24), blurRadius: 16, offset: const Offset(0, 6))],
                                  ),
                                  child: Icon(tab.$3, color: p.onac, size: 25),
                                ),
                              ),
                            )
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              AnimatedScale(
                                scale: selected ? 1.12 : 1,
                                duration: t.motion(240),
                                curve: Curves.easeOutBack,
                                child: Icon(tab.$3, color: selected ? p.ac : p.mu, size: 23),
                              ),
                              const SizedBox(height: 4),
                              Text(tab.$4, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: selected ? p.ac : p.mu)),
                              const SizedBox(height: 3),
                              AnimatedContainer(
                                duration: t.motion(240),
                                curve: Curves.easeOutCubic,
                                width: selected ? 18 : 0,
                                height: 3,
                                decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(9)),
                              ),
                            ]),
                    );
                  }),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Persistent shell that keeps the footer/sidebar locked in place across tab switches.
class TaskoraShell extends InheritedWidget {
  const TaskoraShell({super.key, required this.currentIndex, required this.onSelect, required super.child});
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static TaskoraShell? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TaskoraShell>();

  @override
  bool updateShouldNotify(TaskoraShell oldWidget) => currentIndex != oldWidget.currentIndex;
}

class TaskoraShellView extends StatelessWidget {
  const TaskoraShellView({super.key, required this.currentIndex, required this.onSelect, required this.child});
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget child;

  static const _navItems = [
    (Icons.grid_view_rounded, 'Home'),
    (Icons.check_circle_outline_rounded, 'Tasks'),
    (Icons.auto_awesome_rounded, 'AI Assistant'),
    (Icons.calendar_today_rounded, 'Calendar'),
    (Icons.menu_rounded, 'Workspace'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final t = context.watch<ThemeState>();
    final wide = MediaQuery.of(context).size.width >= 760;

    final animatedBody = AnimatedSwitcher(
      duration: t.motion(220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (w, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1.0).animate(anim),
          child: w,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(currentIndex), child: child),
    );

    if (!wide) {
      return TaskoraShell(
        currentIndex: currentIndex,
        onSelect: onSelect,
        child: Scaffold(
          backgroundColor: p.bg,
          body: animatedBody,
          bottomNavigationBar: TabNav(activeIndex: currentIndex, onSelect: onSelect),
        ),
      );
    }

    return TaskoraShell(
      currentIndex: currentIndex,
      onSelect: onSelect,
      child: Scaffold(
        backgroundColor: p.bg,
        body: Row(children: [
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: 236,
                decoration: BoxDecoration(
                  color: p.tabbar.withValues(alpha: p.dark ? 0.85 : 0.9),
                  border: Border(right: BorderSide(color: p.line)),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(color: p.ac, borderRadius: BorderRadius.circular(9)),
                            child: Icon(Icons.bolt_rounded, color: p.onac, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Text('Taskora', style: TText.h2(p)),
                        ]),
                      ),
                      const SizedBox(height: 18),
                      for (final (idx, item) in _navItems.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Pressable(
                            onTap: () {
                              if (currentIndex != idx) {
                                Sfx.play('tab_switch');
                                onSelect(idx);
                              }
                            },
                            child: AnimatedContainer(
                              duration: t.motion(200),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                color: currentIndex == idx ? p.ac : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(children: [
                                Icon(item.$1, size: 20, color: currentIndex == idx ? p.onac : p.mu),
                                const SizedBox(width: 12),
                                Text(item.$2, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: currentIndex == idx ? p.onac : p.tx)),
                              ]),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Divider(color: p.line),
                      const SizedBox(height: 8),
                      _SidebarLink(Icons.search_rounded, 'Global Search', () => pushTo(context, '/search')),
                      _SidebarLink(Icons.work_outline_rounded, 'Workspace Packs', () => pushTo(context, '/packs')),
                      _SidebarLink(Icons.bolt_rounded, 'Automations', () => pushTo(context, '/automations')),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: animatedBody),
        ]),
      ),
    );
  }
}

class _SidebarLink extends StatelessWidget {
  const _SidebarLink(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(children: [
          Icon(icon, size: 18, color: p.mu),
          const SizedBox(width: 12),
          Text(label, style: TText.sm(p).copyWith(color: p.tx)),
        ]),
      ),
    );
  }
}

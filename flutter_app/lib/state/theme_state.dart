import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../sound.dart';

Color hexColor(String? hex, [Color fallback = const Color(0xFFC5F45B)]) {
  if (hex == null) return fallback;
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
  if (h.length != 6) return fallback;
  final v = int.tryParse(h, radix: 16);
  return v == null ? fallback : Color(0xFF000000 | v);
}

String colorHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Color contrastOn(Color c) => c.computeLuminance() > 0.45 ? const Color(0xFF090909) : Colors.white;

class ThemePreset {
  final String name;
  final String accent;
  final String bg;
  final String mode;
  const ThemePreset(this.name, this.accent, this.bg, this.mode);
}

const themePresets = <ThemePreset>[
  // 6 Dark Themes
  ThemePreset('Lime Noir', '#C5F45B', '#090909', 'dark'),
  ThemePreset('Ocean Blue', '#38BDF8', '#0A1628', 'dark'),
  ThemePreset('Purple Dream', '#A78BFA', '#15102A', 'dark'),
  ThemePreset('Forest', '#4ADE80', '#0B1D12', 'dark'),
  ThemePreset('Rose', '#FB7185', '#2A1118', 'dark'),
  ThemePreset('Cyber', '#00F5D4', '#0B1118', 'dark'),
  // 6 Light Themes (Equal Balance)
  ThemePreset('Minimal White', '#111111', '#FFFFFF', 'light'),
  ThemePreset('Cupertino Lime', '#5E8A00', '#F2F2F7', 'light'),
  ThemePreset('Sky Daylight', '#0284C7', '#F0F7FF', 'light'),
  ThemePreset('Lavender Mist', '#7C3AED', '#F6F3FF', 'light'),
  ThemePreset('Sage Paper', '#15803D', '#F2FAF4', 'light'),
  ThemePreset('Warm Sand', '#C2410C', '#FFF7F2', 'light'),
];

const accentSwatches = <String>['#C5F45B', '#38BDF8', '#A78BFA', '#4ADE80', '#FB7185', '#FB923C', '#00F5D4', '#FACC15', '#0284C7', '#7C3AED', '#15803D', '#111111'];

/// Design tokens resolved from the active theme.
class Palette {
  final bool dark;
  final Color bg, s1, s2, s3, line, tx, mu, ac, onac, ok, wn, er, bl, pu, tabbar;
  final double r, rSm, pad, gap, fontScale;

  const Palette({
    required this.dark,
    required this.bg,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.line,
    required this.tx,
    required this.mu,
    required this.ac,
    required this.onac,
    required this.tabbar,
    this.ok = const Color(0xFF4ADE80),
    this.wn = const Color(0xFFFBBF24),
    this.er = const Color(0xFFF87171),
    this.bl = const Color(0xFF38BDF8),
    this.pu = const Color(0xFFA78BFA),
    this.r = 18,
    this.rSm = 12,
    this.pad = 16,
    this.gap = 14,
    this.fontScale = 1,
  });

  Color tone(String tone) {
    switch (tone) {
      case 'ac':
        return ac;
      case 'er':
        return er;
      case 'wn':
        return wn;
      case 'ok':
        return ok;
      case 'bl':
        return bl;
      case 'pu':
        return pu;
      default:
        return mu;
    }
  }
}

class ThemeState extends ChangeNotifier {
  String presetName = 'Lime Noir';
  String accentHex = '#C5F45B';
  String mode = 'dark';
  String density = 'comfortable';
  String corners = 'rounded';
  String fontScale = 'medium';
  bool reduceMotion = false;
  bool soundEnabled = true;
  String? _uid;

  Palette get palette {
    final dark = mode != 'light';
    final ac = hexColor(accentHex);
    final radius = corners == 'sharp' ? 10.0 : corners == 'pill' ? 26.0 : 20.0;
    final pad = density == 'compact' ? 12.0 : density == 'spacious' ? 20.0 : 16.0;
    final scale = fontScale == 'small' ? 0.94 : fontScale == 'large' ? 1.08 : 1.0;
    if (dark) {
      return Palette(
        dark: true,
        bg: const Color(0xFF090909),
        s1: const Color(0xFF161618),
        s2: const Color(0xFF222226),
        s3: const Color(0xFF2C2C30),
        line: const Color(0x16FFFFFF),
        tx: Colors.white,
        mu: const Color(0xFF98989F),
        ac: ac,
        onac: contrastOn(ac),
        tabbar: const Color(0xFF111113),
        r: radius,
        rSm: (radius - 6).clamp(6, 20).toDouble(),
        pad: pad,
        gap: pad - 2,
        fontScale: scale,
      );
    }
    return Palette(
      dark: false,
      bg: const Color(0xFFF2F2F7),
      s1: Colors.white,
      s2: const Color(0xFFE5E5EA),
      s3: const Color(0xFFD1D1D6),
      line: const Color(0x14090909),
      tx: const Color(0xFF090909),
      mu: const Color(0xFF6C6C70),
      ac: ac,
      onac: contrastOn(ac),
      tabbar: Colors.white,
      r: radius,
      rSm: (radius - 6).clamp(6, 20).toDouble(),
      pad: pad,
      gap: pad - 2,
      fontScale: scale,
    );
  }

  Duration motion(int ms) => reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  Future<void> loadLocal() async {
    try {
      final p = await SharedPreferences.getInstance();
      presetName = p.getString('t_preset') ?? presetName;
      accentHex = p.getString('t_accent') ?? accentHex;
      mode = p.getString('t_mode') ?? mode;
      density = p.getString('t_density') ?? density;
      corners = p.getString('t_corners') ?? corners;
      fontScale = p.getString('t_font') ?? fontScale;
      reduceMotion = p.getBool('t_reduce') ?? reduceMotion;
      soundEnabled = p.getBool('t_sound') ?? soundEnabled;
      Sfx.enabled = soundEnabled;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _saveLocal() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('t_preset', presetName);
      await p.setString('t_accent', accentHex);
      await p.setString('t_mode', mode);
      await p.setString('t_density', density);
      await p.setString('t_corners', corners);
      await p.setString('t_font', fontScale);
      await p.setBool('t_reduce', reduceMotion);
      await p.setBool('t_sound', soundEnabled);
    } catch (_) {}
  }

  Future<void> loadUser(String uid) async {
    _uid = uid;
    try {
      final row = await Supabase.instance.client.from('user_themes').select().eq('user_id', uid).maybeSingle();
      if (row != null) {
        presetName = row['preset_name']?.toString() ?? presetName;
        accentHex = row['accent_color']?.toString() ?? accentHex;
        final m = row['mode']?.toString();
        mode = (m == 'light') ? 'light' : 'dark';
        density = row['density']?.toString() ?? density;
        corners = row['corners']?.toString() ?? corners;
        fontScale = row['font_scale']?.toString() ?? fontScale;
        reduceMotion = row['reduce_motion'] == true;
        await _saveLocal();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('theme load failed: $e');
    }
  }

  void update(void Function(ThemeState t) fn) {
    fn(this);
    Sfx.enabled = soundEnabled;
    notifyListeners();
    _saveLocal();
  }

  void applyPreset(ThemePreset p) {
    update((t) {
      t.presetName = p.name;
      t.accentHex = p.accent;
      t.mode = p.mode;
    });
  }

  Future<String?> saveRemote() async {
    await _saveLocal();
    if (_uid == null) return null;
    final pal = palette;
    try {
      await Supabase.instance.client.from('user_themes').upsert({
        'user_id': _uid,
        'mode': mode,
        'preset_name': presetName,
        'primary_color': accentHex,
        'accent_color': accentHex,
        'button_color': accentHex,
        'highlight_color': accentHex,
        'background_color': colorHex(pal.bg),
        'card_background': colorHex(pal.s1),
        'secondary_color': colorHex(pal.s2),
        'sidebar_color': pal.dark ? '#0E0E0E' : '#EFEFE9',
        'text_color': colorHex(pal.tx),
        'border_color': colorHex(pal.line),
        'density': density,
        'corners': corners,
        'font_scale': fontScale,
        'reduce_motion': reduceMotion,
      }, onConflict: 'user_id');
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  void reset() {
    update((t) {
      t.presetName = 'Lime Noir';
      t.accentHex = '#C5F45B';
      t.mode = 'dark';
      t.density = 'comfortable';
      t.corners = 'rounded';
      t.fontScale = 'medium';
      t.reduceMotion = false;
    });
  }
}

ThemeData buildTheme(Palette p) {
  final base = p.dark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  final text = GoogleFonts.manropeTextTheme(base.textTheme).apply(bodyColor: p.tx, displayColor: p.tx);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: p.ac,
      onPrimary: p.onac,
      secondary: p.ac,
      surface: p.s1,
      onSurface: p.tx,
      error: p.er,
    ),
    textTheme: text,
    dividerColor: p.line,
    splashFactory: InkSparkle.splashFactory,
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.s1, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(backgroundColor: p.s1, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(backgroundColor: p.s2, contentTextStyle: TextStyle(color: p.tx, fontWeight: FontWeight.w700)),
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.ac, selectionColor: p.ac.withValues(alpha: 0.3), selectionHandleColor: p.ac),
    datePickerTheme: DatePickerThemeData(backgroundColor: p.s1, surfaceTintColor: Colors.transparent),
    timePickerTheme: TimePickerThemeData(backgroundColor: p.s1),
  );
}

extension PaletteX on BuildContext {
  /// Palette for use inside build methods (listens to theme changes).
  Palette get pal => watch<ThemeState>().palette;

  /// Palette for use in callbacks (does not listen).
  Palette get palR => read<ThemeState>().palette;
}

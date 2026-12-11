import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Uygulamanın renkleri. Her rengin tek anlamı var: yeşil ana renk ve kalori, mavi su ve
/// dinlenme, mor protein, turuncu karbonhidrat, kardiyo ve hedef çizgisi.
class FitColors {
  final Color bg, card, ink, mute, track, green, onGreen, greenText, greenSoft, violet, amber, blue, onBlue;
  final Color hero, onHero, onHeroMute, heroBtn, heroCta, onHeroCta, coach, onCoach;
  const FitColors({
    required this.bg,
    required this.card,
    required this.ink,
    required this.mute,
    required this.track,
    required this.green,
    required this.onGreen,
    required this.greenText,
    required this.greenSoft,
    required this.violet,
    required this.amber,
    required this.blue,
    required this.onBlue,
    required this.hero,
    required this.onHero,
    required this.onHeroMute,
    required this.heroBtn,
    required this.heroCta,
    required this.onHeroCta,
    required this.coach,
    required this.onCoach,
  });

  static const light = FitColors(
    bg: Color(0xFFEEF2EF),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF10201A),
    mute: Color(0xFF55625B),
    track: Color(0xFFDFE6E1),
    green: Color(0xFF12803F),
    onGreen: Color(0xFFFFFFFF),
    greenText: Color(0xFF0F6B36),
    greenSoft: Color(0xFFDDEFE4),
    violet: Color(0xFF7440C9),
    amber: Color(0xFFB4540A),
    blue: Color(0xFF1D62D6),
    onBlue: Color(0xFFFFFFFF),
    hero: Color(0xFF0F3D26),
    onHero: Color(0xFFFFFFFF),
    onHeroMute: Color(0xFFBFDCCB),
    heroBtn: Color(0xFF1C5237),
    heroCta: Color(0xFF4BE08D),
    onHeroCta: Color(0xFF06210F),
    coach: Color(0xFFFBE9D3),
    onCoach: Color(0xFF8A3F06),
  );

  static const dark = FitColors(
    bg: Color(0xFF0D1411),
    card: Color(0xFF17211C),
    ink: Color(0xFFEAF2ED),
    mute: Color(0xFFA6B6AD),
    track: Color(0xFF2A3730),
    green: Color(0xFF3DDC84),
    onGreen: Color(0xFF06210F),
    greenText: Color(0xFF3DDC84),
    greenSoft: Color(0xFF1C3A2A),
    violet: Color(0xFFB79CFF),
    amber: Color(0xFFFFB45C),
    blue: Color(0xFF6FA8FF),
    onBlue: Color(0xFF04152F),
    hero: Color(0xFF12432A),
    onHero: Color(0xFFF1FAF4),
    onHeroMute: Color(0xFFBFDCCB),
    heroBtn: Color(0xFF1C5A3A),
    heroCta: Color(0xFF3DDC84),
    onHeroCta: Color(0xFF06210F),
    coach: Color(0xFF3A2A10),
    onCoach: Color(0xFFFFC784),
  );

  static FitColors of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;
}

/// Antrenman modunun her zaman koyu renkleri.
class GymColors {
  static const bg = Color(0xFF0B1F15), box = Color(0xFF143524), track = Color(0xFF1C4530), done = Color(0xFF1F6B43);
  static const ink = Color(0xFFF1FAF4), mute = Color(0xFFA9C9B7), green = Color(0xFF4BE08D), onGreen = Color(0xFF06210F);
  static const blue = Color(0xFF6FA8FF), gold = Color(0xFFFFC784), onGold = Color(0xFF2A1600);
}

const _body = TextStyle(fontWeight: FontWeight.w500);

ThemeData fitTheme(Brightness b) {
  final c = b == Brightness.dark ? FitColors.dark : FitColors.light;
  final cs = ColorScheme.fromSeed(seedColor: const Color(0xFF12803F), brightness: b).copyWith(
    primary: c.green,
    onPrimary: c.onGreen,
    primaryContainer: c.greenSoft,
    onPrimaryContainer: c.ink,
    secondaryContainer: c.greenSoft,
    onSecondaryContainer: c.ink,
    surface: c.bg,
    onSurface: c.ink,
    onSurfaceVariant: c.mute,
    surfaceContainerLowest: c.card,
    surfaceContainerLow: c.card,
    surfaceContainer: c.card,
    surfaceContainerHigh: c.card,
    surfaceContainerHighest: c.track,
    outline: b == Brightness.dark ? const Color(0xFF7C8D83) : const Color(0xFF728078),
    outlineVariant: c.track,
  );
  final btn = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const label = TextStyle(fontFamily: 'Barlow', fontSize: 16, fontWeight: FontWeight.w600);
  return ThemeData(
    colorScheme: cs,
    useMaterial3: true,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: c.bg,
    // Barlow küçük boyda ince kalıyor; gövde yazısı bir ton kalın
    textTheme: const TextTheme(bodyLarge: _body, bodyMedium: _body, bodySmall: _body),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: TextStyle(fontFamily: 'Barlow', fontSize: 22, fontWeight: FontWeight.w700, color: c.ink),
    ),
    // İpucu metni (ör. hedef tekrar) girilmiş değerle karışmasın
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: .55)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cs.outline.withValues(alpha: .6)),
      ),
    ),
    cardTheme: const CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24)))),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: btn, minimumSize: const Size(48, 48), textStyle: label),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: btn, minimumSize: const Size(48, 48), textStyle: label),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: btn, textStyle: label, foregroundColor: c.greenText),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(fontFamily: 'Barlow', fontSize: 15, color: c.bg),
      actionTextColor: b == Brightness.dark ? const Color(0xFF0F6B36) : const Color(0xFF4BE08D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card,
      indicatorColor: c.greenSoft,
      iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(color: st.contains(WidgetState.selected) ? c.greenText : c.mute)),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (st) => TextStyle(
          fontFamily: 'Barlow',
          fontSize: 12,
          letterSpacing: 0,
          fontWeight: st.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: st.contains(WidgetState.selected) ? c.greenText : c.mute,
        ),
      ),
    ),
  );
}

/// Büyük rakamlar için dar, sportif yazı.
TextStyle numStyle(double size, {Color? color, FontWeight weight = FontWeight.w700}) =>
    TextStyle(fontFamily: 'BarlowCondensed', fontSize: size, fontWeight: weight, height: 1, color: color, fontFeatures: const [FontFeature.tabularFigures()]);

// ---------- Hareket ----------

/// Hızlı başlayıp yumuşak duran eğri; tüm animasyonlarda ortak.
const fitEase = Cubic(0.22, 1, 0.36, 1);

/// Telefonda animasyonlar kapalıysa süre sıfırdır.
Duration motion(BuildContext c, int ms) => MediaQuery.disableAnimationsOf(c) ? Duration.zero : Duration(milliseconds: ms);

/// Değişince eski değerden yenisine sayan rakam.
class CountUp extends StatelessWidget {
  final num value;
  final String Function(double v) format;
  final TextStyle? style;
  final int ms;
  const CountUp(this.value, this.format, {super.key, this.style, this.ms = 700});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: motion(context, ms),
    curve: fitEase,
    builder: (_, v, _) => Text(format(v), style: style),
  );
}

/// Dolan halka. [inner] verilirse içine ikinci, ince bir halka çizilir.
class Ring extends StatelessWidget {
  final double value, size, stroke;
  final double? inner;
  final Color color, track;
  final Color? innerColor;
  final Widget? child;
  final String? label;
  const Ring({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.size = 168,
    this.stroke = 14,
    this.inner,
    this.innerColor,
    this.child,
    this.label,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: motion(context, 900),
        curve: fitEase,
        builder: (c, a, _) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (inner ?? 0).clamp(0, 1)),
          duration: motion(c, 900),
          curve: fitEase,
          builder: (_, b, _) => CustomPaint(
            painter: _RingPainter(a, inner == null ? null : b, stroke, color, innerColor ?? color, track),
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  final double a, stroke;
  final double? b;
  final Color color, innerColor, track;
  _RingPainter(this.a, this.b, this.stroke, this.color, this.innerColor, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    void arc(double r, double w, double v, Color c) {
      final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, 0, math.pi * 2, false, pen..color = track);
      if (v > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, pen..color = c);
    }

    final r = size.shortestSide / 2 - stroke / 2 - 1;
    arc(r, stroke, a, color);
    if (b != null) arc(r - stroke - 2, stroke * .57, b!, innerColor);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.a != a || o.b != b || o.color != color || o.track != track;
}

/// Koyu yeşil vurgulu kart.
class HeroCard extends StatelessWidget {
  final List<Widget> children;
  const HeroCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = FitColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: t.hero, borderRadius: BorderRadius.circular(24)),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: t.onHero, fontSize: 15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

/// [HeroCard] içindeki parlak ana düğme.
class HeroButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  const HeroButton(this.text, {super.key, this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final t = FitColors.of(context);
    final style = FilledButton.styleFrom(
      backgroundColor: t.heroCta,
      foregroundColor: t.onHeroCta,
      minimumSize: const Size.fromHeight(52),
      textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 17, fontWeight: FontWeight.w700),
    );
    return icon == null
        ? FilledButton(
            style: style,
            onPressed: onPressed,
            child: Text(text, textAlign: TextAlign.center),
          )
        : FilledButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(text, textAlign: TextAlign.center),
          );
  }
}

/// Ekrana yumuşakça yerleşen içerik (saydamlık + hafif yükselme).
class Enter extends StatelessWidget {
  final Widget child;
  final int delay;
  const Enter({super.key, required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final total = 380 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: fitEase),
      builder: (_, v, ch) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: ch),
      ),
      child: child,
    );
  }
}

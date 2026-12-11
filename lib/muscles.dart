import 'package:flutter/material.dart';

import 'widgets.dart';

/// Kas adları (gösterim için).
const muscleNames = {
  'gogus': 'Göğüs',
  'omuz': 'Ön omuz',
  'arkaomuz': 'Arka omuz',
  'biceps': 'Pazı (biceps)',
  'triceps': 'Arka kol (triceps)',
  'onkol': 'Ön kol',
  'karin': 'Karın',
  'oblik': 'Yan karın',
  'trapez': 'Trapez',
  'sirt': 'Sırt (kanat)',
  'bel': 'Bel',
  'kalca': 'Kalça',
  'onbacak': 'Ön bacak',
  'arkabacak': 'Arka bacak',
  'baldir': 'Baldır',
};

/// Hareket -> (ana kaslar, yardımcı kaslar)
const exerciseMuscles = <String, (List<String>, List<String>)>{
  'goblet': (['onbacak', 'kalca'], ['arkabacak', 'karin', 'bel']),
  'legpress': (['onbacak', 'kalca'], ['arkabacak', 'baldir']),
  'rdl': (['arkabacak', 'kalca'], ['bel', 'onkol']),
  'legcurl': (['arkabacak'], ['baldir']),
  'legext': (['onbacak'], []),
  'calf': (['baldir'], []),
  'dbbench': (['gogus'], ['omuz', 'triceps']),
  'chestpress': (['gogus'], ['omuz', 'triceps']),
  'pushup': (['gogus'], ['omuz', 'triceps', 'karin']),
  'kneepushup': (['gogus'], ['omuz', 'triceps']),
  'latpull': (['sirt'], ['biceps', 'arkaomuz']),
  'cablerow': (['sirt', 'trapez'], ['biceps', 'arkaomuz']),
  'dbrow': (['sirt'], ['biceps', 'arkaomuz', 'trapez']),
  'pullup': (['sirt'], ['biceps', 'onkol', 'karin']),
  'ohp': (['omuz'], ['triceps', 'trapez']),
  'latraise': (['omuz'], ['trapez']),
  'facepull': (['arkaomuz'], ['trapez']),
  'curl': (['biceps'], ['onkol']),
  'pushdown': (['triceps'], []),
  'chairdip': (['triceps'], ['gogus', 'omuz']),
  'bwsquat': (['onbacak', 'kalca'], ['arkabacak']),
  'lunge': (['onbacak', 'kalca'], ['arkabacak', 'baldir']),
  'bridge': (['kalca'], ['arkabacak', 'bel']),
  'hipthrust': (['kalca'], ['arkabacak']),
  'plank': (['karin'], ['oblik', 'omuz']),
  'deadbug': (['karin'], ['oblik']),
  'crunch': (['karin'], ['oblik']),
  'birddog': (['bel'], ['kalca', 'karin']),
  'superman': (['bel'], ['kalca', 'arkaomuz']),
  'climber': (['karin'], ['omuz', 'onbacak']),
  'jack': (['onbacak', 'baldir'], ['omuz']),
  'walk': (['onbacak', 'baldir'], ['kalca', 'arkabacak']),
  'bbsquat': (['onbacak', 'kalca'], ['arkabacak', 'bel', 'karin']),
  'deadlift': (['arkabacak', 'kalca', 'bel'], ['trapez', 'sirt', 'onkol']),
  'bbbench': (['gogus'], ['omuz', 'triceps']),
};

/// Önden ve arkadan şematik vücut; ana kaslar koyu, yardımcılar açık renkte.
class MuscleMap extends StatelessWidget {
  final List<String> primary, secondary;
  final double height;
  const MuscleMap({super.key, required this.primary, required this.secondary, this.height = 220});

  factory MuscleMap.forExercise(String id, {double height = 220}) {
    final m = exerciseMuscles[id] ?? (const <String>[], const <String>[]);
    return MuscleMap(primary: m.$1, secondary: m.$2, height: height);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final painter = _BodyPainter(
      primary: primary.toSet(),
      secondary: secondary.toSet(),
      body: cs.surfaceContainerHighest,
      idle: cs.outlineVariant,
      outline: cs.outline.withValues(alpha: .6),
    );
    Widget figure(String label, bool back) => Expanded(
          child: Column(children: [
            SizedBox(height: height, child: CustomPaint(painter: painter.side(back), size: Size.infinite)),
            const SizedBox(height: 4),
            Muted(label, size: 12),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [figure('Önden', false), figure('Arkadan', true)]),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final m in primary) _chip(muscleNames[m] ?? m, accent, true),
        for (final m in secondary) _chip(muscleNames[m] ?? m, accent.withValues(alpha: .45), false),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        _dot(accent),
        const Muted(' Ana kas   ', size: 11),
        _dot(accent.withValues(alpha: .45)),
        const Muted(' Yardımcı kas', size: 11),
      ]),
    ]);
  }

  Widget _dot(Color c) => Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle));

  Widget _chip(String t, Color c, bool strong) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: c.withValues(alpha: strong ? .9 : .35), borderRadius: BorderRadius.circular(99)),
        child: Text(t, style: TextStyle(fontSize: 12, fontWeight: strong ? FontWeight.w700 : FontWeight.w500, color: strong ? Colors.black : null)),
      );
}

class _BodyPainter extends CustomPainter {
  final Set<String> primary, secondary;
  final Color body, idle, outline;
  final bool back;
  _BodyPainter({required this.primary, required this.secondary, required this.body, required this.idle, required this.outline, this.back = false});

  _BodyPainter side(bool b) => _BodyPainter(primary: primary, secondary: secondary, body: body, idle: idle, outline: outline, back: b);

  Color _c(String m) => primary.contains(m) ? accent : (secondary.contains(m) ? accent.withValues(alpha: .45) : idle);

  @override
  void paint(Canvas canvas, Size size) {
    // 100 x 220 birimlik çizim alanı, ortalanır
    final k = (size.height / 220).clamp(0, size.width / 100).toDouble();
    canvas.translate((size.width - 100 * k) / 2, (size.height - 220 * k) / 2);
    canvas.scale(k);

    final bodyP = Paint()..color = body;
    final lineP = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    void shape(RRect r) {
      canvas.drawRRect(r, bodyP);
      canvas.drawRRect(r, lineP);
    }

    RRect rr(double cx, double cy, double w, double h, [double rad = 6]) =>
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h), Radius.circular(rad));

    // Silüet
    canvas.drawCircle(const Offset(50, 14), 10, bodyP);
    canvas.drawCircle(const Offset(50, 14), 10, lineP);
    shape(rr(50, 28, 10, 8, 3)); // boyun
    shape(rr(50, 68, 44, 66, 12)); // gövde
    shape(rr(50, 106, 38, 22, 10)); // kalça bölgesi
    for (final s in [-1.0, 1.0]) {
      shape(rr(50 + s * 27, 66, 11, 52, 6)); // üst kol + dirsek
      shape(rr(50 + s * 30, 96, 9, 32, 5)); // ön kol
      shape(rr(50 + s * 9.5, 150, 17, 70, 8)); // uyluk
      shape(rr(50 + s * 9.5, 190, 13, 40, 6)); // baldır bölgesi
    }

    void muscle(String m, Rect r) => canvas.drawOval(r, Paint()..color = _c(m));
    Rect o(double cx, double cy, double w, double h) => Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);

    if (!back) {
      for (final s in [-1.0, 1.0]) {
        muscle('omuz', o(50 + s * 24, 40, 14, 13));
        muscle('gogus', o(50 + s * 10, 50, 19, 15));
        muscle('biceps', o(50 + s * 27, 62, 8, 20));
        muscle('onkol', o(50 + s * 30, 94, 7, 24));
        muscle('oblik', o(50 + s * 15.5, 80, 7, 24));
        muscle('onbacak', o(50 + s * 9.5, 142, 13, 44));
        muscle('baldir', o(50 + s * 9.5, 188, 7, 22));
      }
      canvas.drawRRect(rr(50, 79, 17, 34, 5), Paint()..color = _c('karin'));
    } else {
      final trap = Path()
        ..moveTo(50, 28)
        ..lineTo(68, 38)
        ..lineTo(50, 60)
        ..lineTo(32, 38)
        ..close();
      canvas.drawPath(trap, Paint()..color = _c('trapez'));
      for (final s in [-1.0, 1.0]) {
        muscle('arkaomuz', o(50 + s * 24, 40, 14, 13));
        muscle('sirt', o(50 + s * 12, 64, 15, 30));
        muscle('triceps', o(50 + s * 27, 64, 8, 22));
        muscle('onkol', o(50 + s * 30, 94, 7, 24));
        muscle('kalca', o(50 + s * 9, 108, 17, 19));
        muscle('arkabacak', o(50 + s * 9.5, 146, 12, 40));
        muscle('baldir', o(50 + s * 9.5, 186, 10, 26));
      }
      canvas.drawRRect(rr(50, 88, 15, 14, 4), Paint()..color = _c('bel'));
    }
  }

  @override
  bool shouldRepaint(covariant _BodyPainter o) => true;
}

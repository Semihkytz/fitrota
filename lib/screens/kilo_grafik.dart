import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../goals.dart';
import '../store.dart';
import '../tema.dart';
import '../util.dart';
import '../widgets.dart';

/// Dokunup kaydırınca o günün kilosunu gösteren grafik; 30 gün, 90 gün ya da tümü.
class WeightChart extends StatefulWidget {
  const WeightChart({super.key});
  @override
  State<WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<WeightChart> with SingleTickerProviderStateMixin {
  int _days = 30; // 0 = tümü
  int? _sel;
  late final AnimationController _draw;

  @override
  void initState() {
    super.initState();
    _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 600), value: 1);
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  void _range(int d) {
    setState(() {
      _days = d;
      _sel = null;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _draw.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final all = s.weights, td = today();
    if (all.length < 2) return const Empty('Grafik için en az 2 kilo kaydı gerekli.');
    final in30 = all.where((w) => daysBetween(w.d, td) <= 30).length >= 2;
    final days = _days == 30 && !in30 ? 0 : _days;
    final pts = days == 0 ? all : all.where((w) => daysBetween(w.d, td) <= days).toList();
    final data = pts.length < 2 ? all : pts;
    final i = (_sel ?? data.length - 1).clamp(0, data.length - 1);
    final w = data[i], diff = w.kg - data.first.kg;
    final k = (MediaQuery.textScalerOf(context).scale(100) / 100).clamp(1.0, 1.4);
    final good = switch (s.calc().amac) { 'ver' => diff < 0, 'al' => diff > 0, _ => false };

    void pick(double dx, double width) {
      final t0 = parseIso(data.first.d), span = math.max(1, daysBetween(data.first.d, data.last.d));
      final x = (dx / width).clamp(0.0, 1.0) * span;
      var best = 0;
      for (var j = 1; j < data.length; j++) {
        if ((parseIso(data[j].d).difference(t0).inDays - x).abs() < (parseIso(data[best].d).difference(t0).inDays - x).abs()) best = j;
      }
      if (best != _sel) HapticFeedback.selectionClick();
      setState(() => _sel = best);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.end, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Muted(w.d == td ? 'Bugün' : fd(w.d), size: 14),
          Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(w.kg.toStringAsFixed(1).replaceAll('.', ','), style: numStyle(52)),
            Muted(' kg', size: 18),
          ]),
        ]),
        Text(i == 0 ? 'başlangıç' : '${diff > 0 ? '+' : diff < 0 ? '−' : ''}${f1(diff.abs())} kg',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: good ? t.greenText : t.mute)),
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (_, box) => Semantics(
          label: 'Kilo grafiği: ${fd(data.first.d)} ${f1(data.first.kg)} kilogram, ${fd(data.last.d)} ${f1(data.last.kg)} kilogram',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition.dx, box.maxWidth),
            onHorizontalDragStart: (d) => pick(d.localPosition.dx, box.maxWidth),
            onHorizontalDragUpdate: (d) => pick(d.localPosition.dx, box.maxWidth),
            onHorizontalDragEnd: (_) => setState(() => _sel = null),
            child: AnimatedBuilder(
              animation: _draw,
              builder: (_, _) => CustomPaint(
                size: Size(box.maxWidth, 200),
                painter: _WeightPainter(data, s.profile!.hedef, i, _sel != null, fitEase.transform(_draw.value), t, k),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Muted(fd(data.first.d)),
        const Flexible(child: Muted('Dokunup kaydır')),
        Muted(fd(data.last.d)),
      ]),
      const SizedBox(height: 12),
      SegmentedButton<int>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 30, label: Text('30 gün')),
          ButtonSegment(value: 90, label: Text('90 gün')),
          ButtonSegment(value: 0, label: Text('Tümü')),
        ],
        selected: {days},
        onSelectionChanged: (v) => _range(v.first),
      ),
    ]);
  }
}

class _WeightPainter extends CustomPainter {
  final List<WeightEntry> data;
  final double goal, v, k;
  final int sel;
  final bool held;
  final FitColors t;
  _WeightPainter(this.data, this.goal, this.sel, this.held, this.v, this.t, this.k);

  @override
  void paint(Canvas canvas, Size size) {
    final lo0 = data.map((w) => w.kg).reduce(math.min), hi0 = data.map((w) => w.kg).reduce(math.max);
    // Hedef uzaktaysa grafiği ezmesin: yalnızca yakınsa ölçeğe kat
    final showGoal = goal >= lo0 - 8 && goal <= hi0 + 8;
    var lo = showGoal ? math.min(lo0, goal) : lo0, hi = showGoal ? math.max(hi0, goal) : hi0;
    final pad = math.max(.5, (hi - lo) * .12);
    lo -= pad;
    hi += pad;
    final span = math.max(1, daysBetween(data.first.d, data.last.d));
    double X(WeightEntry w) => 4 + daysBetween(data.first.d, w.d) / span * (size.width - 8);
    double Y(double kg) => 8 + (hi - kg) / (hi - lo) * (size.height - 16);

    TextPainter tp(String s, Color c) => TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontFamily: 'Barlow', fontSize: 13 * k, color: c, fontWeight: FontWeight.w600)), textDirection: TextDirection.ltr)
      ..layout();

    if (showGoal) {
      final y = Y(goal), pen = Paint()
        ..color = t.amber
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < size.width; x += 9) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width), y), pen);
      }
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * v, size.height));
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final o = Offset(X(data[i]), Y(data[i].kg));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    final area = Path.from(path)
      ..lineTo(X(data.last), size.height)
      ..lineTo(X(data.first), size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = t.greenSoft.withValues(alpha: .7));
    canvas.drawPath(
        path,
        Paint()
          ..color = t.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.restore();
    if (showGoal) {
      final l = tp('hedef ${f1(goal)} kg', t.amber);
      final y = Y(goal);
      l.paint(canvas, Offset(size.width - l.width, y + 3 + l.height > size.height ? y - l.height - 3 : y + 3));
    }
    final o = Offset(X(data[sel]), Y(data[sel].kg));
    if (held) canvas.drawLine(Offset(o.dx, 0), Offset(o.dx, size.height), Paint()..color = t.ink.withValues(alpha: .35));
    canvas.drawCircle(o, 8, Paint()..color = t.card);
    canvas.drawCircle(o, 5.5, Paint()..color = t.green);
  }

  @override
  bool shouldRepaint(covariant _WeightPainter o) => true;
}

/// "Bu gidişle …": hedefe tahmini varış.
class EtaCard extends StatelessWidget {
  const EtaCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final p = s.profile!, w = s.currentWeight!, r = s.rate(), gp = s.goalPlan();
    if (s.goalKeep) return const SizedBox.shrink();
    final remain = p.hedef - w;
    String title, text;
    if (s.goalReached) {
      title = 'Hedefine ulaştın';
      text = 'Kilonu korumak ya da yeni bir hedef koymak isteyebilirsin.';
    } else if (r == null) {
      title = 'Hedefe ${f1(remain.abs())} kg';
      text = 'Hızını hesaplamak için en az bir haftalık tartı kaydı gerekiyor.';
    } else if (r.abs() >= 0.05 && r.sign == remain.sign) {
      final eta = iso(parseIso(today()).add(Duration(days: (remain / r * 7).round().clamp(0, 3650))));
      title = 'Bu gidişle ${fd(eta)}';
      final yon = r < 0 ? 'veriyorsun' : 'alıyorsun';
      text = 'Haftada ${f1(r.abs())} kg $yon.';
      if (gp != null && !gp.passed) {
        final d = daysBetween(eta, gp.date);
        text += d.abs() < 4
            ? ' Hedef tarihin ${fd(gp.date)}, tam zamanında.'
            : ' Hedef tarihin ${fd(gp.date)}, yaklaşık ${(d.abs() / 7).ceil()} hafta ${d > 0 ? 'öndesin' : 'geridesin'}.';
      }
    } else {
      title = 'Hedefe ${f1(remain.abs())} kg';
      text = r.abs() < 0.05 ? 'Son 4 haftada kilon pek değişmedi.' : 'Son 4 haftada hedefin tersine gidiyorsun: haftada ${f1(r.abs())} kg ${r < 0 ? 'verdin' : 'aldın'}.';
    }
    final done = (p.kilo - p.hedef).abs() < .01 ? 1.0 : ((p.kilo - w) / (p.kilo - p.hedef)).clamp(0.0, 1.0);
    return HeroCard(children: [
      Text(title, style: numStyle(30, color: t.onHero)),
      const SizedBox(height: 6),
      Text(text, style: TextStyle(color: t.onHeroMute)),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: done),
          duration: motion(context, 800),
          curve: fitEase,
          builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 10, color: t.heroCta, backgroundColor: t.heroBtn),
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final x in ['${f1(p.kilo)} kg', '${f1(w)} kg şimdi', '${f1(p.hedef)} kg']) Flexible(child: Text(x, style: TextStyle(color: t.onHeroMute, fontSize: 14))),
      ]),
    ]);
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'muscles.dart';
import 'store.dart';
import 'tema.dart';
import 'util.dart';

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

const accent = Color(0xFF22C55E);
const warnColor = Color(0xFFF59E0B);
const waterColor = Color(0xFF3B82F6);
const proteinColor = Color(0xFF7440C9), fatTone = Color(0xFF8A968F);

/// Dinlenme şeridi; üstündeki beyaz yazı okunur olsun diye koyu mavi.
const restColor = Color(0xFF1D4ED8);

/// Marka renklerinin yazı ve simge olarak okunur hali (açık temada koyu ton).
Color readable(BuildContext c, Color x) {
  final t = FitColors.of(c);
  if (x == accent) return t.greenText;
  if (x == warnColor) return t.amber;
  if (x == waterColor) return t.blue;
  if (x == proteinColor) return t.violet;
  return x;
}

/// Çubuk ve grafik dolgusu.
Color fillTone(BuildContext c, Color x) {
  final t = FitColors.of(c);
  if (x == accent) return t.green;
  if (x == warnColor) return t.amber;
  if (x == waterColor) return t.blue;
  if (x == proteinColor) return t.violet;
  if (x == fatTone) return t.mute;
  return x;
}

/// Sekme listesi: sekme değişip dönünce kaldığı yerden devam eder.
class TabList extends StatefulWidget {
  final String id;
  final EdgeInsets padding;
  final List<Widget> children;
  const TabList(this.id, {super.key, required this.padding, required this.children});

  static final _offsets = <String, double>{};

  @visibleForTesting
  static void reset() => _offsets.clear();

  @override
  State<TabList> createState() => _TabListState();
}

class _TabListState extends State<TabList> {
  late final ScrollController _c;

  @override
  void initState() {
    super.initState();
    _c = ScrollController(initialScrollOffset: TabList._offsets[widget.id] ?? 0, keepScrollOffset: false)
      ..addListener(() => TabList._offsets[widget.id] = _c.offset);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(controller: _c, padding: widget.padding, children: widget.children);
}

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  const SectionCard({super.key, this.title, this.trailing, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                ?trailing,
              ]),
            ),
          ...children,
        ]),
      ),
    );
  }
}

class Stat extends StatelessWidget {
  final String value, label;
  final Color? color;
  const Stat(this.value, this.label, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: FitColors.of(context).bg, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: numStyle(26, color: color == null ? null : readable(context, color!)))),
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant), maxLines: 3, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class StatRow extends StatelessWidget {
  final List<Widget> stats;
  const StatRow(this.stats, {super.key});
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < stats.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: stats[i])]
        ]),
      );
}

class Bar extends StatelessWidget {
  final double value, height;
  final Color? color;
  const Bar(this.value, {super.key, this.color, this.height = 8});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.isFinite ? value.clamp(0, 1).toDouble() : 0),
          duration: motion(context, 800),
          curve: fitEase,
          builder: (c, v, _) => LinearProgressIndicator(value: v, minHeight: height, color: fillTone(c, color ?? accent), backgroundColor: FitColors.of(c).track),
        ),
      );
}

class Muted extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const Muted(this.text, {super.key, this.size = 13, this.color});
  @override
  Widget build(BuildContext context) =>
      Text(text,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w500, color: color == null ? Theme.of(context).colorScheme.onSurfaceVariant : readable(context, color!)));
}

class Empty extends StatelessWidget {
  final String text;
  const Empty(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8), child: Center(child: Muted(text, size: 14)));
}

class Tag extends StatelessWidget {
  final String text;
  const Tag(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 4, top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
        child: Muted(text, size: 12),
      );
}

/// Sekmeye ilk girişte gösterilen, kapatılabilir ipucu kartı.
class TabTip extends StatelessWidget {
  final String id, text;
  const TabTip(this.id, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    if (s.tipsSeen.contains(id)) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: cs.primaryContainer.withValues(alpha: .55),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 8), child: Icon(Icons.lightbulb_outline, color: cs.primary)),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('İpucu', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onPrimaryContainer)),
                const SizedBox(height: 2),
                Text(text, style: TextStyle(color: cs.onPrimaryContainer, fontSize: 13.5)),
              ]),
            ),
          ),
          IconButton(tooltip: 'Anladım', icon: const Icon(Icons.close, size: 20), onPressed: () => s.dismissTip(id)),
        ]),
      ),
    );
  }
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2), behavior: SnackBarBehavior.floating));
}

/// Silme sonrası "Geri al" seçeneği sunar.
void toastUndo(BuildContext c, String m, VoidCallback undo) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(m),
      duration: const Duration(seconds: 6),
      persist: false,
      behavior: SnackBarBehavior.floating,
      action: SnackBarAction(label: 'Geri al', onPressed: undo),
    ));
}

/// Simge ve metinden oluşan etiket; sığmazsa (büyük yazı) alt satıra geçer.
class Pill extends StatelessWidget {
  final Widget icon;
  final String text;
  const Pill(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        icon,
        const SizedBox(width: 8),
        Flexible(child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurfaceVariant))),
      ]),
    );
  }
}

Future<bool> confirm(BuildContext c, String msg, {String ok = 'Sil'}) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(content: Text(msg), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
      ]),
    ) ??
    false;

String fmtSet(Ex? e, num kg, num reps) => '${kg > 0 ? '${f1(kg)} kg × ' : ''}${f1(reps)}${e != null && e.time ? ' sn' : ''}';

/// Hareket detayı (alt sayfa).
void showExercise(BuildContext context, String id) {
  final e = exById[id]!;
  final lp = StoreScope.of(context).lastPerf(id);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .95,
      builder: (c, sc) {
        final h = Theme.of(c).textTheme.labelLarge?.copyWith(color: Theme.of(c).colorScheme.onSurfaceVariant, letterSpacing: .5);
        Widget list(List<String> xs, {bool num = false}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < xs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 22, child: Text(num ? '${i + 1}.' : '•', style: const TextStyle(fontWeight: FontWeight.w700))),
                    Expanded(child: Text(xs[i])),
                  ]),
                ),
            ]);
        return ListView(controller: sc, padding: const EdgeInsets.fromLTRB(20, 0, 20, 28), children: [
          Text(e.ad, style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          Wrap(children: [Tag(e.kas), Tag(e.ek), Tag(e.z)]),
          const SizedBox(height: 16),
          Text('ÇALIŞAN KASLAR', style: h),
          const SizedBox(height: 8),
          MuscleMap.forExercise(id, height: 200),
          const SizedBox(height: 16),
          Text('NASIL YAPILIR', style: h),
          const SizedBox(height: 6),
          list(e.adim, num: true),
          const SizedBox(height: 10),
          Text('SIK YAPILAN HATALAR', style: h),
          const SizedBox(height: 6),
          list(e.hata),
          const SizedBox(height: 10),
          Text('İPUCU', style: h),
          const SizedBox(height: 6),
          Text(e.ip),
          if (lp != null) ...[
            const SizedBox(height: 14),
            Muted('Son yaptığın (${fd(lp.d)}): ${lp.sets.map((s) => fmtSet(e, s.kg, s.reps)).join(' · ')}'),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            icon: const Icon(Icons.play_circle_outline),
            label: const Text("Videosunu YouTube'da ara"),
            onPressed: () => launchUrl(
              Uri.https('www.youtube.com', '/results', {'search_query': '${e.ad} nasıl yapılır'}),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ]);
      },
    ),
  );
}

// ===================== Grafikler =====================

class ChartPoint {
  final String x; // yyyy-MM-dd
  final double y;
  ChartPoint(this.x, this.y);
}

class LineChart extends StatelessWidget {
  final List<ChartPoint> points;
  final double? target;
  const LineChart(this.points, {super.key, this.target});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const Empty('Grafik için en az 2 kayıt gerekli.');
    final cs = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 2,
      child: CustomPaint(
        painter: _LinePainter(points, target, cs.onSurfaceVariant, cs.outlineVariant, cs.onSurface, fillTone(context, accent),
            readable(context, warnColor), _chartScale(context, 1.5)),
      ),
    );
  }
}

/// Grafik yazıları da telefonun yazı boyutu ayarına uyar (grafiğe sığacak kadar).
double _chartScale(BuildContext c, double max) => (MediaQuery.textScalerOf(c).scale(100) / 100).clamp(1.0, max);

TextPainter _tp(String s, Color c, {double size = 11, FontWeight? w}) =>
    TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: 'Barlow', color: c, fontSize: size, fontWeight: w)), textDirection: TextDirection.ltr)..layout();

class _LinePainter extends CustomPainter {
  final List<ChartPoint> pts;
  final double? target;
  final Color mute, grid, text, line, goalColor;
  final double k; // yazı ölçeği
  _LinePainter(this.pts, this.target, this.mute, this.grid, this.text, this.line, this.goalColor, this.k);

  @override
  void paint(Canvas canvas, Size size) {
    final pl = 36 * k, pr = 44 * k, pt = 10.0, pb = 22 * k, fs = 11 * k;
    final ys = [...pts.map((p) => p.y), ?target];
    var mn = ys.reduce(math.min), mx = ys.reduce(math.max);
    if (mx - mn < 1) {
      mn -= .5;
      mx += .5;
    }
    final pad = (mx - mn) * .12;
    mn -= pad;
    mx += pad;
    final t0 = parseIso(pts.first.x).millisecondsSinceEpoch.toDouble(), t1 = parseIso(pts.last.x).millisecondsSinceEpoch.toDouble();
    double X(ChartPoint p) => pl + (t1 == t0 ? .5 : (parseIso(p.x).millisecondsSinceEpoch - t0) / (t1 - t0)) * (size.width - pl - pr);
    double Y(double v) => pt + (1 - (v - mn) / (mx - mn)) * (size.height - pt - pb);

    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final v = mn + (mx - mn) * i / 3, y = Y(v);
      canvas.drawLine(Offset(pl, y), Offset(size.width - pr, y), gp);
      final t = _tp(f1(v), mute, size: fs);
      t.paint(canvas, Offset(pl - 5 - t.width, y - t.height / 2));
    }
    if (target != null) {
      final y = Y(target!);
      final dp = Paint()
        ..color = goalColor
        ..strokeWidth = 1.2;
      for (var x = pl; x < size.width - pr; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - pr), y), dp);
      }
      final t = _tp('hedef', goalColor, size: fs);
      t.paint(canvas, Offset(size.width - pr + 4, y - t.height / 2));
    }
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = Offset(X(pts[i]), Y(pts[i].y));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round);
    if (pts.length <= 40) {
      for (final p in pts) {
        canvas.drawCircle(Offset(X(p), Y(p.y)), 3, Paint()..color = line);
      }
    }
    final l = pts.last;
    final lt = _tp(f1(l.y), text, size: fs + 1, w: FontWeight.w700);
    lt.paint(canvas, Offset(X(l) + 6, Y(l.y) - lt.height / 2));
    final b = _tp(fd(pts.first.x), mute, size: fs), e = _tp(fd(l.x), mute, size: fs);
    b.paint(canvas, Offset(pl, size.height - b.height));
    e.paint(canvas, Offset(size.width - pr - e.width, size.height - e.height));
  }

  @override
  bool shouldRepaint(covariant _LinePainter o) => true;
}

class BarChart extends StatelessWidget {
  final List<(String, int)> items;
  final int goal;

  /// true: hedefin [limit] katından fazlası kırmızı (kalori gibi); false: hedefe ulaşan yeşil.
  final bool overIsBad;
  final double limit;
  const BarChart(this.items, this.goal, {super.key, this.overIsBad = false, this.limit = 1.1});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AspectRatio(
        aspectRatio: 2.6,
        child: CustomPaint(
            painter: _BarPainter(items, goal, overIsBad, limit, cs.onSurfaceVariant, cs.outlineVariant, cs.onSurface, cs.error, fillTone(context, accent),
                readable(context, warnColor), _chartScale(context, 1.15))));
  }
}

class _BarPainter extends CustomPainter {
  final List<(String, int)> items;
  final int goal;
  final bool overIsBad;
  final double limit;
  final Color mute, off, text, bad, good, goalColor;
  final double k; // yazı ölçeği
  _BarPainter(this.items, this.goal, this.overIsBad, this.limit, this.mute, this.off, this.text, this.bad, this.good, this.goalColor, this.k);

  Color _color(int v) {
    if (!overIsBad) return v >= goal ? good : off;
    if (v == 0) return off;
    return v > goal * limit ? bad : good;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pb = 20 * k, pt = 16 * k, fs = 10.5 * k;
    final bw = size.width / items.length;
    final mx = math.max(goal, items.map((i) => i.$2).fold(1, math.max)).toDouble();
    double Y(double v) => pt + (1 - v / mx) * (size.height - pt - pb);
    for (var i = 0; i < items.length; i++) {
      final (l, v) = items[i];
      final x = i * bw + bw * .2, y = Y(v.toDouble());
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(x, math.min(y, size.height - pb - 2), x + bw * .6, size.height - pb), const Radius.circular(4)),
          Paint()..color = _color(v));
      if (v > 0) {
        final t = _tp('$v', text, size: fs, w: FontWeight.w700);
        t.paint(canvas, Offset(x + bw * .3 - t.width / 2, y - t.height - 1));
      }
      final t = _tp(l, mute, size: fs);
      t.paint(canvas, Offset(x + bw * .3 - t.width / 2, size.height - t.height));
    }
    final y = Y(goal.toDouble());
    final dp = Paint()
      ..color = goalColor
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), dp);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter o) => true;
}

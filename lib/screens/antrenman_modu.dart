import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../notify.dart';
import '../store.dart';
import '../tema.dart';
import '../util.dart';
import '../widgets.dart';

/// Antrenmanı başlatır ve antrenman modunu açar.
void startAndFocus(BuildContext context, int day, {bool light = false}) {
  StoreScope.of(context).startWorkout(day, light: light);
  openFocus(context);
}

/// Süren antrenmanı tam ekran antrenman modunda açar.
void openFocus(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(
    fullscreenDialog: true,
    settings: const RouteSettings(name: 'antrenman-modu'),
    builder: (_) => const FocusScreen(),
  ),
);

Future<void> _keepScreenOn(bool on) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await const MethodChannel('fitrota/dinlenme').invokeMethod('ekran', on);
  } catch (_) {
    /* kanal yok (test) */
  }
}

/// Geçen süre; yalnızca bu yazı saniyede bir yenilenir.
class ElapsedText extends StatefulWidget {
  final int start; // ms
  final TextStyle? style;
  final String prefix;
  const ElapsedText(this.start, {super.key, this.style, this.prefix = ''});
  @override
  State<ElapsedText> createState() => _ElapsedTextState();
}

class _ElapsedTextState extends State<ElapsedText> {
  late final Timer _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('${widget.prefix}${mmss((DateTime.now().millisecondsSinceEpoch - widget.start) ~/ 1000)}', style: widget.style);
}

class FocusScreen extends StatefulWidget {
  /// Antrenman modu ekranda mı? (dinlenme bitişi uyarısı burada ayrıca yazılmaz)
  static int open = 0;
  const FocusScreen({super.key});
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with SingleTickerProviderStateMixin {
  int? _ex;
  FinishResult? _result;
  String? _pr;
  Timer? _prTimer;
  final _prDone = <String>{};
  int _restEnd = 0, _restTotal = 1;

  // Rozet gibi uygulama mesajları antrenman düğmelerini kapatmasın diye ayrı mesaj alanı
  final _msg = GlobalKey<ScaffoldMessengerState>();
  void _toast(String m) => _msg.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2), behavior: SnackBarBehavior.floating));
  late final AnimationController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    FocusScreen.open++;
    _keepScreenOn(true);
  }

  @override
  void dispose() {
    FocusScreen.open--;
    _keepScreenOn(false);
    _prTimer?.cancel();
    _confetti.dispose();
    super.dispose();
  }

  static bool _undone(AItem i) => i.sets.any((x) => !x.done);

  /// Gösterilen hareket: seçilen, o bittiyse ilk bitmemiş.
  int _index(Active a) {
    final i = _ex;
    if (i != null && i < a.items.length) return i;
    final f = a.items.indexWhere(_undone);
    return f < 0 ? 0 : f;
  }

  void _complete(Store s, AItem it, ASet set) {
    final kg = _kg(set), reps = _reps(it, set);
    if (reps <= 0) return _toast('Önce tekrar sayısını gir');
    final best = s.bestKg(it.ex);
    final a = s.active!;
    set.reps = f1(reps);
    if (kg > 0) set.kg = f1(kg);
    s.toggleSet(it, set);
    final record = best > 0 && kg > best && _prDone.add(it.ex);
    record ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
    // Süre dolunca haber verebilmek için bildirim izni, ilk sette bir kez istenir
    if (s.tipsSeen.add('izin_dinlenme')) {
      s.saveQuiet();
      Notifier.requestPermission();
    }
    if (record) {
      _pr = '${exById[it.ex]!.ad} ${f1(kg)} kg';
      _prTimer?.cancel();
      _prTimer = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _pr = null);
      });
      if (!MediaQuery.disableAnimationsOf(context)) _confetti.forward(from: 0);
    }
    if (!a.items.any(_undone)) {
      s.setRestEnd(0); // son set: dinlenmeye gerek yok
    } else if (!_undone(it)) {
      _ex = a.items.indexWhere(_undone, _index(a) + 1);
      if (_ex! < 0) _ex = a.items.indexWhere(_undone);
    }
    setState(() {});
  }

  Future<void> _finish(Store s) async {
    final a = s.active!;
    final left = a.items.expand((i) => i.sets).where((x) => !x.done).length;
    if (!a.items.any((i) => i.sets.any((x) => x.done))) return _toast('Önce en az bir seti tamamla');
    if (left > 0 && !await confirm(context, 'Kalan $left set kaydedilmeyecek. Antrenman bitsin mi?', ok: 'Bitir')) return;
    final r = s.finishWorkout();
    if (r == null || !mounted) return;
    HapticFeedback.heavyImpact();
    setState(() => _result = r);
  }

  static num _kg(ASet x) => parseNum(x.kg) ?? 0;
  static num _reps(AItem it, ASet x) => parseNum(x.reps) ?? (it.t?[1] ?? 0);

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = s.active;
    if (a == null && _result == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      });
      return const Scaffold(backgroundColor: GymColors.bg);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (s.restEnd > now && s.restEnd != _restEnd) {
      final left = s.restEnd - now;
      _restTotal = _restEnd > now ? math.max(_restTotal, left) : left; // +30 sn toplamı büyütür
      _restEnd = s.restEnd;
    }
    if (s.restEnd == 0) _restEnd = 0;
    final resting = a != null && s.restEnd > now;
    final i = a == null || a.items.isEmpty ? 0 : _index(a);

    final Widget body = _result != null
        ? _FinishView(key: const ValueKey('son'), r: _result!)
        : a!.items.isEmpty
        ? const _EmptyView(key: ValueKey('bos'))
        : resting
        ? _RestView(key: const ValueKey('din'), a: a, index: i, total: _restTotal)
        : _SetView(
            key: ValueKey('set$i'),
            item: a.items[i],
            index: i,
            count: a.items.length,
            allDone: !a.items.any(_undone),
            onComplete: (it, set) => _complete(s, it, set),
            onFinish: () => _finish(s),
            onChanged: () => setState(s.saveQuiet),
          );

    return Theme(
      data: fitTheme(Brightness.dark),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(systemNavigationBarColor: GymColors.bg),
        child: ScaffoldMessenger(
          key: _msg,
          child: Scaffold(
            backgroundColor: GymColors.bg,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          if (_result == null && a != null) _header(context, s, a, i),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: motion(context, 320),
                              reverseDuration: motion(context, 120),
                              switchInCurve: fitEase,
                              transitionBuilder: (ch, an) => FadeTransition(
                                opacity: an,
                                child: SlideTransition(
                                  position: Tween(begin: const Offset(0, .02), end: Offset.zero).animate(an),
                                  child: ch,
                                ),
                              ),
                              child: body,
                            ),
                          ),
                        ],
                      ),
                      Positioned(left: 20, right: 20, top: 100, child: _PrBanner(_pr)),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _confetti,
                            builder: (_, _) => _confetti.isAnimating ? CustomPaint(painter: _ConfettiPainter(_confetti.value)) : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Store s, Active a, int i) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
    child: Column(
      children: [
        Row(
          children: [
            IconButton.filled(
              tooltip: 'Küçült (antrenman sürer)',
              style: IconButton.styleFrom(backgroundColor: GymColors.box, foregroundColor: GymColors.ink, minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    a.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: GymColors.ink, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  ElapsedText(
                    a.start,
                    style: const TextStyle(color: GymColors.mute, fontSize: 14, fontFeatures: [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: GymColors.box, foregroundColor: GymColors.ink, shape: const StadiumBorder()),
              onPressed: () => _finish(s),
              child: const Text('Bitir'),
            ),
          ],
        ),
        if (a.items.isNotEmpty)
          Row(
            children: [
              for (var k = 0; k < a.items.length; k++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: k == i,
                    label: '${k + 1}. hareket: ${exById[a.items[k].ex]!.ad}, ${a.items[k].sets.where((x) => x.done).length} / ${a.items[k].sets.length} set',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _ex = k),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 3),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: a.items[k].sets.isEmpty ? 0 : a.items[k].sets.where((x) => x.done).length / a.items[k].sets.length),
                            duration: motion(context, 500),
                            curve: fitEase,
                            builder: (_, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: k == i ? 8 : 6,
                              color: GymColors.green,
                              backgroundColor: k == i ? const Color(0xFF2B6145) : GymColors.track,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _SetView extends StatelessWidget {
  final AItem item;
  final int index, count;
  final bool allDone;
  final void Function(AItem, ASet) onComplete;
  final VoidCallback onFinish, onChanged;
  const _SetView({
    super.key,
    required this.item,
    required this.index,
    required this.count,
    required this.allDone,
    required this.onComplete,
    required this.onFinish,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final e = exById[item.ex]!;
    final cur = item.sets.indexWhere((x) => !x.done);
    final set = cur < 0 ? null : item.sets[cur];
    final lp = s.lastPerf(item.ex);
    final suggest = s.suggestKg(item);
    final kg = set == null ? 0 : _FocusScreenState._kg(set), reps = set == null ? 0 : _FocusScreenState._reps(item, set);
    final last = lp == null ? 'ilk kez, hafif başla' : 'geçen sefer ${fmtSet(e, lp.sets.map((x) => x.kg).reduce(math.max), lp.sets.first.reps)}';

    void setKg(num v) {
      final t = f1(math.max(0, v));
      for (final x in item.sets.skip(cur)) {
        if (!x.done) x.kg = t == '0' ? '' : t; // kalan setlere de uygula
      }
      HapticFeedback.selectionClick();
      onChanged();
    }

    void setReps(num v) {
      set!.reps = f1(math.max(1, v));
      HapticFeedback.selectionClick();
      onChanged();
    }

    final step = kg < 10 ? 1 : 2.5;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${index + 1} / $count hareket', style: const TextStyle(color: GymColors.mute, fontSize: 15)),
                Row(
                  children: [
                    Expanded(
                      child: Text(e.ad, style: numStyle(42, color: GymColors.ink)),
                    ),
                    IconButton(tooltip: 'Nasıl yapılır', color: GymColors.mute, icon: const Icon(Icons.info_outline), onPressed: () => showExercise(context, item.ex)),
                  ],
                ),
                Text(
                  '${item.t != null ? '${item.sets.length} set × ${item.t![1]}${e.time ? ' sn' : ' tekrar'} · ' : ''}$last',
                  style: const TextStyle(color: GymColors.mute, fontSize: 16),
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 10, runSpacing: 10, children: [for (var j = 0; j < item.sets.length; j++) _pill(context, s, j, j == cur, e)]),
                const SizedBox(height: 22),
                const Spacer(),
                if (set != null) ...[
                  if (!e.bw || kg > 0) _stepper(context, kg, e.bw ? 'ek kg' : 'kg', (d) => setKg(kg + d * step), (v) => setKg(v), 'Ağırlığı'),
                  if (e.bw && kg == 0)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: GymColors.mute),
                      onPressed: () => setKg(2.5),
                      child: const Text('Ek ağırlık kullanıyorum'),
                    ),
                  const SizedBox(height: 16),
                  _stepper(context, reps, e.time ? 'saniye' : 'tekrar', (d) => setReps(reps + d * (e.time ? 5 : 1)), setReps, e.time ? 'Süreyi' : 'Tekrarı'),
                  const SizedBox(height: 18),
                  const Spacer(),
                  if (suggest != null && kg < suggest) ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: GymColors.box,
                        foregroundColor: GymColors.ink,
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      onPressed: () => setKg(suggest),
                      child: Row(
                        children: [
                          Expanded(child: Text('Geçen sefer hepsi tamamdı: bugün ${f1(suggest)} kg dene')),
                          const SizedBox(width: 10),
                          const Text(
                            'Uygula',
                            style: TextStyle(color: GymColors.green, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _cta('${cur + 1}. seti tamamla', () => onComplete(item, set)),
                ] else ...[
                  Icon(Icons.check_circle, size: 72, color: GymColors.green.withValues(alpha: .9)),
                  const SizedBox(height: 12),
                  Text(
                    allDone ? 'Tüm setler tamam' : 'Bu hareket tamam',
                    textAlign: TextAlign.center,
                    style: numStyle(32, color: GymColors.ink),
                  ),
                  const Spacer(),
                  if (allDone) _cta('Antrenmanı bitir', onFinish),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: GymColors.ink, minimumSize: const Size.fromHeight(52)),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hareket ekle ya da düzenle'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cta(String text, VoidCallback f) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: GymColors.green,
      foregroundColor: GymColors.onGreen,
      minimumSize: const Size.fromHeight(68),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 20, fontWeight: FontWeight.w700),
    ),
    onPressed: f,
    child: Text(text, textAlign: TextAlign.center),
  );

  Widget _pill(BuildContext context, Store s, int j, bool current, Ex e) {
    final x = item.sets[j];
    final bg = x.done ? GymColors.done : (current ? GymColors.ink : GymColors.box);
    final fg = x.done ? GymColors.ink : (current ? GymColors.onGreen : GymColors.mute);
    final kg = _FocusScreenState._kg(x), reps = _FocusScreenState._reps(item, x);
    return Semantics(
      button: x.done,
      label: x.done ? '${j + 1}. set tamam, geri almak için dokun' : '${j + 1}. set',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: x.done
            ? () {
                s.toggleSet(item, x);
                s.setRestEnd(0);
              }
            : null,
        child: AnimatedContainer(
          duration: motion(context, 220),
          constraints: const BoxConstraints(minHeight: 52, minWidth: 88),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (x.done) ...[Icon(Icons.check, size: 20, color: fg), const SizedBox(width: 6)],
              Text(
                x.done ? (kg > 0 ? '${f1(kg)} × ${f1(reps)}' : '${f1(reps)}${e.time ? ' sn' : ''}') : '${j + 1}. set',
                style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepper(BuildContext context, num v, String unit, void Function(int d) step, void Function(num v) set, String what) {
    Widget btn(IconData i, String tip, int d) => IconButton.filled(
      tooltip: tip,
      style: IconButton.styleFrom(backgroundColor: GymColors.box, foregroundColor: GymColors.ink, minimumSize: const Size(68, 68)),
      onPressed: () => step(d),
      icon: Icon(i, size: 30),
    );
    return Row(
      children: [
        btn(Icons.remove, '$what azalt', -1),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              final c = TextEditingController(text: f1(v));
              final r = await showDialog<String>(
                context: context,
                builder: (d) => AlertDialog(
                  title: Text(unit[0].toUpperCase() + unit.substring(1)),
                  content: TextField(
                    controller: c,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onSubmitted: (x) => Navigator.pop(d, x),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')),
                    FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Tamam')),
                  ],
                ),
              );
              final n = parseNum(r);
              if (n != null && n >= 0 && n < 2000) set(n);
            },
            child: Column(
              children: [
                FittedBox(
                  child: Text(f1(v), style: numStyle(80, color: GymColors.ink)),
                ),
                Text(unit, style: const TextStyle(color: GymColors.mute, fontSize: 16)),
              ],
            ),
          ),
        ),
        btn(Icons.add, '$what artır', 1),
      ],
    );
  }
}

class _RestView extends StatefulWidget {
  final Active a;
  final int index, total;
  const _RestView({super.key, required this.a, required this.index, required this.total});
  @override
  State<_RestView> createState() => _RestViewState();
}

class _RestViewState extends State<_RestView> with SingleTickerProviderStateMixin {
  late final AnimationController _tick;

  @override
  void initState() {
    super.initState();
    _tick = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final it = widget.a.items[widget.index];
    final e = exById[it.ex]!;
    final j = it.sets.indexWhere((x) => !x.done);
    final next = j < 0 ? null : it.sets[j];
    Widget btn(String t, bool strong, VoidCallback f) => FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: strong ? GymColors.ink : GymColors.box,
        foregroundColor: strong ? GymColors.onGreen : GymColors.ink,
        minimumSize: const Size(120, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      onPressed: f,
      child: Text(t),
    );
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                const Text('Dinlen, nefeslen', style: TextStyle(color: GymColors.mute, fontSize: 18)),
                const Spacer(),
                AnimatedBuilder(
                  animation: _tick,
                  builder: (c, _) {
                    final left = math.max(0, s.restEnd - DateTime.now().millisecondsSinceEpoch);
                    return SizedBox.square(
                      dimension: 280,
                      child: CustomPaint(
                        painter: _RestPainter((left / widget.total).clamp(0, 1)),
                        child: Center(
                          child: FittedBox(
                            child: Text(mmss((left / 1000).ceil()), style: numStyle(100, color: GymColors.ink)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 26),
                Wrap(spacing: 12, runSpacing: 12, children: [btn('+30 sn', false, () => s.setRestEnd(s.restEnd + 30000)), btn('Geç', true, () => s.setRestEnd(0))]),
                const Spacer(),
                const SizedBox(height: 16),
                if (next != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(color: GymColors.box, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Sırada', style: TextStyle(color: GymColors.mute, fontSize: 14)),
                              Text(
                                '${e.ad}, ${j + 1}. set',
                                style: const TextStyle(color: GymColors.ink, fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(fmtSet(e, _FocusScreenState._kg(next), _FocusScreenState._reps(it, next)), style: numStyle(24, color: GymColors.ink)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RestPainter extends CustomPainter {
  final double v;
  _RestPainter(this.v);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - 8);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, pen..color = GymColors.track);
    if (v > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, pen..color = GymColors.blue);
  }

  @override
  bool shouldRepaint(covariant _RestPainter o) => o.v != v;
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Henüz hareket yok', style: numStyle(32, color: GymColors.ink)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Hareket ekle')),
        ],
      ),
    ),
  );
}

class _FinishView extends StatelessWidget {
  final FinishResult r;
  const _FinishView({super.key, required this.r});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final pr = s.currentProgram, wc = s.weekCount(), goal = s.profile!.gun;
    final stats = [('${r.dur}', 'dakika'), ('${r.sets}', 'set'), (fint(r.volume), 'kg hacim'), ('${r.prs.length}', 'yeni rekor')];
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Antrenman tamam', style: numStyle(60, color: GymColors.ink)),
                const SizedBox(height: 8),
                Text(
                  'Bu hafta $wc / $goal. ${wc >= goal ? 'Haftalık hedefin tamam!' : 'Sıradaki: ${s.dayLabel(pr, s.nextIndex())}.${pr.wd == null ? ' Önce en az bir gün dinlen.' : ''}'}',
                  style: const TextStyle(color: GymColors.mute, fontSize: 18),
                ),
                if (r.prs.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Rekor: ${r.prs.join(', ')}',
                    style: const TextStyle(color: GymColors.gold, fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 28),
                for (var i = 0; i < 4; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var k = i; k < i + 2; k++) ...[
                            if (k > i) const SizedBox(width: 12),
                            Expanded(
                              child: Enter(
                                delay: 120 + k * 70,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                                  decoration: BoxDecoration(color: GymColors.box, borderRadius: BorderRadius.circular(20)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      FittedBox(
                                        child: Text(stats[k].$1, style: numStyle(40, color: GymColors.ink)),
                                      ),
                                      Text(stats[k].$2, style: const TextStyle(color: GymColors.mute, fontSize: 16)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: GymColors.green,
                    foregroundColor: GymColors.onGreen,
                    minimumSize: const Size.fromHeight(68),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    s.setTab(0);
                  },
                  child: const Text('Özete dön'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PrBanner extends StatelessWidget {
  final String? text;
  const _PrBanner(this.text);
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, 420),
    reverseDuration: motion(context, 200),
    switchInCurve: fitEase,
    transitionBuilder: (ch, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -.2), end: Offset.zero).animate(a),
        child: ch,
      ),
    ),
    child: text == null
        ? const SizedBox.shrink()
        : Semantics(
            liveRegion: true,
            child: Container(
              key: ValueKey(text),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: GymColors.gold, borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events_outlined, color: GymColors.onGold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Yeni rekor',
                          style: TextStyle(color: GymColors.onGold, fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        Text(text!, style: const TextStyle(color: GymColors.onGold, fontSize: 15)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}

class _ConfettiPainter extends CustomPainter {
  final double v;
  _ConfettiPainter(this.v);
  static const _cols = [GymColors.green, GymColors.gold, GymColors.blue, GymColors.ink];

  @override
  void paint(Canvas canvas, Size size) {
    final e = fitEase.transform(v);
    final fade = v < .5 ? 1.0 : (1 - (v - .5) / .5);
    for (var i = 0; i < 20; i++) {
      final a = i / 20 * math.pi * 2, r = (90 + (i % 4) * 30) * e;
      canvas.save();
      canvas.translate(size.width / 2 + math.cos(a) * r, 140 + math.sin(a) * r + 70 * v * v);
      canvas.rotate((2 + i * .5) * e);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -5, 10, 10), const Radius.circular(3)), Paint()..color = _cols[i % 4].withValues(alpha: fade));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter o) => o.v != v;
}

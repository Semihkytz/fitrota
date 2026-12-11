import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../tema.dart';
import '../toparlanma.dart';
import '../util.dart';
import '../widgets.dart';
import 'antrenman_modu.dart';

void openRecovery(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecoveryScreen()));

/// "Bugün nasılsın?": uyku, kas ağrısı ve enerjiye göre antrenman önerisi.
class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});
  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  double _uyku = 7;
  int _agri = 0, _enerji = 1;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final s = StoreScope.of(context);
    final r = s.recovery[today()] ?? (s.recovery.values.toList()..sort((a, b) => a.d.compareTo(b.d))).lastOrNull;
    if (r == null) return;
    _uyku = r.uyku;
    if (r.d == today()) {
      _agri = r.agri;
      _enerji = r.enerji;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final r = Recovery(today(), _uyku, _agri, _enerji);
    final (title, text, color) = switch (r.durum) {
      Readiness.hazir => ('Hazırsın', 'Planladığın gibi antrenman yap.', const Color(0xFF0F5C31)),
      Readiness.hafif => ('Biraz hafiflet', 'Her hareketten bir set az, ağırlık yaklaşık %10 hafif.', const Color(0xFF8A3F06)),
      Readiness.dinlen => ('Dinlen', 'Bugün yürüyüş ve esneme yeter.', const Color(0xFF1D3F8F)),
    };
    final pr = s.currentProgram, i = s.nextIndex();
    final e = pr.gun[i].ex.first, lp = s.lastPerf(e.id);
    final kg = lp == null ? 0.0 : lp.sets.map((x) => x.kg).reduce((a, b) => a > b ? a : b);
    String plan(int sets, double k) => '$sets × ${e.reps}${k > 0 ? ' · ${f1(k)} kg' : ''}';
    final detail = switch (r.durum) {
      Readiness.hazir => plan(e.sets, kg),
      Readiness.hafif => plan(e.sets > 1 ? e.sets - 1 : e.sets, (kg * .9 * 2).floor() / 2),
      Readiness.dinlen => 'başka güne',
    };

    Widget choice(String title, List<String> xs, int val, void Function(int) set) => SectionCard(children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(children: [
            for (var k = 0; k < xs.length; k++) ...[
              if (k > 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  selected: val == k,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: val == k ? t.green : t.bg,
                      foregroundColor: val == k ? t.onGreen : t.ink,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => set(k));
                    },
                    child: FittedBox(child: Text(xs[k])),
                  ),
                ),
              ),
            ],
          ]),
        ]);

    return Scaffold(
      appBar: AppBar(title: const Text('Bugün nasılsın?')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            SectionCard(children: [
              Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('Uyku', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton.filledTonal(
                      tooltip: 'Uykuyu azalt',
                      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () => setState(() => _uyku = (_uyku - .5).clamp(0, 14)),
                      icon: const Icon(Icons.remove)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Text(f1(_uyku), style: numStyle(32)), const Text(' sa')]),
                  ),
                  IconButton.filledTonal(
                      tooltip: 'Uykuyu artır',
                      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () => setState(() => _uyku = (_uyku + .5).clamp(0, 14)),
                      icon: const Icon(Icons.add)),
                ]),
              ]),
            ]),
            choice('Kas ağrısı', const ['Yok', 'Az', 'Çok'], _agri, (k) => _agri = k),
            choice('Enerji', const ['Düşük', 'Orta', 'Yüksek'], _enerji, (k) => _enerji = k),
            AnimatedContainer(
              duration: motion(context, 300),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white, fontSize: 15),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Ring(
                      value: r.puan / 100,
                      color: Colors.white,
                      track: Colors.white24,
                      size: 108,
                      stroke: 12,
                      child: CountUp(r.puan, (v) => '${v.round()}', style: numStyle(40, color: Colors.white), ms: 500),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: numStyle(32, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(text),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(16)),
                    child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, children: [
                      Text(exById[e.id]!.ad),
                      Text(detail, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF10201A), minimumSize: const Size.fromHeight(52)),
                    onPressed: () {
                      s.setRecovery(r);
                      Navigator.pop(context);
                      if (r.durum != Readiness.dinlen) startAndFocus(context, i, light: r.durum == Readiness.hafif);
                    },
                    child: Text(switch (r.durum) { Readiness.hazir => 'Antrenmanı başlat', Readiness.hafif => 'Hafif antrenmanı başlat', Readiness.dinlen => 'Kaydet' }),
                  ),
                  if (r.durum != Readiness.dinlen)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48)),
                      onPressed: () {
                        s.setRecovery(r);
                        Navigator.pop(context);
                      },
                      child: const Text('Sadece kaydet'),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            const Muted('Bu bir tahmindir, tıbbi değerlendirme değildir. Keskin ya da eklem ağrısında antrenman yapma; geçmiyorsa doktora danış.'),
          ]),
        ),
      ),
    );
  }
}

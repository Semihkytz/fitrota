import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../tema.dart';
import '../util.dart';
import '../widgets.dart';

void openGoalPicker(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalPickScreen()));

/// Özet'te bir kez sorulan "hedefin ne?" kartı.
class GoalAskCard extends StatelessWidget {
  const GoalAskCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    if (s.profile!.odak != null || s.tipsSeen.contains('hedefsec')) return const SizedBox.shrink();
    final t = FitColors.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
        leading: Icon(Icons.flag_outlined, color: t.greenText),
        title: const Text('Hedefin ne?', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: const Text('Kilo, kas, güç ya da kondisyon: planını ona göre ayarla'),
        trailing: IconButton(tooltip: 'Şimdi değil', icon: const Icon(Icons.close, size: 20), onPressed: () => s.dismissTip('hedefsec')),
        onTap: () => openGoalPicker(context),
      ),
    );
  }
}

/// Hedef türü, seviye ve (gerekiyorsa) hedef kilo seçimi; sonucu anında gösterir.
class GoalPickScreen extends StatefulWidget {
  const GoalPickScreen({super.key});
  @override
  State<GoalPickScreen> createState() => _GoalPickScreenState();
}

class _GoalPickScreenState extends State<GoalPickScreen> {
  String _odak = 'ver';
  int _sev = 0;
  double? _kg;
  bool _useProgram = true, _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final s = StoreScope.of(context);
    _odak = s.profile!.odak ?? s.calc().amac;
    _sev = s.profile!.seviye;
    _useProgram = !s.usingMyPlan;
  }

  double _defaultKg(double w, double hedef, int yon) {
    if (yon < 0) return hedef < w - .5 ? hedef : ((w * .95) * 2).round() / 2;
    if (yon > 0) return hedef > w + .5 ? hedef : ((w * 1.05) * 2).round() / 2;
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final p = s.profile!, c = s.calc(), w = c.w, o = odaklar[_odak]!;
    final kg = _kg ?? _defaultKg(w, p.hedef, o.yon);
    var kcal =
        c.tdee +
        (o.yon < 0
            ? -450
            : o.yon > 0
            ? 250
            : _odak == 'guc'
            ? 100
            : 0);
    kcal = kcal.clamp(p.cins == 'e' ? 1500 : 1200, 9000).toDouble();
    final key = recommendProgram(_odak, _sev, evde: s.program == 'ev' || s.program == 'devre');
    final pr = programs[key]!;
    final bmiGoal = kg / ((p.boy / 100) * (p.boy / 100));

    return Scaffold(
      appBar: AppBar(title: const Text('Hedefin ne?')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              for (final e in odaklar.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(
                    selected: e.key == _odak,
                    child: AnimatedContainer(
                      duration: motion(context, 180),
                      decoration: BoxDecoration(color: e.key == _odak ? t.green : t.card, borderRadius: BorderRadius.circular(18)),
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          leading: Icon(e.value.icon, color: e.key == _odak ? t.onGreen : t.ink),
                          title: Text(
                            e.value.ad,
                            style: TextStyle(fontWeight: FontWeight.w700, color: e.key == _odak ? t.onGreen : t.ink),
                          ),
                          subtitle: Text(e.value.acik, style: TextStyle(color: e.key == _odak ? t.onGreen : t.mute)),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _odak = e.key;
                              _kg = null;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [for (var i = 0; i < 3; i++) ButtonSegment(value: i, label: Text(seviyeler[i]))],
                selected: {_sev},
                onSelectionChanged: (v) => setState(() => _sev = v.first),
              ),
              const SizedBox(height: 12),
              if (o.yon != 0)
                SectionCard(
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Hedef kilo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              tooltip: 'Hedefi azalt',
                              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: kg - .5 < (o.yon > 0 ? w + 1 : 25) ? null : () => setState(() => _kg = kg - .5),
                              icon: const Icon(Icons.remove),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(f1(kg), style: numStyle(32)),
                                  const Text(' kg'),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Hedefi artır',
                              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: kg + .5 > (o.yon < 0 ? w - 1 : 350) ? null : () => setState(() => _kg = kg + .5),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Muted('Şu an ${f1(w)} kg'),
                    if (bmiGoal < 18.5) const Muted('Bu hedef boyuna göre sağlıklı aralığın altında.', color: warnColor),
                    if (bmiGoal >= 30 && o.yon > 0) const Muted('Bu hedef boyuna göre yüksek; aynı kiloda kas kazanmayı da düşünebilirsin.', color: warnColor),
                  ],
                ),
              HeroCard(
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            CountUp((kcal / 10).round() * 10, (v) => fint((v / 10).round() * 10), style: numStyle(50, color: t.onHero), ms: 420),
                            Text(' kcal / gün', style: TextStyle(color: t.onHeroMute)),
                          ],
                        ),
                      ),
                      Text(
                        o.hiz,
                        style: TextStyle(color: t.heroCta, fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (final (a, b) in [('Protein', '${(w * o.protein).round()} g'), ('Antrenman', pr.ad), ('Set ve tekrar', o.tekrar), ('Takip edilecek', o.olcut)])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(a, style: TextStyle(color: t.onHeroMute)),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(b, style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _useProgram,
                      activeColor: t.heroCta,
                      checkColor: t.onHeroCta,
                      side: BorderSide(color: t.onHeroMute, width: 2),
                      title: Text('Bu programa geç', style: TextStyle(color: t.onHero)),
                      subtitle: Text(
                        s.usingMyPlan ? 'Kendi planın silinmez, dilediğinde dönersin' : 'Şu anki: ${s.currentProgram.ad}',
                        style: TextStyle(color: t.onHeroMute),
                      ),
                      onChanged: (v) => setState(() => _useProgram = v!),
                    ),
                  ),
                  const SizedBox(height: 10),
                  HeroButton(
                    'Planımı hazırla',
                    onPressed: () {
                      s.chooseGoal(_odak, _sev, hedefKg: o.yon == 0 ? w : kg, programKey: _useProgram ? key : null);
                      Navigator.pop(context);
                      toast(context, 'Planın hazır: ${o.ad}');
                    },
                  ),
                ],
              ),
              const Muted('Değerler tahmindir ve tıbbi tavsiye değildir. Sağlık sorunun varsa başlamadan önce doktoruna danış.'),
            ],
          ),
        ),
      ),
    );
  }
}

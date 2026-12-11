import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../backup.dart';
import '../data.dart';
import '../goals.dart';
import '../guncelleme.dart';
import '../koc.dart';
import '../store.dart';
import '../tema.dart';
import '../toparlanma.dart';
import '../util.dart';
import '../widgets.dart';
import 'antrenman_modu.dart';
import 'beslenme.dart';
import 'hedef.dart';
import 'hedef_sec.dart';
import 'kardiyo.dart';
import 'rapor.dart';
import 'toparlanma.dart';

/// Günün bölümü: Özet'te neyin öne çıkacağını belirler.
enum DayPart { sabah, gun, aksam }

DayPart dayPart(DateTime n) => n.hour >= 5 && n.hour < 11 ? DayPart.sabah : (n.hour >= 18 || n.hour < 5 ? DayPart.aksam : DayPart.gun);

class OzetScreen extends StatelessWidget {
  const OzetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final now = DateTime.now(), part = dayPart(now), t = today();
    final weighed = s.weights.isNotEmpty && s.weights.last.d == t;
    final day = s.daily[t];
    final doneToday = s.workouts.any((w) => w.d == t);
    final anyToday = (day?.totalKcal ?? 0) > 0 || (day?.su ?? 0) > 0 || doneToday;
    final pr = s.currentProgram;
    final planToday = pr.wd == null || pr.wd!.contains(now.weekday);
    final askRecovery = part != DayPart.aksam && planToday && !doneToday && s.active == null && !s.recovery.containsKey(t) && s.workouts.isNotEmpty;

    return Stack(children: [
      TabList('ozet', padding: const EdgeInsets.fromLTRB(16, 4, 16, 96), children: [
        const _Greeting(),
        const TabTip('ozet',
            'Burası günün özeti ve saate göre değişir: sabah tartı, gün içinde antrenman, akşam günün sonucu öne çıkar. '
            'Yeşil + ile yemek, su, kardiyo ve kilo ekle. Üstteki zil simgesinden hatırlatıcıları açabilirsin.'),
        const UpdateCard(),
        const BackupReminderCard(),
        if (part == DayPart.sabah && !weighed) const Enter(child: WeighCard()),
        if (part == DayPart.aksam && anyToday) const Enter(child: _DaySummary()),
        const CalorieCard(),
        const WaterCard(),
        if (askRecovery) const _RecoveryAsk(),
        const WorkoutCard(),
        CoachCard(coach(s, max: 6)),
        const GoalAskCard(),
        const _GoalCard(),
        const ReportTeaser(),
        const _DailyTargets(),
      ]),
      Positioned(
        right: 16,
        bottom: 16,
        child: FloatingActionButton(
          tooltip: 'Hızlı ekle',
          heroTag: null,
          backgroundColor: FitColors.of(context).green,
          foregroundColor: FitColors.of(context).onGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          onPressed: () => showQuickAdd(context),
          child: const Icon(Icons.add, size: 28),
        ),
      ),
    ]);
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();
  @override
  Widget build(BuildContext context) {
    final p = StoreScope.of(context).profile!;
    final n = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Muted('${gunUzun[n.weekday - 1]}, ${fd(today())}', size: 14),
        Text('${greeting()}${p.ad.isNotEmpty ? ', ${p.ad}' : ''}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.2)),
      ]),
    );
  }
}

/// Kalori ve protein halkası, makrolar.
class CalorieCard extends StatelessWidget {
  const CalorieCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.calc(), t = FitColors.of(context);
    final d = s.daily[today()];
    final kcal = d?.totalKcal ?? 0, goal = s.kcalGoal(), burned = s.burned(today());
    final left = goal - kcal;
    final over = kcal > goal * c.overLimit;
    final label = left >= 0 ? (c.gain ? 'kcal daha ye' : 'kcal kaldı') : (c.gain ? 'hedefin üstü' : 'kcal fazla');
    Widget macro(String ad, int v, int h, Color col) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(alignment: WrapAlignment.spaceBetween, children: [
              Muted('$ad  '),
              Text('$v / $h g', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
            ]),
            const SizedBox(height: 3),
            Bar(v / (h < 1 ? 1 : h), color: col, height: 6),
          ]),
        );
    final ring = Ring(
      value: kcal / goal,
      inner: (d?.totalP ?? 0) / c.protein,
      color: over ? Theme.of(context).colorScheme.error : t.green,
      innerColor: t.violet,
      track: t.track,
      label: '$kcal / $goal kalori, ${d?.totalP ?? 0} / ${c.protein} gram protein',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(38),
          child: FittedBox(
            child: Column(children: [
              CountUp(left.abs(), (v) => fint(v), style: numStyle(44)),
              Text(label, style: TextStyle(fontSize: 14, color: t.mute)),
            ]),
          ),
        ),
      ),
    );
    final macros = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      macro('Protein', d?.totalP ?? 0, c.protein, proteinColor),
      macro('Karbonhidrat', d?.totalK ?? 0, c.carb, warnColor),
      macro('Yağ', d?.totalY ?? 0, c.fat, fatTone),
      Muted('${fint(kcal)} / ${fint(goal)} kcal'),
    ]);
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    return SectionCard(children: [
      LayoutBuilder(
        builder: (_, box) => big || box.maxWidth < 290
            ? Column(children: [ring, const SizedBox(height: 14), macros])
            : Row(children: [ring, const SizedBox(width: 18), Expanded(child: macros)]),
      ),
      if (burned > 0) ...[
        const SizedBox(height: 10),
        Muted('Bugün hareketle ≈ $burned kcal yaktın; hedefine +${goal - c.kcal} kcal eklendi.', size: 13),
      ],
    ]);
  }
}

/// Bardak bardak dolan su kartı.
class WaterCard extends StatelessWidget {
  const WaterCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final su = s.daily[today()]?.su ?? 0, goal = s.calc().su;
    final n = goal.clamp(1, 16);
    void add(int k) {
      HapticFeedback.selectionClick();
      s.update(() => s.todayDaily.su += k);
    }

    return SectionCard(children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
              Text('$su / $goal', style: numStyle(26)),
              Muted(su >= goal ? 'bardak · hedef tamam' : 'bardak su', size: 14),
              if (su > 0)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => add(-1),
                  child: Tooltip(
                    message: 'Bir bardak azalt',
                    child: Padding(padding: const EdgeInsets.all(12), child: Icon(Icons.remove_circle_outline, size: 22, color: t.mute)),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              for (var i = 0; i < n; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      height: 22,
                      color: t.track,
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: i < su ? 1 : 0),
                        duration: motion(context, 260),
                        curve: fitEase,
                        builder: (_, v, _) => FractionallySizedBox(heightFactor: v, widthFactor: 1, child: ColoredBox(color: t.blue)),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ]),
        ),
        const SizedBox(width: 14),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: t.blue,
            foregroundColor: t.onBlue,
            minimumSize: const Size(56, 56),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 18, fontWeight: FontWeight.w700),
          ),
          onPressed: () => add(1),
          child: const Text('+1', semanticsLabel: 'Bir bardak su ekle'),
        ),
      ]),
    ]);
  }
}

/// Sabah tartısı: −/+ ile ayarla, kaydet.
class WeighCard extends StatelessWidget {
  const WeighCard({super.key});
  @override
  Widget build(BuildContext context) => const HeroCard(children: [WeighForm()]);
}

class WeighForm extends StatefulWidget {
  final VoidCallback? onSaved;
  const WeighForm({super.key, this.onSaved});
  @override
  State<WeighForm> createState() => _WeighFormState();
}

class _WeighFormState extends State<WeighForm> {
  double? _kg;

  Future<void> _type(double now) async {
    final c = TextEditingController(text: f1(now));
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Kilon'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'kg'),
          onSubmitted: (v) => Navigator.pop(d, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Tamam')),
        ],
      ),
    );
    final kg = parseNum(v);
    if (kg == null || !mounted) return;
    if (kg < 25 || kg > 350) return toast(context, 'Geçerli bir kilo gir');
    setState(() => _kg = kg);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final last = s.weights.lastOrNull;
    final kg = _kg ?? s.currentWeight!;
    Widget round(IconData i, String tip, double d) => IconButton.filled(
          tooltip: tip,
          style: IconButton.styleFrom(backgroundColor: t.heroBtn, foregroundColor: t.onHero, minimumSize: const Size(56, 56)),
          onPressed: () => setState(() => _kg = (((kg + d) * 10).round() / 10).clamp(25, 350).toDouble()),
          icon: Icon(i, size: 26),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(widget.onSaved == null ? 'Sabah tartısı' : 'Bugünkü kilon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.onHero)),
        if (last != null) Text('${last.d == today() ? 'bugün' : fd(last.d)} ${f1(last.kg)} kg', style: TextStyle(fontSize: 14, color: t.onHeroMute)),
      ]),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        round(Icons.remove, '100 gram azalt', -.1),
        Flexible(
          child: InkWell(
            onTap: () => _type(kg),
            borderRadius: BorderRadius.circular(16),
            child: Semantics(
              button: true,
              label: 'Kiloyu yazarak gir',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(kg.toStringAsFixed(1).replaceAll('.', ','), style: numStyle(60, color: t.onHero)),
                    Text(' kg', style: TextStyle(fontSize: 18, color: t.onHeroMute)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        round(Icons.add, '100 gram artır', .1),
      ]),
      const SizedBox(height: 14),
      HeroButton('Kaydet', onPressed: () {
        s.addWeight(today(), kg);
        HapticFeedback.lightImpact();
        toast(context, 'Kilo kaydedildi');
        widget.onSaved?.call();
      }),
    ]);
  }
}

Future<void> showWeighSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.of(context).hero,
      builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: WeighForm(onSaved: () => Navigator.pop(c)))),
    );

/// Akşam: günün sonucu.
class _DaySummary extends StatelessWidget {
  const _DaySummary();

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.calc(), t = FitColors.of(context), td = today();
    final d = s.daily[td];
    final kcal = d?.totalKcal ?? 0, goal = s.kcalGoal(), su = d?.su ?? 0;
    final done = s.workouts.where((w) => w.d == td).lastOrNull;
    final pr = s.currentProgram;
    final planned = pr.wd?.contains(DateTime.now().weekday) ?? false;
    final kcalOk = c.gain ? kcal >= goal * .95 : (kcal > 0 && kcal <= goal * 1.1 && kcal >= goal * .75);
    final rows = <(String, String, bool)>[
      (
        kcal == 0
            ? 'Yemek kaydı yok'
            : kcalOk
                ? 'Kalori hedefte'
                : kcal > goal
                    ? 'Kalori ${fint(kcal - goal)} fazla'
                    : 'Kaloriye ${fint(goal - kcal)} kaldı',
        '${fint(kcal)} / ${fint(goal)}',
        kcalOk
      ),
      if (done != null) ('Antrenman tamam', '${done.dur} dk', true) else if (planned) ('Antrenman yapılmadı', 'plan günü', false),
      (su >= c.su ? 'Su tamam' : 'Su: ${c.su - su} bardak kaldı', '$su / ${c.su}', su >= c.su),
    ];
    final good = rows.where((r) => r.$3).length;
    final title = good == rows.length ? 'Harika bir gün' : (c.gain && kcal > 0 && !kcalOk && kcal < goal ? 'Bir öğün daha kaldı' : (good >= rows.length - 1 && rows.length > 1 ? 'Bugün iyi gitti' : 'Günün özeti'));
    return HeroCard(children: [
      Text(title, style: numStyle(32, color: t.onHero)),
      const SizedBox(height: 12),
      for (var i = 0; i < rows.length; i++)
        Enter(
          delay: 150 + i * 110,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: rows[i].$3 ? t.heroCta : t.heroBtn, shape: BoxShape.circle),
                child: Icon(rows[i].$3 ? Icons.check : Icons.priority_high, size: 18, color: rows[i].$3 ? t.onHeroCta : t.onHero),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(rows[i].$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              Text(rows[i].$2, style: TextStyle(color: t.onHeroMute, fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
          ),
        ),
    ]);
  }
}

/// Sıradaki / süren / biten antrenman.
class WorkoutCard extends StatelessWidget {
  const WorkoutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = FitColors.of(context);
    final pr = s.currentProgram;
    final i = s.nextIndex(), nd = pr.gun[i];
    final wc = s.weekCount(), goal = s.profile!.gun, td = today();
    final doneToday = s.workouts.any((w) => w.d == td);
    final wd = DateTime.now().weekday;
    final rest = pr.wd != null && !pr.wd!.contains(wd);
    final rec = s.recovery[td];
    final head = s.active != null
        ? 'Antrenman sürüyor'
        : doneToday
            ? 'Bugünkü antrenman tamam · sıradaki'
            : rest
                ? 'Bugün dinlenme günün · sıradaki'
                : pr.wd != null
                    ? 'Bugünkü antrenman'
                    : 'Sıradaki antrenman';
    return HeroCard(children: [
      Text(head, style: TextStyle(fontSize: 14, color: t.onHeroMute)),
      const SizedBox(height: 2),
      Text(s.active?.name ?? s.dayLabel(pr, i), style: numStyle(32, color: t.onHero)),
      const SizedBox(height: 4),
      if (s.active == null) Text(nd.ex.map((e) => exById[e.id]!.ad).join(', '), style: TextStyle(fontSize: 14, color: t.onHeroMute)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (wc / goal).clamp(0, 1)),
              duration: motion(context, 800),
              curve: fitEase,
              builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 8, color: t.heroCta, backgroundColor: t.heroBtn),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text('Bu hafta $wc / $goal', style: TextStyle(fontSize: 14, color: t.onHeroMute, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
      const SizedBox(height: 14),
      if (s.active != null)
        HeroButton('Antrenmana dön', icon: Icons.play_arrow, onPressed: () => openFocus(context))
      else ...[
        if (rec != null && rec.durum != Readiness.hazir && !doneToday) ...[
          Text(
              rec.durum == Readiness.hafif
                  ? 'Toparlanman ${rec.puan}/100: hafif antrenman öneriyorum.'
                  : 'Toparlanman ${rec.puan}/100: bugün dinlenmek daha iyi.',
              style: TextStyle(color: t.onHeroMute)),
          const SizedBox(height: 10),
          HeroButton('Hafif antrenmanı başlat', icon: Icons.play_arrow, onPressed: () => startAndFocus(context, i, light: true)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: t.onHero, minimumSize: const Size.fromHeight(48)),
            onPressed: () => startAndFocus(context, i),
            child: const Text('Yine de normal başlat'),
          ),
        ] else
          HeroButton('Antrenmanı başlat', icon: Icons.play_arrow, onPressed: () => startAndFocus(context, i)),
      ],
    ]);
  }
}

class _RecoveryAsk extends StatelessWidget {
  const _RecoveryAsk();
  @override
  Widget build(BuildContext context) {
    final t = FitColors.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Icon(Icons.bedtime_outlined, color: t.greenText),
        title: const Text('Bugün nasılsın?', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: const Text('Uykuna göre antrenmanını ayarlayalım'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openRecovery(context),
      ),
    );
  }
}

/// "Koçun" kartı: en önemli mesaj; diğerleri istenince açılır.
class CoachCard extends StatefulWidget {
  final List<CoachMsg> msgs;
  const CoachCard(this.msgs, {super.key});
  @override
  State<CoachCard> createState() => _CoachCardState();
}

class _CoachCardState extends State<CoachCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final msgs = widget.msgs;
    if (msgs.isEmpty) return const SizedBox.shrink();
    final t = FitColors.of(context);
    (IconData, Color) look(CoachKind k) => switch (k) {
          CoachKind.odul => (Icons.card_giftcard, t.amber),
          CoachKind.tebrik => (Icons.celebration, t.greenText),
          CoachKind.oneri => (Icons.lightbulb_outline, t.blue),
          CoachKind.bilgi => (Icons.info_outline, t.mute),
        };
    Widget row(CoachMsg m) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: look(m.kind).$2.withValues(alpha: .13), shape: BoxShape.circle),
            child: Icon(look(m.kind).$1, size: 20, color: look(m.kind).$2),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 6), child: Text(m.text, style: const TextStyle(height: 1.35)))),
        ]);
    final more = msgs.length - 1;
    return SectionCard(title: 'Koçun', children: [
      row(msgs.first),
      AnimatedSize(
        duration: motion(context, 260),
        curve: fitEase,
        alignment: Alignment.topCenter,
        child: _open
            ? Column(children: [
                for (final m in msgs.skip(1)) ...[const Divider(height: 22), row(m)],
              ])
            : const SizedBox(width: double.infinity),
      ),
      if (more > 0)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: () => setState(() => _open = !_open), child: Text(_open ? 'Daha az göster' : '$more öneri daha')),
        ),
    ]);
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard();

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final p = s.profile!, c = s.calc(), w = c.w;
    final cs = Theme.of(context).colorScheme;
    final start = p.kilo; // profildeki başlangıç kilosu (aynı gün düzeltilen tartı onu değiştirmesin)
    final diff = w - start;
    final done = (start - p.hedef).abs() < .01 ? 1.0 : ((start - w) / (start - p.hedef)).clamp(0.0, 1.0);
    final good = switch (c.amac) { 'ver' => diff < 0, 'al' => diff > 0, _ => diff.abs() <= 1 };
    final next = s.nextMilestone, gp = s.goalPlan(), r = s.rate();
    String? rt, warn;
    if (r != null) {
      rt = 'Son 4 haftada haftalık ${r > 0 ? '+' : ''}${f1(r)} kg.';
      if (c.amac == 'ver' && r < -w * 0.01) {
        warn = 'Bu hız fazla; biraz daha fazla yemek kas kaybını önler.';
      } else if (c.amac == 'ver' && r < 0) {
        rt += ' Bu hızla hedefe yaklaşık ${((w - p.hedef) / -r).ceil()} hafta.';
      } else if (c.gain && r > 0.5) {
        warn = 'Bu hız fazla; alınanın çoğu kas olsun diye günde 100-150 kcal azaltabilirsin.';
      } else if (c.gain && r < -0.1) {
        warn = 'Kilo almak için yediğin yetmiyor; günde 200-300 kcal eklemeyi dene.';
      }
      if (c.gain && r > 0.05) rt += ' Bu hızla hedefe yaklaşık ${((p.hedef - w) / r).ceil()} hafta.';
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openGoal(context),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('Hedefin', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ]),
            const SizedBox(height: 12),
            StatRow([
              Stat(f1(w), 'kg şu an'),
              Stat('${diff > 0 ? '+' : ''}${f1(diff)}', 'kg değişim', color: good ? accent : null),
              Stat(f1(p.hedef), 'kg hedef'),
            ]),
            const SizedBox(height: 12),
            Row(children: [const Expanded(child: Muted('Hedefe ilerleme')), Muted('%${(done * 100).round()}')]),
            const SizedBox(height: 6),
            Bar(done),
            if (next != null || gp != null || s.goalReached) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (s.goalReached)
                  Pill(Icon(Icons.emoji_events, size: 18, color: readable(context, warnColor)), 'Hedefe ulaştın!')
                else if (next != null && !next.last)
                  Pill(Icon(Icons.flag_outlined, size: 18, color: cs.primary), 'Ara hedef ${f1(next.kg)} kg · ${f1((w - next.kg).abs())} kg kaldı'),
                if (gp != null && !gp.passed && !s.goalReached)
                  Pill(
                    Icon(gp.unsafe ? Icons.warning_amber : Icons.event, size: 18, color: gp.unsafe ? readable(context, warnColor) : cs.primary),
                    '${fd(gp.date)} · haftada ${f1(gp.needPerWeek)} kg',
                  ),
              ]),
            ],
            if (rt != null) ...[const SizedBox(height: 10), Muted(rt)],
            if (warn != null) Muted(warn, color: warnColor),
          ]),
        ),
      ),
    );
  }
}

class _DailyTargets extends StatelessWidget {
  const _DailyTargets();

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.calc(), p = s.profile!;
    final tips = tipsFor(c.amac);
    final tip = tips[DateTime.now().millisecondsSinceEpoch ~/ 86400000 % tips.length];
    final bmiGoal = p.hedef / ((p.boy / 100) * (p.boy / 100));
    return SectionCard(title: 'Günlük hedeflerin', children: [
      StatRow([Stat(fint(c.kcal), 'kcal / gün'), Stat('${c.protein} g', 'protein / gün'), Stat(f1(c.bmi), 'VKİ · ${c.bmiAd}')]),
      const SizedBox(height: 10),
      Muted('Günlük yaktığın tahmini enerji: ${fint(c.tdee.round())} kcal. '
          '${c.amac == 'ver' ? 'Kilo vermek için bunun ~450 kcal altı hedeflendi.' : c.gain ? 'Kilo almak için ~250 kcal üstü hedeflendi.' : p.odak == 'guc' ? 'Güçlenmek için ~100 kcal üstü hedeflendi.' : 'Kilonu korumak için bu kadar ye.'} '
          'Bunlar tahmindir; 2-3 hafta kilonu izleyip gerekirse ayarla.'),
      if (c.gain && c.bmi >= 30) ...[
        const SizedBox(height: 8),
        const Muted('Boyuna göre kilon zaten yüksek. Kilo almak yerine aynı kiloda kas kazanmayı düşünebilirsin.', color: warnColor),
      ],
      if (bmiGoal < 18.5) ...[
        const SizedBox(height: 8),
        const Muted('Hedef kilon boyuna göre sağlıklı aralığın altında kalıyor. Hedefini gözden geçirmeni öneririm.', color: warnColor),
      ],
      const Divider(height: 28),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.tips_and_updates_outlined, size: 20, color: FitColors.of(context).greenText),
        const SizedBox(width: 10),
        Expanded(child: Text(tip)),
      ]),
    ]);
  }
}

/// "+" düğmesi: en sık yapılan kayıtlar.
Future<void> showQuickAdd(BuildContext context) {
  final s = StoreScope.of(context);
  final t = FitColors.of(context);
  final gain = s.calc().gain;
  final last = s.recentFoods(1).firstOrNull;
  void addFood(FoodEntry e) {
    final d = today();
    s.addFood(d, e);
    HapticFeedback.lightImpact();
    toastUndo(context, '${e.ad} eklendi, ${e.totalKcal.round()} kcal', () => s.removeFood(d, e));
  }

  final items = <(IconData, Color, String, String, void Function())>[
    (Icons.restaurant, t.greenText, 'Yemek', 'Listeden seç, barkod okut ya da kendin ekle', () => showFoodPicker(context, today(), mealForNow())),
    if (last != null)
      (Icons.replay, t.greenText, 'Son yediğin', '${last.ad}, ${last.kcal.round()} kcal', () => addFood(FoodEntry(mealForNow(), last.ad, last.kcal, last.p, 1, k: last.k, y: last.y))),
    if (gain)
      (
        Icons.blender_outlined,
        t.greenText,
        'Yoğun ara öğün',
        'Süt, muz, fıstık ezmesi, ≈ 526 kcal',
        () => addFood(FoodEntry('ara', 'Süt, muz, fıstık ezmesi', 526, 21, 1, k: 49, y: 30)),
      ),
    (Icons.water_drop_outlined, t.blue, 'Su', 'Bir bardak', () {
      HapticFeedback.selectionClick();
      s.update(() => s.todayDaily.su++);
      toastUndo(context, 'Bir bardak su eklendi', () => s.update(() => s.todayDaily.su--));
    }),
    (Icons.directions_walk, t.amber, 'Kardiyo / yürüyüş', 'Süre ve mesafe gir', () => showCardioSheet(context)),
    (Icons.monitor_weight_outlined, t.mute, 'Tartı', 'Bugünkü kilon', () => showWeighSheet(context)),
  ];
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(padding: EdgeInsets.fromLTRB(6, 0, 6, 10), child: Text('Hızlı ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          for (var i = 0; i < items.length; i++)
            Enter(
              delay: 60 + i * 40,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: t.bg,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14)),
                      child: Icon(items[i].$1, color: items[i].$2),
                    ),
                    title: Text(items[i].$3, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(items[i].$4),
                    onTap: () {
                      Navigator.pop(c);
                      items[i].$5();
                    },
                  ),
                ),
              ),
            ),
        ]),
      ),
    ),
  );
}

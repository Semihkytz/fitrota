import 'package:flutter/material.dart';

import '../badges.dart';
import '../tema.dart';
import '../util.dart';
import '../widgets.dart';

const _ayAd = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

/// Haftalık seri kartı.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final cur = s.weekStreak(), best = s.bestWeekStreak(), wc = s.weekCount(), goal = s.profile!.gun;
    final left = goal - wc;
    return SectionCard(children: [
      Row(children: [
        Icon(Icons.local_fire_department, size: 44, color: cur > 0 ? fillTone(context, warnColor) : Theme.of(context).colorScheme.outlineVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cur > 0 ? '$cur haftalık seri' : 'Seri henüz yok',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Muted(left > 0
                ? 'Bu hafta hedefe $left antrenman kaldı${cur > 0 ? ' — seriyi koru!' : '.'}'
                : 'Bu haftanın hedefi tamam 🎉'),
            if (best > cur) Muted('En iyi serin: $best hafta', size: 12),
          ]),
        ),
      ]),
    ]);
  }
}

class CalendarCard extends StatefulWidget {
  const CalendarCard({super.key});
  @override
  State<CalendarCard> createState() => _CalendarCardState();
}

class _CalendarCardState extends State<CalendarCard> {
  late DateTime _month;
  String _sel = today();

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final workoutDays = {for (final w in s.workouts) w.d};
    final weightDays = {for (final w in s.weights) w.d};
    final cardioDays = {for (final c in s.cardio) c.d};
    final first = _month, lead = first.weekday - 1;
    final daysIn = DateTime(first.year, first.month + 1, 0).day;
    final now = DateTime.now();
    final isCurMonth = first.year == now.year && first.month == now.month;
    final monthCount = workoutDays.where((d) => d.startsWith('${first.year}-${first.month.toString().padLeft(2, '0')}')).length;

    final cells = <Widget>[
      for (final g in ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz']) Center(child: Muted(g, size: 11)),
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var day = 1; day <= daysIn; day++) _cell(iso(DateTime(first.year, first.month, day)), day, workoutDays, weightDays, cardioDays, cs),
    ];

    final selW = s.workouts.where((w) => w.d == _sel).toList();
    final selKg = s.weights.where((w) => w.d == _sel).map((w) => w.kg).firstOrNull;
    final selD = s.daily[_sel];
    final selC = s.cardioOn(_sel);

    return SectionCard(children: [
      Row(children: [
        IconButton(tooltip: 'Önceki ay', onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Column(children: [
            Text('${_ayAd[first.month - 1]} ${first.year}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Muted('$monthCount antrenman', size: 12),
          ]),
        ),
        IconButton(tooltip: 'Sonraki ay', onPressed: isCurMonth ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right)),
      ]),
      const SizedBox(height: 6),
      GridView.count(crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 4, crossAxisSpacing: 4, children: cells),
      const SizedBox(height: 8),
      Wrap(spacing: 12, runSpacing: 4, children: [
        for (final (dot, ad) in [
          (_legendDot(FitColors.of(context).green, filled: true), 'Antrenman'),
          (_legendDot(FitColors.of(context).green.withValues(alpha: .28), filled: true), 'Kardiyo'),
          (_legendDot(FitColors.of(context).blue), 'Kilo kaydı'),
        ])
          Row(mainAxisSize: MainAxisSize.min, children: [dot, const SizedBox(width: 4), Muted(ad, size: 12)]),
      ]),
      const Divider(height: 24),
      Text(_sel == today() ? 'Bugün' : fd(_sel), style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      if (selW.isEmpty && selC.isEmpty && selKg == null && (selD == null || (selD.su == 0 && selD.totalKcal == 0)))
        const Muted('Bu gün için kayıt yok.')
      else ...[
        for (final w in selW) _line(Icons.fitness_center, '${w.name} · ${w.dur} dk · ${w.setCount} set'),
        for (final c in selC) _line(c.type.icon, '${c.label} · ≈ ${c.kcal} kcal'),
        if (selKg != null) _line(Icons.monitor_weight, '${f1(selKg)} kg'),
        if (selD != null && selD.totalKcal > 0) _line(Icons.restaurant, '${selD.totalKcal} kcal · ${selD.totalP} g protein'),
        if (selD != null && selD.su > 0) _line(Icons.water_drop, '${selD.su} bardak su'),
      ],
    ]);
  }

  Widget _line(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          Icon(i, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(child: Muted(t)),
        ]),
      );

  Widget _legendDot(Color c, {bool filled = false}) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(shape: BoxShape.circle, color: filled ? c : null, border: filled ? null : Border.all(color: c, width: 2)),
      );

  Widget _cell(String d, int day, Set<String> wd, Set<String> kd, Set<String> cd, ColorScheme cs) {
    final c = !wd.contains(d) && cd.contains(d);
    final w = wd.contains(d), k = kd.contains(d), t = d == today(), sel = d == _sel, future = d.compareTo(today()) > 0;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: future ? null : () => setState(() => _sel = d),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: w ? FitColors.of(context).green : (c ? FitColors.of(context).green.withValues(alpha: .28) : null),
          border: sel ? Border.all(color: cs.onSurface, width: 2) : (t ? Border.all(color: FitColors.of(context).green, width: 1.5) : null),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Text('$day',
              style: TextStyle(
                fontSize: 13,
                fontWeight: w || t ? FontWeight.w700 : FontWeight.w400,
                color: w ? FitColors.of(context).onGreen : (future ? cs.outlineVariant : cs.onSurface),
              )),
          if (k)
            Positioned(
              bottom: 3,
              child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: w ? FitColors.of(context).onGreen : FitColors.of(context).blue)),
            ),
        ]),
      ),
    );
  }
}

class BadgesCard extends StatelessWidget {
  const BadgesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final list = evaluateBadges(s);
    final earned = list.where((b) => s.badges.containsKey(b.def.id)).length;
    return SectionCard(
      title: 'Rozetler',
      trailing: Muted('$earned / ${list.length}'),
      children: [
        LayoutBuilder(builder: (c, box) {
          final line = MediaQuery.textScalerOf(c).scale(12) * 1.4;
          return GridView(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: box.maxWidth > 480 ? 4 : (line > 26 ? 2 : 3),
              mainAxisExtent: 84 + line * 2, // simge + en fazla iki satır ad
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final b in list) _BadgeTile(b, s.badges[b.def.id])],
          );
        }),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeStatus b;
  final String? date;
  const _BadgeTile(this.b, this.date);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final got = date != null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: Icon(b.def.icon, size: 40, color: got ? warnColor : cs.outline),
          title: Text(b.def.ad),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(b.def.desc, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (got) Muted('${fd(date!)} tarihinde kazandın 🎉') else ...[Bar(b.progress), const SizedBox(height: 6), Muted(badgeProgressText(b))],
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tamam'))],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(alignment: Alignment.center, children: [
              if (!got)
                Positioned.fill(
                  child: CircularProgressIndicator(value: b.progress, strokeWidth: 3, color: FitColors.of(context).green, backgroundColor: cs.surfaceContainerHighest),
                ),
              CircleAvatar(
                radius: got ? 28 : 23,
                backgroundColor: got ? warnColor.withValues(alpha: .2) : cs.surfaceContainerHighest,
                child: Icon(b.def.icon, color: got ? readable(context, warnColor) : cs.outline, size: 26),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Text(b.def.ad,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: got ? null : cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

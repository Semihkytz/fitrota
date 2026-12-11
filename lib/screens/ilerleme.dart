import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';
import '../widgets.dart';
import 'rapor.dart';
import 'takvim.dart';

class IlerlemeScreen extends StatefulWidget {
  const IlerlemeScreen({super.key});
  @override
  State<IlerlemeScreen> createState() => _IlerlemeScreenState();
}

class _IlerlemeScreenState extends State<IlerlemeScreen> {
  String? _ex;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final ws = s.workouts;
    const top = [StreakCard(), CalendarCard(), BadgesCard(), ReportTeaser()];
    const tip = TabTip('ilerleme',
        'Haftalık raporun, antrenman takvimin, serin ve rozetlerin burada. Antrenman yaptıkça her hareketin güç grafiği ve kişisel rekorların da burada birikir.');
    if (ws.isEmpty) {
      return TabList('ilerleme', padding: const EdgeInsets.all(12), children: const [
        tip,
        ReportTeaser(),
        StreakCard(),
        CalendarCard(),
        BadgesCard(),
        SectionCard(children: [Empty('İlk antrenmanını tamamladığında güç gelişimin ve rekorların burada görünecek.')]),
      ]);
    }
    final ids = <String>{for (final w in ws) for (final i in w.items) if (exById.containsKey(i.ex)) i.ex}.toList();
    if (!ids.contains(_ex)) _ex = ids.first;
    final e = exById[_ex]!;

    // Seçilen hareketin antrenman başına en iyi değeri
    final series = <(String, double, double)>[];
    for (final w in ws) {
      for (final it in w.items.where((i) => i.ex == _ex && i.sets.isNotEmpty)) {
        series.add((w.d, it.sets.map((x) => x.kg).reduce(math.max), it.sets.map((x) => x.reps).reduce(math.max)));
      }
    }
    final byKg = series.any((x) => x.$2 > 0);
    final pts = <ChartPoint>[];
    for (final x in series) {
      final y = byKg ? x.$2 : x.$3;
      if (pts.isNotEmpty && pts.last.x == x.$1) {
        pts[pts.length - 1] = ChartPoint(x.$1, math.max(pts.last.y, y));
      } else {
        pts.add(ChartPoint(x.$1, y));
      }
    }

    // Son 8 hafta
    final weeks = <(String, int)>[];
    var d = parseIso(weekStart(today()));
    for (var i = 0; i < 8; i++) {
      final a = iso(d), b = iso(d.add(const Duration(days: 7)));
      weeks.insert(0, (fd(a).split(' ').take(2).join(' '), ws.where((w) => w.d.compareTo(a) >= 0 && w.d.compareTo(b) < 0).length));
      d = d.subtract(const Duration(days: 7));
    }

    final mins = ws.fold(0, (a, w) => a + w.dur);
    final vol = ws.fold(0.0, (a, w) => a + w.volume);

    // Kişisel rekorlar
    final prs = <(String, double, double, String)>[];
    for (final id in ids) {
      (double, double, String)? best;
      for (final w in ws) {
        for (final it in w.items.where((i) => i.ex == id)) {
          for (final x in it.sets) {
            if (best == null || x.kg > best.$1 || (x.kg == best.$1 && x.reps > best.$2)) best = (x.kg, x.reps, w.d);
          }
        }
      }
      if (best != null) prs.add((id, best.$1, best.$2, best.$3));
    }

    return TabList('ilerleme', padding: const EdgeInsets.all(12), children: [
      tip,
      top[3],
      top[0],
      SectionCard(children: [
        StatRow([
          Stat('${ws.length}', 'antrenman'),
          Stat(mins >= 120 ? '${f1(mins / 60)} sa' : '$mins dk', 'toplam süre'),
          Stat(vol >= 1000 ? '${f1(vol / 1000)} t' : '${vol.round()} kg', 'toplam hacim'),
        ]),
      ]),
      SectionCard(title: 'Haftalık antrenman sayısı', children: [
        BarChart(weeks, s.profile!.gun),
        const SizedBox(height: 6),
        Muted('Kesikli çizgi haftalık hedefin (${s.profile!.gun}). Son 8 hafta.'),
      ]),
      top[1],
      top[2],
      SectionCard(title: 'Hareket gelişimi', children: [
        DropdownButtonFormField<String>(
          key: ValueKey(ids.join()),
          initialValue: _ex,
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: [for (final id in ids) DropdownMenuItem(value: id, child: Text(exById[id]!.ad))],
          onChanged: (v) => setState(() => _ex = v),
        ),
        const SizedBox(height: 10),
        Muted(byKg ? 'Antrenman başına en yüksek ağırlık (kg)' : e.time ? 'Antrenman başına en uzun süre (sn)' : 'Antrenman başına en yüksek tekrar'),
        const SizedBox(height: 6),
        LineChart(pts),
      ]),
      SectionCard(title: 'Kişisel rekorlar', children: [
        for (final p in prs)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.emoji_events_outlined, color: readable(context, warnColor)),
            title: Text(exById[p.$1]!.ad),
            subtitle: Text(fd(p.$4)),
            trailing: Text(fmtSet(exById[p.$1], p.$2, p.$3), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
      ]),
    ]);
  }
}

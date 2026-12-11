import 'package:flutter/material.dart';

import '../report.dart';
import '../util.dart';
import '../widgets.dart';
import 'beslenme.dart' show protColor, carbColor, fatColor;

void openReport(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RaporScreen()));

class RaporScreen extends StatefulWidget {
  const RaporScreen({super.key});
  @override
  State<RaporScreen> createState() => _RaporScreenState();
}

class _RaporScreenState extends State<RaporScreen> {
  String _ws = defaultReportWeek();

  void _shift(int weeks) => setState(() => _ws = iso(parseIso(_ws).add(Duration(days: 7 * weeks))));

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final r = buildReport(s, _ws);
    final c = s.calc();
    final cs = Theme.of(context).colorScheme;
    final ch = r.weightChange;
    final isLatest = r.current;

    Widget macro(String ad, int? v, int goal, Color col) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [Expanded(child: Muted(ad)), Muted(v == null ? '–' : '$v / $goal g')]),
            const SizedBox(height: 4),
            Bar((v ?? 0) / goal, color: col),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Haftalık rapor')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Row(children: [
          IconButton(tooltip: 'Önceki hafta', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Column(children: [
              Text('${fd(r.start)} – ${fd(r.end)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Muted(r.current ? 'Bu hafta (${r.days}. gün)' : (daysBetween(r.start, today()) < 14 ? 'Geçen hafta' : ''), size: 12),
            ]),
          ),
          IconButton(tooltip: 'Sonraki hafta', onPressed: isLatest ? null : () => _shift(1), icon: const Icon(Icons.chevron_right)),
        ]),
        const SizedBox(height: 8),
        SectionCard(children: [
          StatRow([
            Stat('${r.workouts} / ${r.goal}', 'antrenman', color: r.workouts >= r.goal ? accent : null),
            Stat(ch == null ? '–' : '${ch > 0 ? '+' : ''}${f1(ch)}', 'kg (ortalama)',
                color: ch == null ? null : (switch (c.amac) { 'al' => ch > 0, 'ver' => ch < 0, _ => ch.abs() <= .4 } ? accent : null)),
            Stat(r.avgKcal == null ? '–' : '${r.avgKcal}', 'kcal / gün ort.'),
          ]),
        ]),
        SectionCard(title: 'Öneriler', children: [
          for (final t in r.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                  t.kind == TipKind.good ? Icons.check_circle : (t.kind == TipKind.warn ? Icons.error_outline : Icons.lightbulb_outline),
                  size: 20,
                  color: t.kind == TipKind.good ? readable(context, accent) : (t.kind == TipKind.warn ? readable(context, warnColor) : cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(t.text)),
              ]),
            ),
        ]),
        SectionCard(title: 'Antrenman', children: [
          StatRow([
            Stat('${r.minutes} dk', 'toplam süre'),
            Stat('${r.sets}', 'set'),
            Stat(r.volume >= 1000 ? '${f1(r.volume / 1000)} t' : '${r.volume.round()} kg', 'hacim'),
          ]),
          if (r.prs.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.emoji_events, color: readable(context, warnColor), size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('Rekor: ${r.prs.join(', ')}')),
            ]),
          ],
        ]),
        SectionCard(title: 'Kardiyo ve yürüyüş', children: [
          StatRow([
            Stat('${r.cardioMin} dk', 'toplam', color: r.cardioMin >= 150 ? accent : null),
            Stat('${r.cardioCount}', 'kayıt'),
            Stat('≈ ${r.cardioKcal}', 'kcal yakıldı'),
          ]),
          const SizedBox(height: 8),
          Bar(r.cardioMin / 150, color: waterColor),
          const SizedBox(height: 6),
          const Muted('Haftada 150 dakika orta tempoda hareket önerilir.', size: 12),
        ]),
        SectionCard(title: 'Kilo', children: [
          if (r.weight == null)
            const Muted('Bu hafta kilo kaydı yok.')
          else ...[
            Text('Bu haftanın ortalaması: ${f1(r.weight!)} kg', style: const TextStyle(fontWeight: FontWeight.w600)),
            if (r.prevWeight != null) Muted('Önceki hafta: ${f1(r.prevWeight!)} kg'),
            Muted('Hedef: ${f1(s.profile!.hedef)} kg · kalan ${f1((r.weight! - s.profile!.hedef).abs())} kg'),
          ],
          const SizedBox(height: 6),
          const Muted('Günlük kilo su ve tuza göre 1-2 kg oynayabilir; bu yüzden haftalık ortalamalar karşılaştırılır.', size: 12),
        ]),
        SectionCard(title: 'Beslenme', children: [
          if (r.loggedDays == 0)
            const Muted('Bu hafta yemek kaydı yok.')
          else ...[
            Muted('${r.days} günün ${r.loggedDays} gününde kayıt var · ${r.onTargetDays} gün kalori hedefine (±%10) uydun.'),
            macro('Protein (ort.)', r.avgP, c.protein, protColor),
            macro('Karbonhidrat (ort.)', r.avgK, c.carb, carbColor),
            macro('Yağ (ort.)', r.avgY, c.fat, fatColor),
          ],
          const SizedBox(height: 10),
          Row(children: [
            Icon(Icons.water_drop, color: readable(context, waterColor), size: 18),
            const SizedBox(width: 6),
            Expanded(child: Muted('Su hedefi: ${r.days} günün ${r.waterDays} gününde tuttu')),
          ]),
        ]),
      ]),
    );
  }
}

/// Özet ekranında rapora giden kısa kart.
class ReportTeaser extends StatelessWidget {
  const ReportTeaser({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final r = buildReport(s, defaultReportWeek());
    final ch = r.weightChange;
    final parts = [
      '${r.workouts}/${r.goal} antrenman',
      if (r.cardioMin > 0) '${r.cardioMin} dk kardiyo',
      if (ch != null) '${ch > 0 ? '+' : ''}${f1(ch)} kg',
      if (r.avgKcal != null) 'ort. ${r.avgKcal} kcal',
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.insights, color: readable(context, accent)),
        title: Text(r.current ? 'Bu haftanın raporu' : 'Geçen haftanın raporu', style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(parts.join(' · ')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openReport(context),
      ),
    );
  }
}

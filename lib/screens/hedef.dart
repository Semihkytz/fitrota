import 'package:flutter/material.dart';

import '../data.dart';
import '../goals.dart';
import '../util.dart';
import '../widgets.dart';
import 'hedef_sec.dart';

void openGoal(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const HedefScreen()));

class HedefScreen extends StatelessWidget {
  const HedefScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final p = s.profile!, w = s.currentWeight!;
    final cs = Theme.of(context).colorScheme;
    final ms = s.milestones();
    final next = ms.where((m) => !m.done).firstOrNull;
    final gp = s.goalPlan();
    final done = s.goalKeep ? 1.0 : ((p.kilo - w) / (p.kilo - p.hedef)).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Hedefim')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(padding: const EdgeInsets.all(12), children: [
            if (s.goalReached)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: accent.withValues(alpha: .2),
                child: ListTile(
                  leading: const Text('🏆', style: TextStyle(fontSize: 28)),
                  title: const Text('Hedefine ulaştın!', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('Kendini tebrik et. Şimdi kilonu korumak ya da yeni bir hedef koymak isteyebilirsin.'),
                  trailing: FilledButton(onPressed: () => editGoal(context, fresh: true), child: const Text('Yeni hedef')),
                ),
              ),
            SectionCard(
              title: s.goalKeep ? 'Hedef: kilonu korumak' : '${f1(p.kilo)} → ${f1(p.hedef)} kg',
              trailing: TextButton.icon(onPressed: () => editGoal(context), icon: const Icon(Icons.edit, size: 18), label: const Text('Değiştir')),
              children: [
                StatRow([
                  Stat(f1(w), 'kg şu an'),
                  Stat(s.goalKeep ? '–' : f1((w - p.hedef).abs()), 'kg kaldı'),
                  Stat(s.goalDate == null ? 'Yok' : fd(s.goalDate!), 'hedef tarihi'),
                ]),
                const SizedBox(height: 12),
                Row(children: [Expanded(child: Muted('${fd(s.goalFrom)} başladın')), Muted('%${(done * 100).round()}')]),
                const SizedBox(height: 6),
                Bar(done),
                if (gp != null) ...[const SizedBox(height: 14), _PlanInfo(gp)],
                if (s.goalDate == null && !s.goalKeep && !s.goalReached) ...[
                  const SizedBox(height: 10),
                  Muted('Bir tarih koyarsan haftada ne kadar ${s.goalDown ? 'vermen' : 'alman'} gerektiğini ve bu gidişle ne zaman varacağını gösteririm.'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(onPressed: () => editGoal(context), icon: const Icon(Icons.event), label: const Text('Hedef tarihi ekle')),
                  ),
                ],
              ],
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon((odaklar[p.odak] ?? odaklar[s.calc().amac]!).icon, color: cs.primary),
                title: Text((odaklar[p.odak] ?? odaklar[s.calc().amac]!).ad, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Seviye: ${seviyeler[p.seviye]}. Hedef türünü ve programı değiştir'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openGoalPicker(context),
              ),
            ),
            if (ms.length > 1)
              SectionCard(title: 'Ara hedefler', children: [
                const Muted('Büyük hedefi küçük adımlara böldüm. Her birine ulaştığında kutlayacağız.'),
                const SizedBox(height: 8),
                for (final m in ms)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      m.done ? Icons.check_circle : (m.kg == next?.kg ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                      color: m.done ? readable(context, accent) : (m.kg == next?.kg ? cs.primary : cs.outline),
                    ),
                    title: Text('${f1(m.kg)} kg${m.last ? ' · ana hedef' : ''}',
                        style: TextStyle(fontWeight: m.kg == next?.kg ? FontWeight.w800 : FontWeight.w600)),
                    trailing: Muted(m.done ? '${fd(m.hit!)} ulaştın' : (m.kg == next?.kg ? '${f1((w - m.kg).abs())} kg kaldı' : '')),
                  ),
              ]),
            if (s.goalHistory.isNotEmpty)
              SectionCard(title: 'Önceki hedefler', children: [
                for (final g in s.goalHistory.reversed)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(g.reached ? Icons.emoji_events : Icons.flag_outlined, color: g.reached ? readable(context, warnColor) : cs.outline),
                    title: Text('${f1(g.start)} → ${f1(g.hedef)} kg', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${fd(g.from)} – ${fd(g.to)}${g.reached ? ' · ulaşıldı' : ''}'),
                  ),
              ]),
          ]),
        ),
      ),
    );
  }
}

class _PlanInfo extends StatelessWidget {
  final GoalPlan gp;
  const _PlanInfo(this.gp);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget line(IconData i, String t, {Color? c}) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18, color: c == null ? cs.onSurfaceVariant : readable(context, c)),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: TextStyle(color: c == null ? null : readable(context, c)))),
          ]),
        );
    if (gp.passed) return line(Icons.event_busy, 'Hedef tarihin (${fd(gp.date)}) geçti. Yeni bir tarih seçebilirsin.', c: warnColor);
    final weeks = (gp.daysLeft / 7).ceil();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      line(Icons.event, '${fd(gp.date)} için $weeks hafta, ${f1(gp.remain)} kg kaldı'),
      line(Icons.speed, 'Gereken: haftada ${f1(gp.needPerWeek)} kg', c: gp.unsafe ? warnColor : null),
      if (gp.ratePerWeek != null)
        line(gp.ratePerWeek! >= gp.needPerWeek ? Icons.check_circle : Icons.trending_flat,
            'Son 4 haftadaki hızın: haftada ${f1(gp.ratePerWeek!.clamp(0, 99))} kg', c: gp.ratePerWeek! >= gp.needPerWeek ? accent : null)
      else
        line(Icons.info_outline, 'Hızını hesaplamak için en az 1 haftalık tartı kaydı gerekiyor.'),
      if (gp.eta != null) line(Icons.flag, 'Bu gidişle tahmini varış: ${fd(gp.eta!)}', c: gp.onTrack ? accent : null),
      if (gp.unsafe)
        line(Icons.warning_amber, 'Bu hız sağlıklı sınırın (haftada ${f1(gp.maxSafe)} kg) üstünde. Tarihi biraz ileri almanı öneririm.', c: warnColor),
    ]);
  }
}

/// Hedef kilo ve tarihini düzenler. [fresh]: hedefe ulaşıldı, yeni hedef koyuluyor.
Future<void> editGoal(BuildContext context, {bool fresh = false}) async {
  final s = StoreScope.of(context);
  final p = s.profile!;
  final kgC = TextEditingController(text: fresh ? '' : f1(p.hedef));
  String? date = fresh ? null : s.goalDate;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(fresh ? 'Yeni hedef' : 'Hedefim'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: kgC,
            autofocus: fresh,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Hedef kilo', suffixText: 'kg', border: OutlineInputBorder(), isDense: true),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(date == null ? 'Hedef tarihi seç (isteğe bağlı)' : 'Hedef tarihi: ${fd(date!)}'),
            onPressed: () async {
              final now = DateTime.now();
              final d = await showDatePicker(
                context: c,
                initialDate: date != null ? DateTime.parse(date!) : now.add(const Duration(days: 90)),
                firstDate: now.add(const Duration(days: 7)),
                lastDate: now.add(const Duration(days: 730)),
                helpText: 'Hedef tarihi',
              );
              if (d != null) set(() => date = iso(d));
            },
          ),
          if (date != null) TextButton(onPressed: () => set(() => date = null), child: const Text('Tarihi kaldır')),
          const SizedBox(height: 6),
          Muted('Hedef kiloyu değiştirirsen şimdiki hedef "Önceki hedefler"e taşınır, yeni hedef bugünkü kilonla (${f1(s.currentWeight!)} kg) başlar.',
              size: 12),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
        ],
      ),
    ),
  );
  final kg = parseNum(kgC.text);
  kgC.dispose();
  if (ok != true || !context.mounted) return;
  if (kg == null || kg < 25 || kg > 350) return toast(context, 'Geçerli bir hedef kilo gir');
  s.setGoal(kg, date);
  toast(context, 'Hedefin kaydedildi');
}

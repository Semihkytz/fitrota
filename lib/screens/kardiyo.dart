import 'package:flutter/material.dart';

import '../kardiyo.dart';
import '../util.dart';
import '../widgets.dart';

/// Kardiyo / yürüyüş ekleme penceresi.
Future<void> showCardioSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _CardioSheet(),
    );

class _CardioSheet extends StatefulWidget {
  const _CardioSheet();
  @override
  State<_CardioSheet> createState() => _CardioSheetState();
}

class _CardioSheetState extends State<_CardioSheet> {
  String _type = 'yuruyus';
  bool _yesterday = false;
  final _dk = TextEditingController(text: '30');
  final _km = TextEditingController();

  @override
  void dispose() {
    _dk.dispose();
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = cardioById[_type]!;
    final dk = parseNum(_dk.text)?.round() ?? 0;
    final kcal = cardioKcal(_type, dk, s.currentWeight ?? 70);
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Kardiyo / yürüyüş ekle', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in cardioTypes)
              ChoiceChip(
                avatar: Icon(c.icon, size: 18),
                label: Text(c.ad),
                selected: c.id == _type,
                showCheckmark: false,
                onSelected: (_) => setState(() => _type = c.id),
              ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _dk,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Süre', suffixText: 'dk', border: OutlineInputBorder(), isDense: true),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (t.km) ...[
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _km,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Mesafe (isteğe bağlı)', suffixText: 'km', border: OutlineInputBorder(), isDense: true),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (final m in [15, 30, 45, 60])
              ActionChip(
                label: Text('$m dk'),
                onPressed: () => setState(() => _dk.text = '$m'),
              ),
          ]),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: false, label: Text('Bugün')), ButtonSegment(value: true, label: Text('Dün'))],
            selected: {_yesterday},
            onSelectionChanged: (v) => setState(() => _yesterday = v.first),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: accent.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.local_fire_department, color: readable(context, warnColor)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('≈ $kcal kcal yakılır', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text('Günlük kalori hedefine +${(kcal * cardioEatBack).round()} kcal eklenir.',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Kaydet'),
            onPressed: () {
              if (dk <= 0 || dk > 600) return toast(context, 'Süreyi dakika olarak gir');
              final km = t.km ? parseNum(_km.text) : null;
              final d = _yesterday ? iso(DateTime.now().subtract(const Duration(days: 1))) : today();
              s.addCardio(d, _type, dk, km: km != null && km > 0 ? km : null);
              Navigator.pop(context);
              toast(context, '${t.ad} kaydedildi · ≈ $kcal kcal');
            },
          ),
          const SizedBox(height: 6),
          const Muted('Kalori, kilona ve aktivitenin yoğunluğuna göre yaklaşık hesaplanır. Yaktığının yarısı hedefine eklenir; '
              'tahminler genelde gerçeğinden yüksek çıkar.', size: 12),
        ]),
      ),
    );
  }
}

/// Antrenman sekmesindeki "Kardiyo ve yürüyüş" kartı.
class CardioCard extends StatelessWidget {
  const CardioCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final min = s.cardioMinutes();
    final weekAgo = iso(DateTime.now().subtract(const Duration(days: 13)));
    final recent = s.cardio.where((c) => c.d.compareTo(weekAgo) >= 0).toList().reversed.toList();

    return SectionCard(
      title: 'Kardiyo ve yürüyüş',
      trailing: Chip(
        label: Text('$min / $cardioWeekGoal dk'),
        backgroundColor: min >= cardioWeekGoal ? accent.withValues(alpha: .25) : null,
        visualDensity: VisualDensity.compact,
      ),
      children: [
        Bar(min / cardioWeekGoal, color: waterColor),
        const SizedBox(height: 6),
        Muted(min >= cardioWeekGoal
            ? 'Bu haftaki 150 dakika hedefi tamam! 🎉'
            : 'Haftada 150 dakika tempolu yürüyüş ya da benzeri hareket önerilir. Bu hafta ${cardioWeekGoal - min} dk kaldı.',
            size: 12),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(onPressed: () => showCardioSheet(context), icon: const Icon(Icons.directions_walk), label: const Text('Kardiyo / yürüyüş ekle')),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final c in recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(c.type.icon, color: cs.primary),
              title: Text(c.label, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${c.d == today() ? 'Bugün' : fd(c.d)} · ≈ ${c.kcal} kcal'),
              trailing: IconButton(
                tooltip: 'Sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirm(context, 'Bu kayıt silinsin mi?')) s.removeCardio(c.id);
                },
              ),
            ),
        ],
      ],
    );
  }
}

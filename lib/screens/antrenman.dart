import 'package:flutter/material.dart';

import '../data.dart';
import '../notify.dart';
import '../store.dart';
import '../tema.dart';
import '../util.dart';
import '../widgets.dart';
import 'antrenman_modu.dart';
import 'hareketler.dart';
import 'kardiyo.dart';
import 'plan.dart';

class AntrenmanScreen extends StatelessWidget {
  const AntrenmanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    if (s.active != null) return const _ActiveWorkout();
    final pr = s.currentProgram;
    final nd = s.nextIndex();
    final todayWd = DateTime.now().weekday;
    final restToday = pr.wd != null && !pr.wd!.contains(todayWd);
    final cs = Theme.of(context).colorScheme;
    return TabList('antrenman', padding: const EdgeInsets.all(12), children: [
      const TabTip('antrenman',
          'Hazır salon ya da ev programıyla başlayabilir veya "Planım" ile kendi haftalık planını kurabilirsin. '
          'Antrenmanda her seti ✓ ile işaretle; dinlenme sayacı kendiliğinden başlar. Bir hareketin adına dokunursan nasıl yapıldığını görürsün.'),
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          leading: const Icon(Icons.menu_book),
          title: const Text('Hareket kütüphanesi', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${exercises.length} hareketin yapılışı, sık hatalar ve ipuçları'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openLibrary(context),
        ),
      ),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final (key, ad, icon) in [
          for (final e in programs.entries) (e.key, e.value.kisa, e.key == 'ev' ? Icons.home_outlined : e.key == 'devre' ? Icons.monitor_heart_outlined : Icons.fitness_center),
          (Store.myPlanKey, 'Planım', Icons.edit_calendar),
        ])
          ChoiceChip(
            avatar: Icon(icon, size: 18, color: s.program == key ? FitColors.of(context).greenText : cs.onSurfaceVariant),
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            label: Text(ad),
            selected: s.program == key,
            onSelected: (_) {
              if (!s.selectProgram(key)) {
                openPlanEditor(context, start: planFromProgram(programs.containsKey(s.program) ? s.program : 'salon', s.profile!.gun));
              }
            },
          ),
      ]),
      const SizedBox(height: 12),
      SectionCard(
        title: pr.ad,
        trailing: s.usingMyPlan
            ? TextButton.icon(onPressed: () => openPlanEditor(context), icon: const Icon(Icons.edit, size: 18), label: const Text('Düzenle'))
            : TextButton.icon(
                onPressed: () => openPlanEditor(context, start: planFromProgram(s.program, s.profile!.gun)),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Kopyala, düzenle'),
              ),
        children: [
        Muted(pr.not),
        if (restToday) ...[
          const SizedBox(height: 8),
          Muted('Bugün (${gunUzun[todayWd - 1]}) dinlenme günün. Sıradaki: ${s.dayLabel(pr, nd)}', color: accent),
        ],
        const SizedBox(height: 12),
        for (var i = 0; i < pr.gun.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(s.dayLabel(pr, i), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                if (i == nd)
                  Chip(
                    label: Text(pr.wd != null && pr.wd![i] == todayWd ? 'Bugün' : 'Sıradaki'),
                    backgroundColor: accent.withValues(alpha: .25),
                    visualDensity: VisualDensity.compact,
                  ),
              ]),
              for (final e in pr.gun[i].ex)
                InkWell(
                  onTap: () => showExercise(context, e.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Expanded(child: Text(exById[e.id]!.ad, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600))),
                      Muted('${e.sets} × ${e.reps}${exById[e.id]!.time ? ' sn' : ''}'),
                    ]),
                  ),
                ),
              const SizedBox(height: 6),
              i == nd
                  ? FilledButton(onPressed: () => startAndFocus(context, i), child: Text('${pr.gun[i].ad} başlat'))
                  : OutlinedButton(onPressed: () => startAndFocus(context, i), child: Text('${pr.gun[i].ad} başlat')),
            ]),
          ),
        OutlinedButton(onPressed: () => s.startWorkout(-1), child: const Text('Boş antrenman başlat')),
        const Muted('Hareketleri kendin seçersin.', size: 12),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.timer_outlined, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('Setler arası dinlenme')),
          DropdownButton<int>(
            value: s.restSec,
            underline: const SizedBox.shrink(),
            items: [
              for (final v in {30, 45, 60, 90, 120, 150, 180, s.restSec}.toList()..sort())
                DropdownMenuItem(value: v, child: Text(v < 60 || v % 60 != 0 ? '$v sn' : '${v ~/ 60} dk')),
            ],
            onChanged: (v) => s.setRestSec(v!),
          ),
        ]),
        const Muted('Hafif hareketlerde 45-60 sn, ağır bileşik hareketlerde 2-3 dk yeterli.', size: 12),
      ]),
      const CardioCard(),
      SectionCard(title: 'Geçmiş antrenmanlar', children: [
        if (s.workouts.isEmpty) const Empty('Henüz antrenman yok. Yukarıdan ilkini başlat!'),
        for (final w in s.workouts.reversed)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 10),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text('${fd(w.d)} · ${w.name}', style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Muted('${w.dur} dk · ${w.setCount} set${w.volume > 0 ? ' · ${fint(w.volume)} kg hacim' : ''}'),
            children: [
              for (final i in w.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${exById[i.ex]?.ad ?? i.ex}: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                    TextSpan(text: i.sets.map((x) => fmtSet(exById[i.ex], x.kg, x.reps)).join(' · '), style: TextStyle(color: cs.onSurfaceVariant)),
                  ])),
                ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: cs.error, padding: EdgeInsets.zero),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Bu antrenmanı sil'),
                onPressed: () async {
                  if (await confirm(context, 'Bu antrenman silinsin mi?')) s.deleteWorkout(w.id);
                },
              ),
            ],
          ),
      ]),
    ]);
  }
}

class _ActiveWorkout extends StatefulWidget {
  const _ActiveWorkout();
  @override
  State<_ActiveWorkout> createState() => _ActiveWorkoutState();
}

class _ActiveWorkoutState extends State<_ActiveWorkout> {
  String _addId = exercises.first.id;

  Future<void> _finish(Store s) async {
    final r = s.finishWorkout();
    if (r == null) return toast(context, 'Önce en az bir seti ✓ ile işaretle');
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Antrenman tamam!'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          StatRow([Stat('${r.dur} dk', 'süre'), Stat('${r.sets}', 'set'), Stat(fint(r.volume), 'kg hacim')]),
          if (r.prs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Yeni rekor: ${r.prs.join(', ')}', style: TextStyle(color: readable(c, accent), fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 12),
          Muted('Bu hafta ${s.weekCount()} / ${s.profile!.gun} antrenman. Bir sonraki antrenmandan önce en az 1 gün dinlen.'),
        ]),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Tamam'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final a = s.active!;
    final cs = Theme.of(context).colorScheme;

    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          SectionCard(children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  ElapsedText(a.start, prefix: 'Süre: ', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                ]),
              ),
              FilledButton(onPressed: () => _finish(s), child: const Text('Bitir')),
            ]),
          ]),
          if (a.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () => openFocus(context),
                icon: const Icon(Icons.fullscreen),
                label: const Text('Antrenman modu'),
              ),
            ),
          for (var i = 0; i < a.items.length; i++) _ExerciseCard(key: ObjectKey(a.items[i]), item: a.items[i]),
          SectionCard(title: 'Hareket ekle', children: [
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _addId,
                  isExpanded: true,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  items: [
                    for (final m in muscles.skip(1))
                      for (final e in exercises.where((e) => e.kas == m)) DropdownMenuItem(value: e.id, child: Text('${e.ad}  ·  $m', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => _addId = v!,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(onPressed: () => s.addExercise(_addId), child: const Text('Ekle')),
            ]),
          ]),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: cs.error),
            onPressed: () async {
              if (await confirm(context, 'Antrenman kaydedilmeden silinsin mi?', ok: 'İptal et')) s.cancelWorkout();
            },
            child: const Text('Antrenmanı iptal et'),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    ]);
  }
}

class _ExerciseCard extends StatelessWidget {
  final AItem item;
  const _ExerciseCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final e = exById[item.ex]!;
    final lp = s.lastPerf(item.ex);
    final t = item.t;
    String hint;
    String? upgrade;
    if (lp != null) {
      hint = 'Geçen sefer (${fd(lp.d)}): ${lp.sets.map((x) => fmtSet(e, x.kg, x.reps)).join(' · ')}';
      if (t != null && !s.active!.light && lp.sets.length >= t[0] && lp.sets.every((x) => x.reps >= t[1])) {
        upgrade = 'Hepsini tamamlamışsın — bugün ${lp.sets.any((x) => x.kg > 0) ? 'ağırlığı biraz artırmayı (+1-2,5 kg)' : e.time ? 'süreyi 5-10 sn uzatmayı' : 'her sette 1-2 tekrar fazlasını'} dene.';
      }
    } else {
      hint = 'İlk kez yapıyorsun: hafif başla, formu öğren.';
    }
    final head = TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant);

    return SectionCard(children: [
      Row(children: [
        Expanded(
          child: InkWell(
            onTap: () => showExercise(context, item.ex),
            child: Row(children: [
              Flexible(child: Text(e.ad, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary))),
              const SizedBox(width: 6),
              Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.primary),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'Hareketi çıkar',
          icon: const Icon(Icons.close),
          onPressed: () => toastUndo(context, '${e.ad} çıkarıldı', s.removeExercise(item)),
        ),
      ]),
      Muted('${t != null ? 'Hedef: ${t[0]} set × ${t[1]}${e.time ? ' sn' : ' tekrar'} · ' : ''}$hint', size: 12),
      if (upgrade != null) Muted(upgrade, size: 12, color: accent),
      const SizedBox(height: 10),
      Row(children: [
        SizedBox(width: 32, child: Text('Set', style: head, textAlign: TextAlign.center)),
        Expanded(child: Text(e.bw ? 'Ek kg (ops.)' : 'Kg', style: head, textAlign: TextAlign.center)),
        const SizedBox(width: 8),
        Expanded(child: Text(e.time ? 'Süre (sn)' : 'Tekrar', style: head, textAlign: TextAlign.center)),
        const SizedBox(width: 56),
      ]),
      const SizedBox(height: 4),
      for (var j = 0; j < item.sets.length; j++) _SetRow(key: ObjectKey(item.sets[j]), n: j + 1, item: item, set: item.sets[j], bw: e.bw),
      Row(children: [
        TextButton.icon(
          onPressed: () => s.update(() => item.sets.add(ASet(kg: item.sets.isNotEmpty ? item.sets.last.kg : ''))),
          icon: const Icon(Icons.add),
          label: const Text('Set'),
        ),
        if (item.sets.length > 1)
          TextButton.icon(
            onPressed: () {
              final filled = item.sets.last.done || item.sets.last.reps.trim().isNotEmpty;
              final undo = s.removeLastSet(item);
              if (filled) toastUndo(context, 'Son set silindi', undo);
            },
            icon: const Icon(Icons.remove),
            label: const Text('Set'),
          ),
      ]),
    ]);
  }
}

class _SetRow extends StatefulWidget {
  final int n;
  final AItem item;
  final ASet set;
  final bool bw;
  const _SetRow({super.key, required this.n, required this.item, required this.set, required this.bw});
  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController kg = TextEditingController(text: widget.set.kg);
  late final TextEditingController reps = TextEditingController(text: widget.set.reps);

  @override
  void didUpdateWidget(covariant _SetRow old) {
    super.didUpdateWidget(old);
    // Model dışarıdan değiştiyse (ör. ✓ ile hedef tekrar yazıldı) alanı güncelle.
    if (kg.text != widget.set.kg) kg.text = widget.set.kg;
    if (reps.text != widget.set.reps) reps.text = widget.set.reps;
  }

  @override
  void dispose() {
    kg.dispose();
    reps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final done = widget.set.done;
    InputDecoration d(String h) =>
        InputDecoration(hintText: h, isDense: true, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4));
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        SizedBox(width: 32, child: Muted('${widget.n}', size: 13)),
        Expanded(
          child: TextField(
            controller: kg,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: d(widget.bw ? '–' : 'kg'),
            onChanged: (v) {
              widget.set.kg = v;
              s.saveQuiet();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: reps,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            decoration: d(widget.item.t != null ? '${widget.item.t![1]}' : ''),
            onChanged: (v) {
              widget.set.reps = v;
              s.saveQuiet();
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 48,
          height: 44,
          child: done
              ? FilledButton(
                  style: FilledButton.styleFrom(padding: EdgeInsets.zero, backgroundColor: readable(context, accent), foregroundColor: Theme.of(context).colorScheme.surface),
                  onPressed: () => s.toggleSet(widget.item, widget.set),
                  child: const Icon(Icons.check, semanticLabel: 'Set tamam, geri al'),
                )
              : OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    if (!s.toggleSet(widget.item, widget.set)) return toast(context, 'Önce tekrar sayısını gir');
                    // Süre dolunca haber verebilmek için bildirim izni, ilk sette bir kez istenir
                    if (s.tipsSeen.add('izin_dinlenme')) {
                      s.saveQuiet();
                      Notifier.requestPermission();
                    }
                  },
                  child: const Icon(Icons.check, semanticLabel: 'Seti tamamla'),
                ),
        ),
      ]),
    );
  }
}

import 'package:flutter/material.dart';

import '../data.dart';
import '../foods.dart' show normTr;
import '../notify.dart';
import '../widgets.dart';

/// Kendi haftalık planını oluştur/düzenle. [start] verilirse (ör. hazır programın kopyası) onunla açılır.
Future<void> openPlanEditor(BuildContext context, {List<PlanDay?>? start}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => PlanEditor(start: start)));

class PlanEditor extends StatefulWidget {
  final List<PlanDay?>? start;
  const PlanEditor({super.key, this.start});
  @override
  State<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<PlanEditor> {
  late List<PlanDay?> plan;
  bool _init = false, _dirty = false;

  /// Açık (genişletilmiş) gün kartları.
  final Set<int> _open = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final src = widget.start ?? StoreScope.of(context).myPlan;
    plan = [for (final d in src) d?.copy()];
    _dirty = widget.start != null;
  }

  void _edit(VoidCallback fn) => setState(() {
        fn();
        _dirty = true;
      });

  Future<void> _copyFrom(String key) async {
    final s = StoreScope.of(context);
    if (plan.any((d) => d != null) && !await confirm(context, 'Şu anki plan, ${programs[key]!.kisa.toLowerCase()} programıyla değiştirilsin mi?', ok: 'Değiştir')) {
      return;
    }
    _edit(() {
      plan = planFromProgram(key, s.profile?.gun ?? 3);
      _open.clear();
    });
  }

  Future<void> _save() async {
    final s = StoreScope.of(context);
    for (var i = 0; i < 7; i++) {
      if (plan[i] != null && plan[i]!.ex.isEmpty) {
        setState(() => _open.add(i));
        return toast(context, '${gunUzun[i]} için en az bir hareket ekle ya da o günü kapat');
      }
    }
    if (!s.saveMyPlan(plan)) return toast(context, 'En az bir antrenman günü ekle');
    if (s.reminders.ant) await Notifier.apply(s);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, 'Planın kaydedildi · haftalık hedef ${s.profile!.gun} gün');
  }

  Future<void> _addExercise(PlanDay d) async {
    final id = await pickExercise(context);
    if (id == null) return;
    final e = exById[id]!;
    _edit(() => d.ex.add(PlanEx(id, 3, e.time ? 30 : 10)));
  }

  @override
  Widget build(BuildContext context) {
    final days = plan.where((d) => d != null).length;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirm(context, 'Değişiklikler kaydedilmeden çıkılsın mı?', ok: 'Çık') && context.mounted) {
          setState(() => _dirty = false);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Benim planım'),
          actions: [TextButton(onPressed: _save, child: const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.w700)))],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 32), children: [
              SectionCard(children: [
                const Muted('Hangi gün ne çalışacağını seç. Kapalı bıraktığın günler dinlenme günü. '
                    'Yeni başlıyorsan haftada 3 gün ve aralarda 1 gün dinlenme iyi bir başlangıçtır.'),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                      icon: const Icon(Icons.fitness_center, size: 18), label: const Text('Salon programından başla'), onPressed: () => _copyFrom('salon')),
                  OutlinedButton.icon(icon: const Icon(Icons.home, size: 18), label: const Text('Ev programından başla'), onPressed: () => _copyFrom('ev')),
                ]),
                const SizedBox(height: 8),
                Muted('Haftada $days antrenman günü', size: 12),
              ]),
              for (var i = 0; i < 7; i++) _dayCard(i),
              const SizedBox(height: 8),
              FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: const Text('Planı kaydet')),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _dayCard(int i) {
    final d = plan[i];
    final cs = Theme.of(context).colorScheme;
    final open = d != null && _open.contains(i);
    String summary() {
      final n = d!.ad.trim().isEmpty ? '' : '${d.ad.trim()} · ';
      return d.ex.isEmpty ? '${n}hareket eklenmedi' : '$n${d.ex.length} hareket';
    }

    return Card(
      key: ObjectKey(d ?? i),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: d == null ? null : () => setState(() => open ? _open.remove(i) : _open.add(i)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(gunUzun[i], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Muted(d == null ? 'Dinlenme günü' : summary(), size: 12, color: d != null && d.ex.isEmpty ? warnColor : null),
                ]),
              ),
              if (d != null) Icon(open ? Icons.expand_less : Icons.expand_more, color: cs.onSurfaceVariant),
              Switch(
                value: d != null,
                onChanged: (on) async {
                  if (!on && d != null && d.ex.isNotEmpty && !await confirm(context, '${gunUzun[i]} dinlenme günü olsun mu? Bu günün hareketleri silinir.', ok: 'Evet')) {
                    return;
                  }
                  _edit(() {
                    plan[i] = on ? PlanDay('', []) : null;
                    on ? _open.add(i) : _open.remove(i);
                  });
                },
              ),
            ]),
          ),
          if (open) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 6),
              child: TextFormField(
                initialValue: d.ad,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Günün adı', hintText: 'Örn. Üst vücut', isDense: true, border: OutlineInputBorder()),
                onChanged: (v) {
                  d.ad = v;
                  _dirty = true;
                },
                onEditingComplete: () {
                  FocusScope.of(context).unfocus();
                  setState(() {}); // özet satırı güncellensin
                },
              ),
            ),
            if (d.ex.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Muted('Henüz hareket yok.')),
            for (var j = 0; j < d.ex.length; j++) _exRow(d, j, cs),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: () => _addExercise(d), icon: const Icon(Icons.add), label: const Text('Hareket ekle')),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _exRow(PlanDay d, int j, ColorScheme cs) {
    final pe = d.ex[j];
    final e = exById[pe.id]!;
    return Container(
      key: ObjectKey(pe),
      margin: const EdgeInsets.only(bottom: 6, right: 8),
      padding: const EdgeInsets.fromLTRB(10, 4, 2, 6),
      decoration: BoxDecoration(color: cs.surfaceContainerHighest.withValues(alpha: .6), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: InkWell(
              onTap: () => showExercise(context, pe.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(e.ad, style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
              ),
            ),
          ),
          if (j > 0)
            IconButton(
              tooltip: 'Yukarı taşı',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_upward, size: 18),
              onPressed: () => _edit(() => d.ex.insert(j - 1, d.ex.removeAt(j))),
            ),
          IconButton(
            tooltip: 'Çıkar',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => _edit(() => d.ex.removeAt(j)),
          ),
        ]),
        Row(children: [
          Expanded(child: _Stepper(value: pe.sets, unit: 'set', min: 1, max: 10, step: 1, onChanged: (v) => _edit(() => pe.sets = v))),
          const SizedBox(width: 6),
          Expanded(
            child: _Stepper(
              value: pe.reps,
              unit: e.time ? 'sn' : 'tekrar',
              min: e.time ? 10 : 1,
              max: e.time ? 300 : 50,
              step: e.time ? 5 : 1,
              onChanged: (v) => _edit(() => pe.reps = v),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value, min, max, step;
  final String unit;
  final ValueChanged<int> onChanged;
  const _Stepper({required this.value, required this.unit, required this.min, required this.max, required this.step, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap, String tip) => IconButton.outlined(
          tooltip: tip,
          constraints: const BoxConstraints.tightFor(width: 34, height: 34),
          padding: EdgeInsets.zero,
          iconSize: 16,
          onPressed: onTap,
          icon: Icon(icon),
        );
    return Row(children: [
      btn(Icons.remove, value - step >= min ? () => onChanged(value - step) : null, 'Azalt'),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$value $unit', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      btn(Icons.add, value + step <= max ? () => onChanged(value + step) : null, 'Artır'),
    ]);
  }
}

/// Hareket seçici (arama + kas grubu filtresi). Seçilen hareketin id'sini döner.
Future<String?> pickExercise(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        maxChildSize: .95,
        builder: (c, sc) => _ExercisePicker(controller: sc),
      ),
    );

class _ExercisePicker extends StatefulWidget {
  final ScrollController controller;
  const _ExercisePicker({required this.controller});
  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  String q = '', kas = 'Tümü';

  @override
  Widget build(BuildContext context) {
    final nq = normTr(q);
    final list = exercises.where((e) => (kas == 'Tümü' || e.kas == kas) && (nq.isEmpty || normTr('${e.ad} ${e.kas} ${e.ek}').contains(nq))).toList();
    return ListView(controller: widget.controller, padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
      Text('Hareket seç', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Hareket ara', isDense: true, border: OutlineInputBorder()),
        onChanged: (v) => setState(() => q = v),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final m in muscles)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(label: Text(m), selected: kas == m, onSelected: (_) => setState(() => kas = m)),
            ),
        ]),
      ),
      const SizedBox(height: 4),
      if (list.isEmpty) const Empty('Bu aramayla hareket bulunamadı.'),
      for (final e in list)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(e.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${e.kas} · ${e.ek} · ${e.z}'),
          trailing: IconButton(tooltip: 'Nasıl yapılır', icon: const Icon(Icons.info_outline), onPressed: () => showExercise(context, e.id)),
          onTap: () => Navigator.pop(context, e.id),
        ),
    ]);
  }
}

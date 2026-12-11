import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../barcode.dart';
import '../foods.dart';
import '../store.dart';
import '../util.dart';
import '../widgets.dart';
import 'barkod.dart';

const protColor = proteinColor, carbColor = warnColor, fatColor = fatTone;

String macroLine(num p, num k, num y) => 'P ${f1(p)} · K ${f1(k)} · Y ${f1(y)} g';

class BeslenmeScreen extends StatefulWidget {
  const BeslenmeScreen({super.key});
  @override
  State<BeslenmeScreen> createState() => _BeslenmeScreenState();
}

class _BeslenmeScreenState extends State<BeslenmeScreen> {
  // Sekme değişip dönünce seçilen gün korunur; gün değişirse bugüne döner
  static String _kept = today(), _keptOn = today();
  String get _day => _keptOn == today() ? _kept : today();
  set _day(String d) {
    _kept = d;
    _keptOn = today();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.calc();
    final d = s.daily[_day] ?? Daily();
    final cs = Theme.of(context).colorScheme;
    final kcal = d.totalKcal;
    final goal = s.kcalGoal(_day), burned = s.burned(_day);
    final left = goal - kcal;
    final isToday = _day == today();
    final yesterday = iso(parseIso(_day).subtract(const Duration(days: 1)));

    final week = <(String, int)>[];
    final base = parseIso(_day);
    for (var i = 6; i >= 0; i--) {
      final k = iso(base.subtract(Duration(days: i)));
      week.add((fd(k).split(' ').take(2).join(' '), s.daily[k]?.totalKcal ?? 0));
    }
    final logged = week.where((w) => w.$2 > 0).toList();
    final avg = logged.isEmpty ? 0 : logged.fold(0, (a, w) => a + w.$2) ~/ logged.length;

    Widget macroRow(String ad, int v, int goal, Color col) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: fillTone(context, col), shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Expanded(child: Muted(ad)),
              Muted('$v / $goal g'),
            ]),
            const SizedBox(height: 4),
            Bar(v / math.max(goal, 1), color: v > goal * (c.gain ? 1.4 : 1.15) ? cs.error : col),
          ]),
        );

    return TabList('beslenme', padding: const EdgeInsets.all(12), children: [
      const TabTip('beslenme',
          'Her öğünün altındaki "+ … için ekle" ile yemek ekle; porsiyonla ya da gramla girebilirsin. Paketli ürünlerde barkodu okut. '
          'Sık yediklerini ⭐ ile favoriye ekle; aynı öğünü tekrar yiyorsan ⋮ menüsünden şablon olarak kaydet.'),
      Row(children: [
        IconButton(tooltip: 'Önceki gün', onPressed: () => setState(() => _day = yesterday), icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Center(
            child: Text(isToday ? 'Bugün' : fd(_day), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
        IconButton(
          tooltip: 'Sonraki gün',
          onPressed: isToday ? null : () => setState(() => _day = iso(parseIso(_day).add(const Duration(days: 1)))),
          icon: const Icon(Icons.chevron_right),
        ),
      ]),
      SectionCard(children: [
        StatRow([
          Stat(fint(kcal), 'kcal yendi'),
          Stat(left >= 0 ? fint(left) : '+${fint(-left)}', left >= 0 ? (c.gain ? 'kcal daha ye' : 'kcal kaldı') : (c.gain ? 'hedefin üstü' : 'kcal fazla'),
              color: kcal > goal * (c.gain ? c.overLimit : 1) ? cs.error : accent),
          Stat(fint(goal), 'kcal hedef'),
        ]),
        const SizedBox(height: 8),
        Bar(kcal / goal, color: kcal > goal * c.overLimit ? cs.error : accent),
        if (burned > 0) ...[
          const SizedBox(height: 6),
          Muted('Hedefe kardiyodan +${goal - c.kcal} kcal eklendi (yakılan ≈ $burned kcal).', size: 12),
        ],
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(children: [
              macroRow('Protein', d.totalP, c.protein, protColor),
              macroRow('Karbonhidrat', d.totalK, c.carb, carbColor),
              macroRow('Yağ', d.totalY, c.fat, fatColor),
            ]),
          ),
          // Büyük yazıda adlar bölünmesin diye halka gizlenir (aynı bilgi çubuklarda var)
          if (MediaQuery.textScalerOf(context).scale(10) < 12.5) ...[
            const SizedBox(width: 14),
            Padding(padding: const EdgeInsets.only(top: 12), child: MacroDonut(p: d.totalP, k: d.totalK, y: d.totalY)),
          ],
        ]),
        if (d.totalP < c.protein * .6 && kcal > goal * .5) ...[
          const SizedBox(height: 10),
          const Muted('Proteinin düşük kalıyor. Yumurta, tavuk, yoğurt, lor peyniri ya da ton balığı ekleyebilirsin.', color: warnColor),
        ],
      ]),
      for (final m in meals)
        _MealCard(day: _day, yesterday: yesterday, meal: m, entries: d.foods.where((f) => f.m == m.$1).toList()),
      if (d.kcal > 0)
        SectionCard(title: 'Hızlı eklenen', children: [
          Row(children: [
            Expanded(child: Text('${d.kcal} kcal')),
            TextButton(onPressed: () => s.update(() => s.dailyFor(_day).kcal = 0), child: const Text('Sıfırla')),
          ]),
        ]),
      SectionCard(title: 'Son 7 gün', children: [
        BarChart(week, c.kcal, overIsBad: true, limit: c.overLimit),
        const SizedBox(height: 6),
        Muted(logged.isEmpty
            ? 'Kesikli çizgi günlük kalori hedefin (${c.kcal}).'
            : 'Kayıt girilen günlerin ortalaması: $avg kcal. Kesikli çizgi günlük hedefin (${c.kcal}).'),
      ]),
      Muted('Hedeflerin: ${c.protein} g protein, ${c.carb} g karbonhidrat, ${c.fat} g yağ. '
          'Hazır listedeki değerler bir porsiyon için yaklaşıktır; tarif ve porsiyona göre değişir.', size: 12),
      const SizedBox(height: 16),
    ]);
  }
}

/// Kalorinin protein / karbonhidrat / yağdan gelen payı.
class MacroDonut extends StatelessWidget {
  final int p, k, y;
  const MacroDonut({super.key, required this.p, required this.k, required this.y});

  @override
  Widget build(BuildContext context) {
    final cp = p * 4.0, ck = k * 4.0, cy = y * 9.0, t = cp + ck + cy;
    String pct(double v) => t == 0 ? '–' : '%${(v / t * 100).round()}';
    return Column(children: [
      SizedBox(
        width: 84,
        height: 84,
        child: CustomPaint(
          painter: _DonutPainter([cp, ck, cy], [for (final x in [protColor, carbColor, fatColor]) fillTone(context, x)], Theme.of(context).colorScheme.surfaceContainerHighest),
          child: Center(child: Muted(t == 0 ? 'Kayıt\nyok' : 'Dağılım', size: 11)),
        ),
      ),
      const SizedBox(height: 6),
      Text('${pct(cp)} · ${pct(ck)} · ${pct(cy)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> vals;
  final List<Color> cols;
  final Color empty;
  _DonutPainter(this.vals, this.cols, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    final t = vals.fold(0.0, (a, v) => a + v);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    if (t == 0) {
      canvas.drawArc(r, 0, math.pi * 2, false, pen..color = empty);
      return;
    }
    var a = -math.pi / 2;
    for (var i = 0; i < vals.length; i++) {
      final sweep = vals[i] / t * math.pi * 2;
      if (sweep > 0) canvas.drawArc(r, a, sweep, false, pen..color = cols[i]);
      a += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => true;
}

class _MealCard extends StatelessWidget {
  final String day, yesterday;
  final (String, String) meal;
  final List<FoodEntry> entries;
  const _MealCard({required this.day, required this.yesterday, required this.meal, required this.entries});

  Future<void> _saveTemplate(BuildContext context) async {
    final s = StoreScope.of(context);
    final c = TextEditingController(text: '${meal.$2} şablonum');
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Şablon olarak kaydet'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Muted('${entries.length} yemek kaydedilecek. Sonra tek dokunuşla istediğin öğüne ekleyebilirsin.'),
          const SizedBox(height: 10),
          TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Şablonun adı')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok != true || c.text.trim().isEmpty || !context.mounted) return;
    s.saveTemplate(c.text.trim(), entries);
    toast(context, '"${c.text.trim()}" şablonu kaydedildi');
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final total = entries.fold(0.0, (a, f) => a + f.totalKcal).round();
    final yCount = s.daily[yesterday]?.foods.where((f) => f.m == meal.$1).length ?? 0;
    final lower = meal.$2.toLowerCase();

    void copyYesterday() {
      final n = s.copyMeal(yesterday, day, meal.$1);
      toast(context, n > 0 ? 'Önceki günün $lower öğünü eklendi ($n yemek)' : 'Önceki gün bu öğünde kayıt yok');
    }

    return SectionCard(
      title: meal.$2,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (total > 0) Muted('$total kcal'),
        PopupMenuButton<String>(
          tooltip: 'Diğer',
          icon: const Icon(Icons.more_vert, size: 20),
          onSelected: (v) => v == 'sablon' ? _saveTemplate(context) : copyYesterday(),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'sablon', enabled: entries.isNotEmpty, child: const Text('Şablon olarak kaydet')),
            PopupMenuItem(value: 'kopya', enabled: yCount > 0, child: Text('Önceki günün $lower öğününü kopyala')),
          ],
        ),
      ]),
      children: [
        for (final f in entries)
          ListTile(
            dense: true,
            visualDensity: const VisualDensity(vertical: -3),
            contentPadding: EdgeInsets.zero,
            titleTextStyle: TextStyle(fontFamily: 'Barlow', fontSize: 15, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
            title: Text(f.amt != null ? '${f.ad} · ${f.amt}' : (f.q == 1 ? f.ad : '${f.ad}  × ${f1(f.q)}')),
            subtitle: Text('${f.totalKcal.round()} kcal · ${macroLine(f.totalP, f.totalK, f.totalY)}'),
            trailing: IconButton(
              tooltip: '${f.ad} kaydını sil',
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => toastUndo(context, '${f.ad} silindi', s.removeFood(day, f)),
            ),
          ),
        Wrap(spacing: 4, children: [
          TextButton.icon(
            onPressed: () => showFoodPicker(context, day, meal.$1),
            icon: const Icon(Icons.add),
            label: Text('${meal.$2} için ekle'),
          ),
          if (entries.isEmpty && yCount > 0)
            TextButton.icon(onPressed: copyYesterday, icon: const Icon(Icons.content_copy, size: 18), label: Text('Dünküyü kopyala ($yCount)')),
        ]),
      ],
    );
  }
}

/// Saate göre varsayılan öğün.
String mealForNow() {
  final h = DateTime.now().hour;
  if (h < 11) return 'kahvalti';
  if (h < 15) return 'ogle';
  if (h >= 18 && h < 22) return 'aksam';
  return 'ara';
}

void showFoodPicker(BuildContext context, String day, String meal) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .92,
      maxChildSize: .95,
      builder: (c, sc) => _FoodPicker(day: day, meal: meal, controller: sc),
    ),
  );
}

class _FoodPicker extends StatefulWidget {
  final String day, meal;
  final ScrollController controller;
  const _FoodPicker({required this.day, required this.meal, required this.controller});
  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  static const _all = 'Tümü', _fav = '★ Favoriler', _tpl = 'Şablonlar', _mine = 'Benim';
  String _q = '', _cat = _all;

  String get _mealName => meals.firstWhere((m) => m.$1 == widget.meal).$2;

  Future<void> _pick(Food f, {double? grams}) async {
    final s = StoreScope.of(context);
    final e = await showDialog<FoodEntry>(context: context, builder: (_) => _AddDialog(food: f, meal: widget.meal, grams: grams));
    if (e == null || !mounted) return;
    s.addFood(widget.day, e);
    toast(context, '${f.ad} eklendi');
    Navigator.pop(context);
  }

  Future<void> _custom({String? name, String? barcode}) async {
    final f = await showDialog<Food>(context: context, builder: (_) => _CustomFoodDialog(name: name ?? _q.trim(), barcode: barcode));
    if (f == null || !mounted) return;
    StoreScope.of(context).addCustomFood(f);
    await _pick(f, grams: f.g > 0 && f.por.startsWith('100 ') ? f.g : null);
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const BarkodScreen()));
    if (code == null || !mounted) return;
    final s = StoreScope.of(context);
    final local = s.foodByBarcode(code);
    if (local != null) return _pick(local, grams: local.g > 0 ? local.g : null);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(content: Row(children: [CircularProgressIndicator(), SizedBox(width: 16), Expanded(child: Text('Ürün aranıyor…'))])),
    );
    BarcodeResult r;
    try {
      r = await lookupBarcode(code);
    } on BarcodeException catch (e) {
      if (mounted) {
        Navigator.pop(context);
        toast(context, e.message);
      }
      return;
    }
    if (!mounted) return;
    Navigator.pop(context); // yükleniyor
    if (r.food != null) {
      s.addCustomFood(r.food!); // bir dahakine internetsiz bulunsun
      return _pick(r.food!, grams: r.serving ?? 100);
    }
    toast(
        context,
        r.noNutrition
            ? 'Ürün bulundu ama besin değerleri yok. Paketin arkasındaki değerlerle ekleyebilirsin.'
            : 'Bu ürün veritabanında yok. Paketin arkasındaki değerlerle ekleyebilirsin.');
    await _custom(name: r.name ?? '', barcode: code);
  }

  Widget _tile(Store s, Food f) {
    final fav = s.favorites.contains(f.ad);
    final mine = f.kat == 'Benim';
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 8),
      title: Text(f.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${f.por}${f.g > 0 && !f.por.contains('${f.g.round()} ') ? ' (${f.g.round()} ${f.unit})' : ''} · ${f.kcal.round()} kcal\n'
          '${macroLine(f.p, f.k, f.y)}'),
      isThreeLine: true,
      onTap: () => _pick(f),
      onLongPress: mine
          ? () async {
              if (await confirm(context, '"${f.ad}" listenden silinsin mi? Geçmiş kayıtların etkilenmez.')) s.removeCustomFood(f.ad);
            }
          : null,
      trailing: IconButton(
        tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle',
        icon: Icon(fav ? Icons.star : Icons.star_border, color: fav ? readable(context, warnColor) : null),
        onPressed: () => s.toggleFavorite(f.ad),
      ),
    );
  }

  Widget _tplTile(Store s, MealTemplate t) => ListTile(
        dense: true,
        contentPadding: const EdgeInsets.only(left: 8),
        leading: const Icon(Icons.bookmark, color: accent),
        title: Text(t.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${t.items.length} yemek · ${t.kcal} kcal\n${t.items.map((i) => i.ad).join(', ')}', maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        onTap: () {
          s.applyTemplate(widget.day, widget.meal, t);
          toast(context, '"${t.ad}" $_mealName öğününe eklendi');
          Navigator.pop(context);
        },
        trailing: IconButton(
          tooltip: 'Şablonu sil',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirm(context, '"${t.ad}" şablonu silinsin mi?')) s.deleteTemplate(t.ad);
          },
        ),
      );

  Widget _head(String t) => Padding(padding: const EdgeInsets.fromLTRB(8, 16, 8, 2), child: Muted(t, size: 12));

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final q = normTr(_q.trim());
    final all = s.allFoods;
    bool match(Food f) => q.isEmpty || normTr(f.ad).contains(q);
    final cats = [_all, if (s.favorites.isNotEmpty) _fav, if (s.templates.isNotEmpty) _tpl, if (s.customFoods.isNotEmpty) _mine, ...foodCats];
    if (!cats.contains(_cat)) _cat = _all;

    final body = <Widget>[];
    if (_cat == _tpl) {
      body.addAll(s.templates.map((t) => _tplTile(s, t)));
    } else if (_cat == _all && q.isEmpty) {
      if (s.templates.isNotEmpty) body..add(_head('ŞABLONLARIN'))..addAll(s.templates.map((t) => _tplTile(s, t)));
      final favs = all.where((f) => s.favorites.contains(f.ad)).toList();
      if (favs.isNotEmpty) body..add(_head('FAVORİLERİN'))..addAll(favs.map((f) => _tile(s, f)));
      final recent = s.recentFoods().where((f) => !s.favorites.contains(f.ad)).toList();
      if (recent.isNotEmpty) body..add(_head('SON KULLANDIKLARIN'))..addAll(recent.map((f) => _tile(s, f)));
      body..add(_head('TÜM LİSTE (${all.length})'))..addAll(all.map((f) => _tile(s, f)));
    } else {
      final list = all.where((f) {
        if (!match(f)) return false;
        if (_cat == _all) return true;
        if (_cat == _fav) return s.favorites.contains(f.ad);
        if (_cat == _mine) return f.kat == 'Benim';
        return f.kat == _cat;
      }).toList();
      if (list.isEmpty) body.add(const Empty('Bulunamadı. "Kendi yemeğin" ile ekleyebilir ya da barkod okutabilirsin.'));
      body.addAll(list.map((f) => _tile(s, f)));
    }

    return ListView(controller: widget.controller, padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
      Text('$_mealName — yemek ekle', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Yemek ara… (ör. tavuk, ayran)', border: OutlineInputBorder(), isDense: true),
        onChanged: (v) => setState(() => _q = v),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: FilledButton.tonalIcon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Barkod okut'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: () => _custom(), icon: const Icon(Icons.edit_note), label: const Text('Kendi yemeğin'))),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: cats.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => ChoiceChip(label: Text(cats[i]), selected: _cat == cats[i], onSelected: (_) => setState(() => _cat = cats[i])),
        ),
      ),
      if (_cat == _all && q.isEmpty && s.favorites.isEmpty)
        const Padding(padding: EdgeInsets.fromLTRB(8, 10, 8, 0), child: Muted('İpucu: sık yediklerini ☆ ile favorine ekle, en üstte çıksın.', size: 12)),
      ...body,
    ]);
  }
}

/// Porsiyon ya da gram/ml ile miktar seçer; FoodEntry döner.
class _AddDialog extends StatefulWidget {
  final Food food;
  final String meal;
  final double? grams;
  const _AddDialog({required this.food, required this.meal, this.grams});
  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  late bool _gram = widget.food.g > 0 && widget.grams != null;
  double _q = 1;
  late final _g = TextEditingController(text: f1(widget.grams ?? (widget.food.g > 0 ? widget.food.g : 100)));

  @override
  void dispose() {
    _g.dispose();
    super.dispose();
  }

  double? get _qty {
    if (!_gram) return _q;
    final g = parseNum(_g.text);
    if (g == null || g <= 0 || g > 5000) return null;
    return g / widget.food.g;
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final q = _qty;
    return AlertDialog(
      title: Text(f.ad),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Muted('1 porsiyon = ${f.por}${f.g > 0 && !f.por.contains('${f.g.round()} ') ? ' (${f.g.round()} ${f.unit})' : ''}'),
          const SizedBox(height: 12),
          if (f.g > 0)
            SegmentedButton<bool>(
              segments: [const ButtonSegment(value: false, label: Text('Porsiyon')), ButtonSegment(value: true, label: Text(f.ml ? 'Mililitre' : 'Gram'))],
              selected: {_gram},
              onSelectionChanged: (v) => setState(() => _gram = v.first),
            ),
          const SizedBox(height: 14),
          if (_gram)
            TextField(
              controller: _g,
              autofocus: true,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(suffixText: f.unit, border: const OutlineInputBorder(), isDense: true),
              onChanged: (_) => setState(() {}),
            )
          else
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.outlined(tooltip: 'Azalt', onPressed: _q > .5 ? () => setState(() => _q -= .5) : null, icon: const Icon(Icons.remove)),
              SizedBox(width: 100, child: Text('${f1(_q)} porsiyon', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
              IconButton.outlined(tooltip: 'Artır', onPressed: _q < 10 ? () => setState(() => _q += .5) : null, icon: const Icon(Icons.add)),
            ]),
          const SizedBox(height: 14),
          if (q == null)
            const Center(child: Muted('Geçerli bir miktar gir'))
          else ...[
            Center(child: Text('${(f.kcal * q).round()} kcal', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            const SizedBox(height: 4),
            Center(child: Muted(macroLine(f.p * q, f.k * q, f.y * q))),
          ],
          if (f.barcode != null) ...[
            const SizedBox(height: 10),
            const Center(child: Muted('Kaynak: Open Food Facts', size: 11)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        FilledButton(
          onPressed: q == null
              ? null
              : () => Navigator.pop(
                    context,
                    FoodEntry(widget.meal, f.ad, f.kcal, f.p, q, k: f.k, y: f.y, amt: _gram ? '${f1(parseNum(_g.text)!)} ${f.unit}' : null),
                  ),
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}

class _CustomFoodDialog extends StatefulWidget {
  final String name;
  final String? barcode;
  const _CustomFoodDialog({required this.name, this.barcode});
  @override
  State<_CustomFoodDialog> createState() => _CustomFoodDialogState();
}

class _CustomFoodDialogState extends State<_CustomFoodDialog> {
  late final ad = TextEditingController(text: widget.name);
  late final por = TextEditingController(text: widget.barcode != null ? '100 g' : '');
  late final g = TextEditingController(text: widget.barcode != null ? '100' : '');
  final kcal = TextEditingController(), p = TextEditingController(), k = TextEditingController(), y = TextEditingController();
  bool ml = false;

  @override
  void dispose() {
    for (final c in [ad, por, g, kcal, p, k, y]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final kc = parseNum(kcal.text);
    if (ad.text.trim().isEmpty || kc == null || kc < 0 || kc > 5000) return toast(context, 'Ad ve kalori gerekli');
    double n(TextEditingController c) => (parseNum(c.text) ?? 0).clamp(0, 1000).toDouble();
    final grams = (parseNum(g.text) ?? 0).clamp(0, 5000).toDouble();
    Navigator.pop(
      context,
      Food(ad.text.trim(), 'Benim', por.text.trim().isEmpty ? (grams > 0 ? '${f1(grams)} ${ml ? 'ml' : 'g'}' : '1 porsiyon') : por.text.trim(), grams, kc,
          n(p), n(k), n(y),
          ml: ml, barcode: widget.barcode),
    );
  }

  @override
  Widget build(BuildContext context) {
    const numKb = TextInputType.numberWithOptions(decimal: true);
    Widget pair(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);
    return AlertDialog(
      title: Text(widget.barcode != null ? 'Ürünü ekle' : 'Kendi yemeğini ekle'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.barcode != null) Muted('Barkod: ${widget.barcode}. Değerleri paketin arkasındaki "100 g için" sütunundan gir.', size: 12),
          TextField(controller: ad, decoration: const InputDecoration(labelText: 'Adı')),
          pair(
            TextField(controller: por, decoration: const InputDecoration(labelText: 'Porsiyon (ör. 1 tabak)')),
            TextField(controller: g, keyboardType: numKb, decoration: InputDecoration(labelText: 'Ağırlığı', suffixText: ml ? 'ml' : 'g')),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('İçecek (ml)'),
            value: ml,
            onChanged: (v) => setState(() => ml = v),
          ),
          pair(
            TextField(controller: kcal, keyboardType: numKb, decoration: const InputDecoration(labelText: 'Kalori', suffixText: 'kcal')),
            TextField(controller: p, keyboardType: numKb, decoration: const InputDecoration(labelText: 'Protein', suffixText: 'g')),
          ),
          pair(
            TextField(controller: k, keyboardType: numKb, decoration: const InputDecoration(labelText: 'Karbonhidrat', suffixText: 'g')),
            TextField(controller: y, keyboardType: numKb, decoration: const InputDecoration(labelText: 'Yağ', suffixText: 'g')),
          ),
          const SizedBox(height: 8),
          const Muted('Bilmediğin değerleri boş bırakabilirsin. Ağırlığı girersen gramla da ekleyebilirsin. Bir kez ekleyince listende kalır.',
              size: 12),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';
import '../widgets.dart';
import 'kilo_grafik.dart';

class VucutScreen extends StatefulWidget {
  const VucutScreen({super.key});
  @override
  State<VucutScreen> createState() => _VucutScreenState();
}

class _VucutScreenState extends State<VucutScreen> {
  final _kg = TextEditingController();
  final _m = {for (final f in measureFields) f.$1: TextEditingController()};
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _kg.dispose();
    for (final c in _m.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.calc();
    final ws = s.weights;
    const numKb = TextInputType.numberWithOptions(decimal: true);

    return TabList('vucut', padding: const EdgeInsets.all(12), children: [
      const TabTip('vucut',
          'Kilo her gün biraz oynar; haftada 2-3 kez, hep aynı koşulda (sabah, aç karnına) tartıl ve grafiğin genel yönüne bak. '
          'Bel, kalça gibi ölçülerini 2-3 haftada bir girmen yeterli.'),
      SectionCard(title: 'Kilo takibi', children: [
        const WeightChart(),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(iso(_date) == today() ? 'Bugün' : fd(iso(_date))),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now());
                if (d != null) setState(() => _date = d);
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _kg,
              keyboardType: numKb,
              decoration: InputDecoration(hintText: f1(c.w), suffixText: 'kg', isDense: true, border: const OutlineInputBorder()),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () {
            final kg = parseNum(_kg.text);
            if (kg == null || kg < 25 || kg > 350) return toast(context, 'Geçerli bir kilo gir');
            s.addWeight(iso(_date), kg);
            _kg.clear();
            FocusScope.of(context).unfocus();
            toast(context, 'Kilo kaydedildi');
          },
          child: const Text('Kilo kaydet'),
        ),
        if (ws.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Muted('Tüm kayıtlar (${ws.length})'),
            children: [
              for (var i = ws.length - 1; i >= 0; i--)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${fd(ws[i].d)}  ·  ${f1(ws[i].kg)} kg'),
                  subtitle: i > 0
                      ? Text(
                          '${ws[i].kg - ws[i - 1].kg > 0 ? '+' : ''}${f1(ws[i].kg - ws[i - 1].kg)} kg',
                          style: TextStyle(color: _changeColor(context, c.amac, ws[i].kg - ws[i - 1].kg)),
                        )
                      : null,
                  trailing: IconButton(
                    tooltip: '${fd(ws[i].d)} kaydını sil',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => toastUndo(context, 'Kilo kaydı silindi', s.removeWeight(ws[i].d)),
                  ),
                ),
            ],
          ),
      ]),
      const EtaCard(),
      SectionCard(title: 'Vücut ölçüleri (cm)', children: [
        const Muted('2 haftada bir ölçmen yeterli. Tartı durduğunda bile bel incelebilir — özellikle ağırlık çalışırken.'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final f in measureFields)
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(100).clamp(100, 150).toDouble(),
              child: TextField(
                controller: _m[f.$1],
                keyboardType: numKb,
                decoration: InputDecoration(labelText: f.$2, isDense: true, border: const OutlineInputBorder()),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            final v = <String, double>{};
            for (final f in measureFields) {
              final n = parseNum(_m[f.$1]!.text);
              if (n != null && n > 0 && n < 300) v[f.$1] = n;
            }
            if (v.isEmpty) return toast(context, 'En az bir ölçü gir');
            s.addMeasure(v);
            for (final c in _m.values) {
              c.clear();
            }
            FocusScope.of(context).unfocus();
            toast(context, 'Ölçüler kaydedildi');
          },
          child: const Text('Ölçüleri kaydet'),
        ),
        const SizedBox(height: 12),
        if (s.measures.isEmpty)
          const Empty('Henüz ölçü kaydı yok.')
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 16,
              horizontalMargin: 0,
              headingRowHeight: 36,
              dataRowMinHeight: 36,
              dataRowMaxHeight: 40,
              columns: [
                const DataColumn(label: Text('Tarih')),
                for (final f in measureFields) DataColumn(label: Text(f.$2), numeric: true),
                const DataColumn(label: Text('')),
              ],
              rows: [
                for (final m in s.measures.reversed)
                  DataRow(cells: [
                    DataCell(Text(fd(m.d))),
                    for (final f in measureFields) DataCell(Text(m.v[f.$1] != null ? f1(m.v[f.$1]!) : '–')),
                    DataCell(IconButton(
                      tooltip: '${fd(m.d)} ölçülerini sil',
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => toastUndo(context, 'Ölçü kaydı silindi', s.removeMeasure(m.d)),
                    )),
                  ]),
                if (s.measures.length > 1)
                  DataRow(cells: [
                    const DataCell(Text('Toplam fark', style: TextStyle(fontWeight: FontWeight.w700))),
                    for (final f in measureFields) DataCell(_diffCell(s.measures.where((m) => m.v[f.$1] != null).map((m) => m.v[f.$1]!).toList())),
                    const DataCell(SizedBox()),
                  ]),
              ],
            ),
          ),
      ]),
    ]);
  }

  /// Kilo farkının rengi amaca göre: verirken azalma, alırken artış yeşil; korurken renksiz.
  Color? _changeColor(BuildContext context, String amac, double d) {
    if (amac == 'koru' || d == 0) return null;
    return (amac == 'al') == (d > 0) ? readable(context, accent) : Theme.of(context).colorScheme.error;
  }

  Widget _diffCell(List<double> a) {
    if (a.length < 2) return const Text('–');
    final d = a.last - a.first;
    return Text('${d > 0 ? '+' : ''}${f1(d)}', style: const TextStyle(fontWeight: FontWeight.w700));
  }
}

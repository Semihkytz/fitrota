import 'package:flutter/material.dart';

import '../data.dart';
import '../widgets.dart';

void openLibrary(BuildContext context) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Hareket kütüphanesi')), body: const HareketlerScreen())),
    );

class HareketlerScreen extends StatefulWidget {
  const HareketlerScreen({super.key});
  @override
  State<HareketlerScreen> createState() => _HareketlerScreenState();
}

class _HareketlerScreenState extends State<HareketlerScreen> {
  String _kas = 'Tümü', _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = exercises.where((e) => (_kas == 'Tümü' || e.kas == _kas) && (q.isEmpty || e.ad.toLowerCase().contains(q))).toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Hareket ara…', border: OutlineInputBorder(), isDense: true),
        onChanged: (v) => setState(() => _q = v),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: muscles.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => ChoiceChip(
            label: Text(muscles[i]),
            selected: _kas == muscles[i],
            onSelected: (_) => setState(() => _kas = muscles[i]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Card(
        child: list.isEmpty
            ? const Empty('Sonuç yok.')
            : Column(children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Text(list[i].ad, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Wrap(children: [Tag(list[i].kas), Tag(list[i].ek), Tag(list[i].z)]),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showExercise(context, list[i].id),
                  ),
                ],
              ]),
      ),
    ]);
  }
}

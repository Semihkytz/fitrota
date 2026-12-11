import 'package:flutter/material.dart';

import '../notify.dart';
import '../store.dart';
import '../widgets.dart';

const _gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String _hm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

class HatirlaticiScreen extends StatelessWidget {
  const HatirlaticiScreen({super.key});

  Future<void> _change(BuildContext context, void Function(Reminders r) fn, {bool turningOn = false}) async {
    final s = StoreScope.of(context);
    if (turningOn && Notifier.supported) {
      final ok = await Notifier.requestPermission();
      if (!ok) {
        if (context.mounted) toast(context, 'Bildirim izni verilmedi. Telefon ayarlarından FitRota için bildirimleri açabilirsin.');
        return;
      }
    }
    s.update(() => fn(s.reminders));
    await Notifier.apply(s);
  }

  Widget _switch(BuildContext context, IconData icon, String title, String sub, bool value, void Function(Reminders, bool) set) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub),
        value: value,
        onChanged: (v) => _change(context, (r) => set(r, v), turningOn: v),
      );

  Widget _time(BuildContext context, String label, int h, int m, void Function(Reminders, TimeOfDay) set) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.schedule),
        title: Text(label),
        trailing: Text(_hm(h, m), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        onTap: () async {
          final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: h, minute: m), helpText: 'Saat seç');
          if (t != null && context.mounted) _change(context, (r) => set(r, t));
        },
      );

  Widget _hours(BuildContext context, {required int start, required int end, required int every, required List<int> starts,
          required List<int> ends, required void Function(Reminders, int, int, int) set}) =>
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('s$start'),
            initialValue: start,
            decoration: const InputDecoration(labelText: 'Başlangıç', border: OutlineInputBorder(), isDense: true),
            items: [for (final h in starts) DropdownMenuItem(value: h, child: Text(_hm(h, 0)))],
            onChanged: (v) => _change(context, (r) => set(r, v!, end, every)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('e$end'),
            initialValue: end,
            decoration: const InputDecoration(labelText: 'Bitiş', border: OutlineInputBorder(), isDense: true),
            items: [for (final h in ends) DropdownMenuItem(value: h, child: Text(_hm(h, 0)))],
            onChanged: (v) => _change(context, (r) => set(r, start, v!, every)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('v$every'),
            initialValue: every,
            decoration: const InputDecoration(labelText: 'Aralık', border: OutlineInputBorder(), isDense: true),
            items: [for (final h in [1, 2, 3]) DropdownMenuItem(value: h, child: Text('$h saat'))],
            onChanged: (v) => _change(context, (r) => set(r, start, end, v!)),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final r = s.reminders;
    final su = waterHours(r), mola = molaHours(r);
    final (uh, um) = r.uykuAlert;
    return Scaffold(
      appBar: AppBar(title: const Text('Hatırlatıcılar')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (!Notifier.supported)
          const SectionCard(children: [
            Muted('Hatırlatıcılar yalnızca telefon uygulamasında çalışır. Ayarları burada yapabilirsin ama bildirim gelmez.', color: warnColor),
          ]),
        const Padding(padding: EdgeInsets.fromLTRB(4, 4, 4, 8), child: Muted('GÜNLÜK', size: 12)),
        SectionCard(children: [
          _switch(context, Icons.water_drop, 'Su içme', 'Bildirimdeki "+1 bardak içtim" ile uygulamayı açmadan ekle. Hedefe ulaşınca o gün susar', r.su, (r, v) => r.su = v),
          if (r.su) ...[
            _hours(context,
                start: r.suStart,
                end: r.suEnd,
                every: r.suEvery,
                starts: [for (var h = 6; h <= 14; h++) h],
                ends: [for (var h = 16; h <= 23; h++) h],
                set: (r, a, b, c) => r
                  ..suStart = a
                  ..suEnd = b
                  ..suEvery = c),
            const SizedBox(height: 8),
            Muted('Günde ${su.length} hatırlatma: ${su.map((h) => _hm(h, 0)).join(', ')}', size: 12),
          ],
        ]),
        SectionCard(children: [
          _switch(context, Icons.restaurant, 'Öğün kaydı', 'Akşam yemeklerini girmeyi hatırlatır; o gün kayıt girdiysen gelmez', r.ogun,
              (r, v) => r.ogun = v),
          if (r.ogun) _time(context, 'Saat', r.ogunH, r.ogunM, (r, t) => r
            ..ogunH = t.hour
            ..ogunM = t.minute),
        ]),
        SectionCard(children: [
          _switch(context, Icons.monitor_weight, 'Sabah tartısı', 'Her gün aynı saatte tartılmayı hatırlatır', r.tarti, (r, v) => r.tarti = v),
          if (r.tarti) _time(context, 'Saat', r.tartiH, r.tartiM, (r, t) => r
            ..tartiH = t.hour
            ..tartiM = t.minute),
        ]),
        SectionCard(children: [
          _switch(context, Icons.bedtime, 'Uyku', 'Yatma saatinden 30 dakika önce hatırlatır', r.uyku, (r, v) => r.uyku = v),
          if (r.uyku) ...[
            _time(context, 'Yatma saati', r.uykuH, r.uykuM, (r, t) => r
              ..uykuH = t.hour
              ..uykuM = t.minute),
            Muted('Hatırlatma ${_hm(uh, um)}\'de gelir. Kas onarımı için 7-8 saat uyku hedefle.', size: 12),
          ],
        ]),
        SectionCard(children: [
          _switch(context, Icons.directions_walk, 'Hareket molası', 'Hafta içi gün boyu kalkıp hareket etmeyi hatırlatır', r.mola,
              (r, v) => r.mola = v),
          if (r.mola) ...[
            _hours(context,
                start: r.molaStart,
                end: r.molaEnd,
                every: r.molaEvery,
                starts: [for (var h = 7; h <= 13; h++) h],
                ends: [for (var h = 14; h <= 21; h++) h],
                set: (r, a, b, c) => r
                  ..molaStart = a
                  ..molaEnd = b
                  ..molaEvery = c),
            const SizedBox(height: 8),
            Muted('Pazartesi-Cuma, günde ${mola.length} kez: ${mola.map((h) => _hm(h, 0)).join(', ')}', size: 12),
          ],
        ]),
        const Padding(padding: EdgeInsets.fromLTRB(4, 8, 4, 8), child: Muted('ANTRENMAN', size: 12)),
        SectionCard(children: [
          _switch(context, Icons.fitness_center, 'Antrenman günü', 'Seçtiğin günlerde antrenmanı hatırlatır', r.ant, (r, v) => r.ant = v),
          if (r.ant) ...[
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(_gunler[d - 1]),
                  selected: r.antDays.contains(d),
                  // Kendi planda günler plandan gelir
                  onSelected: s.usingMyPlan
                      ? null
                      : (on) => _change(context, (r) {
                            on ? r.antDays.add(d) : r.antDays.remove(d);
                            r.antDays.sort();
                          }),
                ),
            ]),
            if (s.usingMyPlan)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Muted('Günler antrenman planından alınıyor. Değiştirmek için Antrenman > Planım > Düzenle.', size: 12),
              )
            else if (r.antDays.length != s.profile!.gun)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Muted('Haftalık hedefin ${s.profile!.gun} gün; ${r.antDays.length} gün seçili.', size: 12),
              ),
            _time(context, 'Saat', r.antH, r.antM, (r, t) => r
              ..antH = t.hour
              ..antM = t.minute),
          ],
        ]),
        const Padding(padding: EdgeInsets.fromLTRB(4, 8, 4, 8), child: Muted('HAFTALIK', size: 12)),
        SectionCard(children: [
          _switch(context, Icons.insights, 'Haftalık rapor', 'Pazar 20:00\'de haftanın özetini hatırlatır', r.rapor, (r, v) => r.rapor = v),
          _switch(context, Icons.cloud_upload_outlined, 'Haftalık yedek', 'Pazar akşamı yedek almayı hatırlatır', r.yedek, (r, v) => r.yedek = v),
        ]),
        if (Notifier.supported)
          OutlinedButton.icon(
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Deneme bildirimi gönder'),
            onPressed: () async {
              final ok = await Notifier.test();
              if (context.mounted && !ok) toast(context, 'Bildirim izni yok. Telefon ayarlarından FitRota için bildirimleri aç.');
            },
          ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Muted(
              'Bildirime dokununca ilgili ekran açılır. Pil tasarrufu için bildirimler birkaç dakika gecikebilir; gelmiyorsa telefon ayarlarında '
              'FitRota için pil kısıtlamasını kapat. Su ve öğün hatırlatmaları 10 gün ileriye kurulur ve uygulamayı her açtığında yenilenir.',
              size: 12),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }
}

import 'package:flutter/material.dart';

import '../widgets.dart';
import '../yenilikler.dart';

/// "Yenilikler" penceresi.
Future<void> showWhatsNew(BuildContext context, List<(String, List<String>)> items) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.new_releases_outlined),
        title: Text(items.length == 1 ? 'Yenilikler · ${items.first.$1}' : 'Yenilikler'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (v, xs) in items) ...[
              if (items.length > 1) Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text('Sürüm $v', style: const TextStyle(fontWeight: FontWeight.w800))),
              for (final x in xs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.check, size: 18, color: readable(c, accent))),
                    const SizedBox(width: 8),
                    Expanded(child: Text(x)),
                  ]),
                ),
            ],
          ]),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Harika'))],
      ),
    );

class _Page {
  final IconData icon;
  final String title, body;
  const _Page(this.icon, this.title, this.body);
}

const _pages = [
  _Page(Icons.waving_hand_outlined, 'FitRota\'ya hoş geldin',
      'Antrenmanlarını, yediklerini ve kilonu tek yerde takip edeceksin. Birkaç sayfada nasıl kullanıldığını göstereyim.'),
  _Page(Icons.home_outlined, 'Özet',
      'Her gün ilk bakacağın yer; saate göre değişir. Sabah tartı, gün içinde kalori ve antrenman, akşam günün sonucu öne çıkar. '
          'Yeşil + ile her şeyi tek yerden ekle.'),
  _Page(Icons.fitness_center, 'Antrenman',
      'Hazır salon ya da ev programıyla başla veya kendi haftalık planını kur. Antrenman modunda ağırlığı ve tekrarı −/+ ile ayarla, seti tamamla; '
          'dinlenme sayacı kendiliğinden başlar. Bilmediğin bir hareketin adına dokun: nasıl yapıldığını ve çalışan kasları gösterir.'),
  _Page(Icons.restaurant_outlined, 'Beslenme',
      'Yediklerini porsiyonla ya da gramla ekle, paketli ürünlerde barkodu okut. Günlük kalori ve protein hedefin '
          'bilgilerine göre hesaplandı; çubuklar ne kadar kaldığını gösterir.'),
  _Page(Icons.insights_outlined, 'Vücut ve İlerleme',
      'Kilo grafiğin, vücut ölçülerin, haftalık raporun ve rozetlerin burada. Haftalık rapor sana özel öneriler verir; '
          'kilonun tek bir güne değil, haftalık gidişata bak.'),
  _Page(Icons.notifications_active_outlined, 'Hatırlatıcılar ve yedek',
      'Üstteki zil simgesinden su, öğün, antrenman ve uyku hatırlatıcılarını açabilirsin. Kayıtların hesap açmadan bu telefonda durur; '
          'Profil\'den ara sıra yedek almayı unutma.'),
];

/// İlk açılışta (ve Profil'den istenince) gösterilen kısa tanıtım.
class IntroScreen extends StatefulWidget {
  /// true: Profil'den açıldı, bitince geri döner.
  final bool replay;
  const IntroScreen({super.key, this.replay = false});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _done() {
    final s = StoreScope.of(context);
    if (widget.replay) {
      Navigator.pop(context);
      if (!s.introSeen) s.update(() => s.introSeen = true);
    } else {
      // Yeni kullanıcıya tanıtımdan hemen sonra "Yenilikler" gösterme
      s.update(() => s
        ..introSeen = true
        ..lastVersion = appVersion);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final last = _i == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: last ? const SizedBox(height: 48) : TextButton(onPressed: _done, child: const Text('Geç')),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (c, i) {
                    final p = _pages[i];
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      child: Column(children: [
                        const SizedBox(height: 24),
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                          child: Icon(p.icon, size: 56, color: cs.onPrimaryContainer),
                        ),
                        const SizedBox(height: 32),
                        Text(p.title,
                            textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 14),
                        Text(p.body, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.45, color: cs.onSurfaceVariant)),
                      ]),
                    );
                  },
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: i == _i ? cs.primary : cs.outlineVariant, borderRadius: BorderRadius.circular(99)),
                  ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Row(children: [
                  if (_i > 0)
                    TextButton(
                      onPressed: () => _pc.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                      child: const Text('Geri'),
                    ),
                  const Spacer(),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
                    onPressed: last ? _done : () => _pc.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                    child: Text(last ? 'Başlayalım' : 'İleri'),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

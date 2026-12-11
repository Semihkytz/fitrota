import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../backup.dart';
import '../data.dart';
import '../guncelleme.dart';
import '../store.dart';
import '../util.dart';
import '../widgets.dart';
import '../yenilikler.dart';
import 'hedef_sec.dart';
import 'tanitim.dart';

const _aktiviteler = [
  (1.2, 'Masa başı, çok az hareket'),
  (1.375, 'Hafif hareketli (haftada 1-3 gün spor)'),
  (1.55, 'Orta hareketli (haftada 3-5 gün spor)'),
  (1.725, 'Çok hareketli (ağır iş / her gün spor)'),
];

class ProfilForm extends StatefulWidget {
  final bool first;
  const ProfilForm({super.key, required this.first});
  @override
  State<ProfilForm> createState() => _ProfilFormState();
}

class _ProfilFormState extends State<ProfilForm> {
  late final TextEditingController ad, yas, boy, kilo, hedef;
  String cins = 'e', yer = 'salon';
  double akt = 1.375;
  int gun = 3;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final p = StoreScope.of(context).profile;
    String n(num? v) => v == null ? '' : f1(v);
    ad = TextEditingController(text: p?.ad ?? '');
    yas = TextEditingController(text: p == null ? '' : '${p.yas}');
    boy = TextEditingController(text: n(p?.boy));
    kilo = TextEditingController(text: n(p?.kilo));
    hedef = TextEditingController(text: n(p?.hedef));
    if (p != null) {
      cins = p.cins;
      akt = _aktiviteler.any((a) => a.$1 == p.akt) ? p.akt : 1.375;
      gun = p.gun.clamp(2, 5);
    }
  }

  @override
  void dispose() {
    for (final c in [ad, yas, boy, kilo, hedef]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final s = StoreScope.of(context);
    final y = parseNum(yas.text), b = parseNum(boy.text), k = parseNum(kilo.text), h = parseNum(hedef.text);
    String? err;
    if (y == null || y < 13 || y > 100) {
      err = 'Yaşını kontrol et (13-100)';
    } else if (b == null || b < 120 || b > 230) {
      err = 'Boyunu cm olarak gir';
    } else if (k == null || k < 25 || k > 350) {
      err = 'Kilonu kontrol et';
    } else if (h == null || h < 25 || h > 350) {
      err = 'Hedef kilonu gir';
    }
    if (err != null) return toast(context, err);
    s.saveProfile(
      Profile(ad: ad.text.trim(), cins: cins, yas: y!.round(), boy: b!, kilo: k!, hedef: h!, akt: akt, gun: gun, odak: s.profile?.odak, seviye: s.profile?.seviye ?? 0),
      place: widget.first ? yer : null,
    );
    if (!widget.first) {
      Navigator.pop(context);
      toast(context, 'Profil güncellendi');
    }
  }

  InputDecoration _d(String l, [String? suffix]) => InputDecoration(labelText: l, suffixText: suffix, border: const OutlineInputBorder(), isDense: true);

  @override
  Widget build(BuildContext context) {
    const num = TextInputType.numberWithOptions(decimal: true);
    Widget pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 12), child: Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.first) ...[
        Text('Hoş geldin! Önce seni tanıyalım', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Muted('Bu bilgilerle günlük kalori, protein ve su hedefini hesaplayacağım. Her şey sadece bu telefonda saklanır.'),
        const SizedBox(height: 18),
      ],
      Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: ad, decoration: _d('Adın (opsiyonel)'))),
      pair(
        DropdownButtonFormField<String>(
          initialValue: cins,
          decoration: _d('Cinsiyet'),
          items: const [DropdownMenuItem(value: 'e', child: Text('Erkek')), DropdownMenuItem(value: 'k', child: Text('Kadın'))],
          onChanged: (v) => setState(() => cins = v!),
        ),
        TextField(controller: yas, keyboardType: TextInputType.number, decoration: _d('Yaş')),
      ),
      pair(
        TextField(controller: boy, keyboardType: num, decoration: _d('Boy', 'cm')),
        TextField(controller: kilo, keyboardType: num, decoration: _d(widget.first ? 'Şu anki kilo' : 'Başlangıç kilosu', 'kg')),
      ),
      pair(
        TextField(controller: hedef, keyboardType: num, decoration: _d('Hedef kilo', 'kg')),
        StoreScope.of(context).usingMyPlan
            ? InputDecorator(decoration: _d('Haftada kaç gün'), child: Text('${StoreScope.of(context).profile!.gun} gün · planından'))
            : DropdownButtonFormField<int>(
                initialValue: gun,
                decoration: _d('Haftada kaç gün'),
                items: [for (final n in [2, 3, 4, 5]) DropdownMenuItem(value: n, child: Text('$n gün'))],
                onChanged: (v) => setState(() => gun = v!),
              ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<double>(
          initialValue: akt,
          isExpanded: true,
          decoration: _d('Günlük hareketlilik (antrenman hariç)'),
          items: [for (final a in _aktiviteler) DropdownMenuItem(value: a.$1, child: Text(a.$2, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() => akt = v!),
        ),
      ),
      if (widget.first)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DropdownButtonFormField<String>(
            initialValue: yer,
            decoration: _d('Nerede çalışacaksın?'),
            items: const [
              DropdownMenuItem(value: 'salon', child: Text('Spor salonunda')),
              DropdownMenuItem(value: 'ev', child: Text('Evde, ekipmansız')),
            ],
            onChanged: (v) => setState(() => yer = v!),
          ),
        ),
      FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: Text(widget.first ? 'Başla' : 'Kaydet')),
      if (widget.first) ...[
        const SizedBox(height: 12),
        const Muted('Başla\'ya basarak FitRota\'nın tıbbi tavsiye yerine geçmediğini kabul etmiş olursun. Bir sağlık sorunun varsa '
            'yeni bir egzersiz ya da diyet programına başlamadan önce doktoruna danış.', size: 12),
        TextButton(
          onPressed: () => launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication),
          child: const Text('Gizlilik politikası'),
        ),
      ],
    ]);
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.all(20), shrinkWrap: true, children: const [ProfilForm(first: true)]),
            ),
          ),
        ),
      );
}

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  Future<void> _import(BuildContext context) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Yedekten yükle'),
        content: TextField(
          controller: c,
          maxLines: 8,
          decoration: const InputDecoration(hintText: 'Yedek metnini buraya yapıştır', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Yükle')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    if (!await confirm(context, 'Mevcut veriler yedekteki verilerle değiştirilsin mi?', ok: 'Değiştir')) return;
    if (!context.mounted) return;
    final s = StoreScope.of(context);
    if (s.importJson(c.text)) {
      Navigator.pop(context);
      toast(context, 'Yedek yüklendi');
    } else {
      toast(context, 'Geçersiz yedek metni');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const ProfilForm(first: false),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => openGoalPicker(context),
          icon: const Icon(Icons.flag_outlined),
          label: Text('Hedef türü: ${(odaklar[s.profile?.odak] ?? odaklar[s.profile == null ? 'koru' : s.calc().amac]!).ad}'),
        ),
        const SizedBox(height: 28),
        Text('Veriler', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Muted('Kayıtların bu telefonda durur; Android yedeklemen açıksa Google hesabındaki yedeğine de eklenebilir. Yedek dosyasını Drive\'a ya da kendine WhatsApp ile gönder; '
            'telefon değişince oradan geri yüklersin.\nSon yedek: ${s.lastBackup == null ? 'hiç alınmadı' : fd(s.lastBackup!)}'),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(icon: const Icon(Icons.ios_share), label: const Text('Yedek dosyası paylaş'), onPressed: () => shareBackup(context)),
          OutlinedButton.icon(
            icon: const Icon(Icons.file_open_outlined),
            label: const Text('Dosyadan geri yükle'),
            onPressed: () async {
              if (await restoreBackup(context) && context.mounted) Navigator.pop(context);
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Metin olarak kopyala'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: s.exportJson()));
              s.markBackup();
              if (context.mounted) toast(context, 'Yedek panoya kopyalandı; not uygulamasına yapıştırıp sakla');
            },
          ),
          OutlinedButton.icon(icon: const Icon(Icons.paste), label: const Text('Metinden yükle'), onPressed: () => _import(context)),
          if (s.damagedCopy != null) ...[
            OutlinedButton.icon(
              icon: const Icon(Icons.healing_outlined),
              label: const Text('Kurtarma dosyasını paylaş'),
              onPressed: () => shareDamagedCopy(context),
            ),
            TextButton(
              onPressed: () async {
                if (await confirm(context, 'Okunamayan verinin saklanan kopyası silinsin mi? Şu anki kayıtların etkilenmez.')) s.discardDamagedCopy();
              },
              child: const Text('Kurtarma kopyasını sil'),
            ),
          ],
          TextButton.icon(
            icon: const Icon(Icons.delete_forever),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            label: const Text('Tüm veriyi sil'),
            onPressed: () async {
              if (await confirm(context, 'Tüm kayıtların kalıcı olarak silinecek. Emin misin?') && context.mounted) {
                Navigator.pop(context);
                s.reset();
              }
            },
          ),
        ]),
        const SizedBox(height: 28),
        Text('Yardım', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.slideshow),
            label: const Text('Uygulama tanıtımını tekrar izle'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IntroScreen(replay: true))),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.new_releases_outlined),
            label: const Text('Yenilikler'),
            onPressed: () => showWhatsNew(context, changelog),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.lightbulb_outline),
            label: const Text('İpuçlarını yeniden göster'),
            onPressed: s.tipsSeen.isEmpty
                ? null
                : () {
                    s.update(() => s.tipsSeen.clear());
                    toast(context, 'İpuçları sekmelerde yeniden görünecek');
                  },
          ),
        ]),
        const SizedBox(height: 28),
        const AboutSection(),
      ]),
    );
  }
}

const privacyUrl = 'https://semihkytz.github.io/fittakip/gizlilik.html';
const healthNotice = 'FitRota genel bilgilendirme ve kişisel takip amaçlıdır; tıbbi tavsiye, teşhis ya da tedavi yerine geçmez. '
    'Kalori ve besin değerleri yaklaşıktır. Bir sağlık sorunun varsa, hamileysen ya da yeni bir egzersiz veya diyet programına '
    'başlamadan önce bir doktora danış. Egzersiz sırasında ağrı, baş dönmesi ya da nefes darlığı hissedersen hemen dur.';

class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Hakkında', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Muted('FitRota $appVersion'),
      const SizedBox(height: 10),
      const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.health_and_safety_outlined, size: 20, color: warnColor),
        SizedBox(width: 8),
        Expanded(child: Muted(healthNotice)),
      ]),
      const SizedBox(height: 10),
      const Muted('Barkodlu ürün bilgileri Open Food Facts veritabanından (Open Database License) alınır. '
          'Hareket ve yemek listeleri genel kaynaklara dayanan yaklaşık değerlerdir.'),
      const SizedBox(height: 6),
      Wrap(spacing: 4, children: [
        if (Updater.supported)
          TextButton.icon(
            icon: const Icon(Icons.system_update, size: 18),
            label: const Text('Güncellemeleri denetle'),
            onPressed: () => checkNow(context),
          ),
        TextButton.icon(
          icon: const Icon(Icons.privacy_tip_outlined, size: 18),
          label: const Text('Gizlilik politikası'),
          onPressed: () => launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication),
        ),
        TextButton.icon(
          icon: const Icon(Icons.description_outlined, size: 18),
          label: const Text('Lisanslar'),
          onPressed: () => showLicensePage(context: context, applicationName: 'FitRota', applicationVersion: appVersion),
        ),
        TextButton.icon(
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Open Food Facts'),
          onPressed: () => launchUrl(Uri.parse('https://world.openfoodfacts.org'), mode: LaunchMode.externalApplication),
        ),
      ]),
    ]);
  }
}

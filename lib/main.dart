import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ana_ekran.dart';
import 'backup.dart';
import 'badges.dart';
import 'dinlenme.dart';
import 'guncelleme.dart';
import 'notify.dart';
import 'screens/antrenman.dart';
import 'screens/antrenman_modu.dart';
import 'screens/beslenme.dart';
import 'screens/hareketler.dart';
import 'screens/hatirlatici.dart';
import 'screens/ilerleme.dart';
import 'screens/ozet.dart';
import 'screens/profil.dart';
import 'screens/hedef.dart';
import 'screens/tanitim.dart';
import 'util.dart';
import 'yenilikler.dart';
import 'screens/vucut.dart';
import 'store.dart';
import 'tema.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Barlow (yazı tipi)'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final store = await Store.load();
  runApp(FitApp(store: store));

  // Bildirime dokununca ilgili sekmeyi aç
  const tabs = {'su': 0, 'yedek': 0, 'ant': 1, 'ogun': 2, 'tarti': 3, 'rapor': 4};
  Notifier.onTap = (p) {
    final t = tabs[p];
    if (t != null && store.profile != null) store.setTab(t);
  };
  // Hatırlatıcıları her açılışta yeniden kur (saat dilimi/ayar değişmiş olabilir)
  if (store.reminders.any) Notifier.apply(store);
  // Su hedefi tutunca / yemek girilince bugünün kalan hatırlatmalarını sustur
  store.addListener(() => Notifier.refreshToday(store));
  // Ana ekran widget'ı: bildirim / widget düğmesinden gelen suyu karşıla, değişince güncelle
  HomeScreenWidget.listen(store);
  HomeScreenWidget.push(store);
  store.addListener(() => HomeScreenWidget.pushSoon(store));
  Updater.refresh(store);
  RestTimer.attach(store);
  RestTimer.onDone = () {
    if (FocusScreen.open > 0) return; // antrenman modu zaten sıradaki sete geçer
    _messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(
      content: Text('Dinlenme bitti, sıradaki set!'),
      duration: Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
    ));
  };
  // Uygulama ertesi gün öne gelirse ileriye dönük planı tazele
  _lifecycle = AppLifecycleListener(onInactive: store.flush, onHide: store.flush, onDetach: store.flush, onResume: () {
    Notifier.ensureFresh(store);
    HomeScreenWidget.push(store);
    Updater.refresh(store);
  });
}

// ignore: unused_element
AppLifecycleListener? _lifecycle;

final _messenger = GlobalKey<ScaffoldMessengerState>();

class FitApp extends StatelessWidget {
  final Store store;
  const FitApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'FitRota',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messenger,
        // Takvim, saat seçici ve ekran okuyucu metinleri de Türkçe; hafta pazartesi başlar
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: fitTheme(Brightness.light),
        darkTheme: fitTheme(Brightness.dark),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  static const _tabs = [
    (Icons.home_outlined, Icons.home, 'Özet'),
    (Icons.fitness_center_outlined, Icons.fitness_center, 'Antrenman'),
    (Icons.restaurant_outlined, Icons.restaurant, 'Beslenme'),
    (Icons.monitor_weight_outlined, Icons.monitor_weight, 'Vücut'),
    (Icons.insights_outlined, Icons.insights, 'İlerleme'),
  ];

  /// Güncellemeden sonraki ilk açılışta yenilikleri bir kez gösterir.
  void _whatsNew(BuildContext context, Store s) {
    if (s.lastVersion == appVersion) return;
    final items = changesSince(s.lastVersion);
    s.lastVersion = appVersion; // tekrar tetiklenmesin
    s.saveQuiet();
    if (items.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) showWhatsNew(context, items);
    });
  }

  /// Açılışta kayıtlarda sorun çıktıysa bir kez anlatır.
  void _reportLoad(BuildContext context, Store s) {
    final issue = s.loadIssue;
    if (issue == null) return;
    s.loadIssue = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) showLoadIssue(context, issue);
    });
  }

  /// Mağazada yeni sürüm varsa pencereyle haber verir.
  void _offerUpdate(BuildContext context, Store s) {
    if (!s.askUpdate || ModalRoute.of(context)?.isCurrent == false) return;
    s.markUpdateAsked(); // tekrar tetiklenmesin
    final u = s.pendingUpdate!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) showUpdateDialog(context, u);
    });
  }

  void _announceMilestones(BuildContext context, Store s) {
    if (s.newMilestones.isEmpty) return;
    final hedef = s.profile!.hedef;
    final kg = s.newMilestones.last;
    s.newMilestones.clear();
    final last = (kg - hedef).abs() < 0.01;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        persist: false,
        content: Text(last ? '🏆 Hedef kilona ulaştın: ${f1(kg)} kg! Kendini tebrik et.' : '🎯 Ara hedef tamam: ${f1(kg)} kg! Bir sonrakine devam.'),
        action: SnackBarAction(label: 'Hedefim', onPressed: () => openGoal(context)),
      ));
    });
  }

  void _announceBadges(BuildContext context, Store s) {
    if (s.newBadges.isEmpty || FocusScreen.open > 0) return; // antrenman bitince göster
    final names = {for (final b in evaluateBadges(s)) b.def.id: b.def.ad};
    final text = s.newBadges.map((id) => names[id] ?? id).join(', ');
    s.newBadges.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        persist: false,
        content: Text('🏅 Yeni rozet: $text'),
        action: SnackBarAction(label: 'Gör', onPressed: () => s.setTab(4)),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    _reportLoad(context, s);
    if (s.profile == null) return const OnboardingScreen();
    if (!s.introSeen) return const IntroScreen();
    _whatsNew(context, s);
    _offerUpdate(context, s);
    _announceMilestones(context, s);
    _announceBadges(context, s);
    const pages = [OzetScreen(), AntrenmanScreen(), BeslenmeScreen(), VucutScreen(), IlerlemeScreen()];
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(TextSpan(children: [
          const TextSpan(text: 'Fit', style: TextStyle(fontWeight: FontWeight.w800)),
          TextSpan(text: 'Rota', style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
        ])),
        actions: [
          IconButton(tooltip: 'Hareket kütüphanesi', icon: const Icon(Icons.menu_book_outlined), onPressed: () => openLibrary(context)),
          IconButton(
            tooltip: 'Hatırlatıcılar',
            icon: Icon(s.reminders.any ? Icons.notifications_active : Icons.notifications_none),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HatirlaticiScreen())),
          ),
          IconButton(
            tooltip: 'Profil',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilScreen())),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          const RestBar(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: AnimatedSwitcher(
                  duration: motion(context, 220),
                  reverseDuration: motion(context, 90),
                  switchInCurve: fitEase,
                  transitionBuilder: (ch, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(position: Tween(begin: const Offset(0, .015), end: Offset.zero).animate(a), child: ch),
                  ),
                  child: KeyedSubtree(key: ValueKey(s.tab), child: pages[s.tab]),
                ),
              ),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: s.tab,
        onDestinationSelected: s.setTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final t in _tabs) NavigationDestination(icon: Icon(t.$1), selectedIcon: Icon(t.$2), label: t.$3),
        ],
      ),
    );
  }
}

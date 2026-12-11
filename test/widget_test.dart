import 'dart:convert';
import 'dart:io';

import 'package:fit_takip/ana_ekran.dart';
import 'package:fit_takip/barcode.dart';
import 'package:fit_takip/data.dart';
import 'package:fit_takip/demo.dart';
import 'package:fit_takip/dinlenme.dart';
import 'package:fit_takip/foods.dart';
import 'package:fit_takip/goals.dart';
import 'package:fit_takip/guncelleme.dart';
import 'package:fit_takip/kardiyo.dart';
import 'package:fit_takip/koc.dart';
import 'package:fit_takip/yenilikler.dart';
import 'package:fit_takip/main.dart';
import 'package:fit_takip/muscles.dart';
import 'package:fit_takip/notify.dart';
import 'package:fit_takip/report.dart';
import 'package:fit_takip/screens/antrenman_modu.dart';
import 'package:fit_takip/screens/hedef_sec.dart';
import 'package:fit_takip/screens/ozet.dart';
import 'package:fit_takip/screens/toparlanma.dart';
import 'package:fit_takip/store.dart';
import 'package:fit_takip/toparlanma.dart';
import 'package:fit_takip/util.dart';
import 'package:fit_takip/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  Future<ByteData> f(String n) => File('assets/fonts/$n.ttf').readAsBytes().then((b) => ByteData.sublistView(b));
  await (FontLoader('Barlow')..addFont(f('Barlow-Regular'))..addFont(f('Barlow-SemiBold'))..addFont(f('Barlow-Bold'))).load();
  await (FontLoader('BarlowCondensed')..addFont(f('BarlowCondensed-SemiBold'))..addFont(f('BarlowCondensed-Bold'))).load();
}

void main() {
  setUpAll(() => Store.saveDelay = Duration.zero); // testlerde hemen yaz
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TabList.reset();
  });

  test('antrenman akışı: başlat, set tamamla, bitir, rekor', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80), place: 'salon');
    expect(s.calc().amac, 'ver');

    s.startWorkout(0);
    final it = s.active!.items.first;
    it.sets.first.kg = '10';
    expect(s.toggleSet(it, it.sets.first), isTrue); // tekrar boş -> hedef tekrar yazılır
    expect(it.sets.first.reps, '10');
    expect(s.finishWorkout()!.sets, 1);
    expect(s.nextDay, 1);

    s.startWorkout(0);
    final it2 = s.active!.items.first;
    expect(it2.sets.first.kg, '10'); // önceki ağırlık önceden dolduruldu
    it2.sets.first.kg = '12,5';
    s.toggleSet(it2, it2.sets.first);
    expect(s.finishWorkout()!.prs, ['Goblet Squat']);

    final restored = await Store.load();
    expect(restored.workouts.length, 2);
    expect(restored.workouts.last.items.first.sets.first.kg, 12.5);
  });

  test('yedek dışa/içe aktarma', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62));
    s.addWeight(today(), 69.4);
    final json = s.exportJson();
    s.reset();
    expect(s.profile, isNull);
    expect(s.importJson('çöp'), isFalse);
    expect(s.importJson(json), isTrue);
    expect(s.currentWeight, 69.4);
  });

  test('yemek takibi: toplamlar, son kullanılanlar, özel yemek', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80));
    s.addFood(today(), FoodEntry('kahvalti', 'Haşlanmış yumurta', 75, 6.5, 2));
    s.addFood(today(), FoodEntry('ogle', 'Izgara tavuk göğsü', 250, 46, 1));
    s.update(() => s.todayDaily.kcal = 100); // hızlı eklenen
    expect(s.todayDaily.totalKcal, 75 * 2 + 250 + 100);
    expect(s.todayDaily.totalP, 59);
    expect(s.recentFoods().first.ad, 'Izgara tavuk göğsü');
    s.addCustomFood(const Food('Annemin dolması', 'x', '1 tabak', 300, 320, 9, 35, 15));
    final again = await Store.load();
    expect(again.customFoods.single.ad, 'Annemin dolması');
    expect(again.customFoods.single.k, 35);
    expect(again.todayDaily.foods.length, 2);
  });

  test('yemek listesi tutarlı: benzersiz adlar, makrolar kaloriyle uyumlu', () {
    expect(foods.length, greaterThan(300));
    expect(foods.map((f) => f.ad).toSet().length, foods.length, reason: 'aynı isimli yemek var');
    for (final f in foods) {
      expect(foodCats, contains(f.kat), reason: f.ad);
      expect(f.g, greaterThan(0), reason: f.ad);
      if (alcoholic.contains(f.ad)) continue;
      final fromMacros = 4 * f.p + 4 * f.k + 9 * f.y;
      expect((fromMacros - f.kcal).abs(), lessThanOrEqualTo(f.kcal * .25 + 15), reason: '${f.ad}: ${f.kcal} kcal ama makrolar $fromMacros');
    }
  });

  test('Türkçe karakterden bağımsız arama', () {
    expect(normTr('Izgara Tavuk Göğsü'), normTr('izgara tavuk gogsu'));
    expect(normTr('ŞİŞ'), 'sis');
  });

  test('makrolar, favoriler, şablonlar, önceki günü kopyalama', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80));
    final c = s.calc();
    expect(c.protein * 4 + c.carb * 4 + c.fat * 9, closeTo(c.kcal, 10));

    final dun = iso(DateTime.now().subtract(const Duration(days: 1)));
    s.addFood(dun, FoodEntry('kahvalti', 'Menemen', 220, 11, 1, k: 10, y: 15));
    s.addFood(dun, FoodEntry('kahvalti', 'Simit', 280, 9, 0.5, k: 52, y: 4));
    expect(s.copyMeal(dun, today(), 'kahvalti'), 2);
    expect(s.todayDaily.totalK, 10 + 26);
    expect(s.copyMeal(dun, today(), 'aksam'), 0);

    s.saveTemplate('Sabah', s.daily[dun]!.foods);
    s.applyTemplate(today(), 'ara', s.templates.single);
    expect(s.todayDaily.foods.where((f) => f.m == 'ara').length, 2);

    s.toggleFavorite('Ayran');
    final again = await Store.load();
    expect(again.favorites, {'Ayran'});
    expect(again.templates.single.items.length, 2);
    expect(again.templates.single.kcal, 220 + 140);
    again.toggleFavorite('Ayran');
    expect(again.favorites, isEmpty);
  });

  test('her hareketin kas haritası var ve kas adları geçerli', () {
    for (final e in exercises) {
      final m = exerciseMuscles[e.id];
      expect(m, isNotNull, reason: e.id);
      expect(m!.$1, isNotEmpty, reason: e.id);
      for (final k in [...m.$1, ...m.$2]) {
        expect(muscleNames.containsKey(k), isTrue, reason: '${e.id}: $k');
      }
    }
  });

  test('yedek hatırlatması: 3 gün sonra çıkar, yedekten sonra 7 gün susar', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80));
    expect(s.backupDue, isFalse); // ilk gün
    s.addWeight(iso(DateTime.now().subtract(const Duration(days: 4))), 92.4);
    expect(s.backupDue, isTrue);
    s.markBackup();
    expect(s.backupDue, isFalse);
    s.update(() => s.lastBackup = iso(DateTime.now().subtract(const Duration(days: 8))));
    expect(s.backupDue, isTrue);
  });

  test('haftalık rapor: antrenman, kilo ortalaması, beslenme ve öneriler', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80, gun: 3));
    final ws = parseIso(weekStart(today())).subtract(const Duration(days: 7)); // geçen pazartesi
    String d(int n) => iso(ws.add(Duration(days: n)));
    // Önceki haftalar: kilo 92, goblet 10 kg
    s.addWeight(d(-7), 92.0);
    s.addWeight(d(-5), 92.0);
    s.workouts.add(Workout(1, d(-6), 'A', 40, [WItem('goblet', [WSet(10, 10)])]));
    // Geçen hafta: 3 antrenman, goblet 12 kg (rekor), kilo 91,4 ortalama, 2 gün düşük proteinli kayıt
    for (final n in [0, 2, 4]) {
      s.workouts.add(Workout(10 + n, d(n), 'A', 45, [WItem('goblet', [WSet(12, 10), WSet(12, 10)])]));
    }
    s.addWeight(d(1), 91.6);
    s.addWeight(d(5), 91.2);
    s.addFood(d(1), FoodEntry('ogle', 'Makarna', 300, 10, 2, k: 60, y: 2));
    s.addFood(d(2), FoodEntry('ogle', 'Makarna', 300, 10, 2, k: 60, y: 2));

    final r = buildReport(s, d(0));
    expect(r.current, isFalse);
    expect(r.days, 7);
    expect(r.workouts, 3);
    expect(r.sets, 6);
    expect(r.prs, ['Goblet Squat']);
    expect(r.weight, closeTo(91.4, .001));
    expect(r.weightChange, closeTo(-.6, .001));
    expect(r.loggedDays, 2);
    expect(r.avgKcal, 600);
    expect(r.avgP, 20);
    final text = r.tips.map((t) => t.text).join('\n');
    expect(text, contains('hedefini tutturdun'));
    expect(text, contains('Protein ortalaman 20 g'));
    expect(text, contains('Sadece 2 gün'));
    expect(text, contains('Kalori ortalaman (600) hedefin çok altında'));
    expect(r.tips.where((t) => t.kind == TipKind.good).length, greaterThanOrEqualTo(2)); // hedef + rekor
  });

  test('ekran görüntüsü demo verisi geçerli', () async {
    final s = await Store.load();
    expect(s.importJson(demoJson()), isTrue);
    expect(s.profile!.ad, 'Ali');
    expect(s.workouts.length, 18);
    expect(s.weekStreak(), greaterThanOrEqualTo(1));
    expect(s.todayDaily.foods, isNotEmpty);
    expect(s.program, Store.myPlanKey);
    expect(s.currentProgram.wd, [1, 3, 5]);
    expect(s.introSeen, isTrue);
    expect(demoMode, isFalse); // normal derlemede kapalı
  });

  test('saate göre selamlama', () {
    expect(greeting(DateTime(2026, 1, 1, 7)), 'Günaydın');
    expect(greeting(DateTime(2026, 1, 1, 13)), 'İyi günler');
    expect(greeting(DateTime(2026, 1, 1, 19)), 'İyi akşamlar');
    expect(greeting(DateTime(2026, 1, 1, 2)), 'İyi geceler');
  });

  group('hatırlatıcı planı', () {
    final now = DateTime(2026, 11, 23, 12, 30); // Pazartesi öğlen
    final all = Reminders(
        ant: true, su: true, tarti: true, rapor: true, yedek: true, ogun: true, uyku: true, mola: true, suEvery: 1, molaEvery: 1);

    test('kimlikler benzersiz, hepsi gelecekte, toplam Android sınırının altında', () {
      final p = planReminders(all, now);
      expect(p.map((n) => n.id).toSet().length, p.length);
      expect(p.every((n) => n.at.isAfter(now)), isTrue);
      expect(p.length, lessThan(450)); // Samsung uygulama başına ~500 alarm
    });

    test('su hedefi tuttuysa bugünün kalan su hatırlatmaları kurulmaz', () {
      bool today(Planned n) => n.at.day == now.day;
      final open = planReminders(all, now).where((n) => n.payload == 'su' && today(n)).toList();
      expect(open.map((n) => n.at.hour), [13, 14, 15, 16, 17, 18, 19, 20]);
      expect(planReminders(all, now, waterDone: true).where((n) => n.payload == 'su' && today(n)), isEmpty);
      // ertesi günler etkilenmez
      expect(planReminders(all, now, waterDone: true).where((n) => n.payload == 'su' && n.at.day == 24).length, 11);
    });

    test('yemek girildiyse bugünün öğün hatırlatması yok, yarın var', () {
      final p = planReminders(all, now, mealLogged: true).where((n) => n.payload == 'ogun').toList();
      expect(p.first.at, DateTime(2026, 11, 24, 21));
      expect(p.length, 9);
    });

    test('su mesajları değişiyor', () {
      final titles = planReminders(all, now).where((n) => n.payload == 'su').map((n) => n.title).toSet();
      expect(titles.length, greaterThan(3));
    });

    test('uyku 30 dk önce, gece yarısını geçebilir; mola yalnız hafta içi', () {
      expect(Reminders(uykuH: 23, uykuM: 0).uykuAlert, (22, 30));
      expect(Reminders(uykuH: 0, uykuM: 15).uykuAlert, (23, 45));
      final mola = planReminders(all, now).where((n) => n.payload == 'mola');
      expect(mola.every((n) => n.at.weekday <= 5 && n.repeat == Repeat.weekly), isTrue);
      final uyku = planReminders(all, now).where((n) => n.payload == 'uyku').toList();
      expect(uyku.length, 7);
      expect(uyku.every((n) => n.at.hour == 22 && n.at.minute == 30), isTrue);
    });

    test('kapalıyken hiçbir şey kurulmaz', () {
      expect(planReminders(Reminders(), now), isEmpty);
    });
  });

  group('barkod', () {
    MockClient ok(Map body, [int code = 200]) => MockClient((r) async {
          expect(r.url.host, 'world.openfoodfacts.org');
          // Tarayıcı ve Android ASCII dışı başlıkları reddeder
          for (final v in r.headers.values) {
            expect(v.codeUnits.every((c) => c < 128), isTrue, reason: 'ASCII olmayan başlık: $v');
          }
          expect(r.url.path, contains('/8690000000001.json'));
          return http.Response.bytes(utf8.encode(jsonEncode(body)), code);
        });

    test('ürün bulundu', () async {
      final r = await lookupBarcode('8690000000001',
          client: ok({
            'status': 1,
            'product': {
              'product_name': 'Süzme Yoğurt',
              'brands': 'Örnek Süt',
              'quantity': '500 g',
              'serving_quantity': 150,
              'nutriments': {'energy-kcal_100g': 92, 'proteins_100g': 10, 'carbohydrates_100g': 4, 'fat_100g': 4},
            },
          }));
      expect(r.food!.ad, 'Örnek Süt Süzme Yoğurt');
      expect(r.food!.kcal, 92);
      expect(r.food!.g, 100);
      expect(r.food!.ml, isFalse);
      expect(r.serving, 150);
      expect(r.food!.barcode, '8690000000001');
    });

    test('yalnızca kJ ve ml', () async {
      final r = await lookupBarcode('8690000000001',
          client: ok({
            'status': 1,
            'product': {'product_name': 'Ayran', 'quantity': '1 L', 'nutriments': {'energy_100g': 167}},
          }));
      expect(r.food!.kcal, closeTo(40, 0.5));
      expect(r.food!.ml, isTrue);
    });

    test('bulunamadı ve besin değeri yok', () async {
      expect((await lookupBarcode('8690000000001', client: ok({'status': 0}, 404))).food, isNull);
      final r = await lookupBarcode('8690000000001', client: ok({'status': 1, 'product': {'product_name': 'X', 'nutriments': {}}}));
      expect(r.noNutrition, isTrue);
      expect(r.name, 'X');
    });

    test('bağlantı hatası anlaşılır mesaj verir', () async {
      final c = MockClient((_) async => throw Exception('ağ yok'));
      expect(() => lookupBarcode('8690000000001', client: c), throwsA(isA<BarcodeException>()));
    });
  });

  test('haftalık seri ve rozetler', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80, gun: 2));
    expect(s.newBadges, isEmpty);
    String ago(int n) => iso(DateTime.now().subtract(Duration(days: n)));
    // Geçen hafta ve ondan önceki hafta 2'şer antrenman
    final lastWeek = parseIso(weekStart(today())).subtract(const Duration(days: 7));
    for (final base in [lastWeek, lastWeek.subtract(const Duration(days: 7))]) {
      for (final off in [0, 2]) {
        s.workouts.add(Workout(base.millisecondsSinceEpoch + off, iso(base.add(Duration(days: off))), 'Test', 30, [
          WItem('goblet', [WSet(10, 10)])
        ]));
      }
    }
    s.addWeight(ago(0), 90.5); // 1,5 kg verildi
    expect(s.weekStreak(), 2); // bu hafta henüz bitmedi, seri bozulmaz
    expect(s.bestWeekStreak(), 2);
    expect(s.badges.keys, containsAll(['ant1', 'seri2', 'kg1']));
    expect(s.newBadges, containsAll(['ant1', 'seri2', 'kg1']));
    expect(s.badges.containsKey('ant10'), isFalse);
  });

  test('kendi haftalık plan: kaydetme, sıradaki gün, hedef ve hatırlatıcı senkronu', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80, gun: 3), place: 'salon');
    expect(s.selectProgram(Store.myPlanKey), isFalse); // plan yokken seçilemez
    expect(s.saveMyPlan(List.filled(7, null)), isFalse);
    expect(s.saveMyPlan([PlanDay('Boş', []), null, null, null, null, null, null]), isFalse); // hareketsiz gün sayılmaz

    final plan = List<PlanDay?>.filled(7, null);
    plan[0] = PlanDay('Üst vücut', [PlanEx('dbbench', 3, 10), PlanEx('latpull', 3, 12)]);
    plan[3] = PlanDay('', [PlanEx('goblet', 4, 8)]);
    expect(s.saveMyPlan(plan), isTrue);
    plan[0]!.ad = 'değişti'; // kaydedilen kopya etkilenmemeli
    expect(s.program, Store.myPlanKey);
    expect(s.profile!.gun, 2);
    expect(s.reminders.antDays, [1, 4]);

    final pr = s.currentProgram;
    expect(pr.gun.map((g) => g.ad), ['Üst vücut', 'Perşembe']); // adsız gün, gün adını alır
    expect(s.dayLabel(pr, 0), 'Pzt · Üst vücut');
    // 23 Kasım 2026 Pazartesi
    expect(s.nextIndex(DateTime(2026, 11, 23)), 0);
    expect(s.nextIndex(DateTime(2026, 11, 24)), 1); // Salı -> Perşembe
    expect(s.nextIndex(DateTime(2026, 11, 27)), 0); // Cuma -> Pazartesi
    s.workouts.add(Workout(1, '2026-11-23', 'x', 30, [WItem('goblet', [WSet(10, 8)])]));
    expect(s.nextIndex(DateTime(2026, 11, 23)), 1); // bugün yapıldıysa sıradaki

    s.setRestSec(60);
    s.startWorkout(1);
    expect(s.active!.name, 'Perşembe');
    final it = s.active!.items.single;
    expect(it.t, [4, 8]);
    final before = DateTime.now().millisecondsSinceEpoch;
    s.toggleSet(it, it.sets.first);
    expect(s.restEnd - before, inInclusiveRange(59000, 61000));
    expect(s.finishWorkout(), isNotNull);

    // Profil kaydı haftalık hedefi plandan ezmez
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80, gun: 5));
    expect(s.profile!.gun, 2);

    final again = await Store.load();
    expect(again.program, Store.myPlanKey);
    expect(again.myPlan[0]!.ad, 'Üst vücut');
    expect(again.myPlan[3]!.ex.single.sets, 4);
    expect(again.restSec, 60);

    expect(s.selectProgram('ev'), isTrue);
    expect(s.currentProgram.wd, isNull);
    expect(s.selectProgram(Store.myPlanKey), isTrue);

    // Planı olmayan "benim" seçimi (bozuk/eski yedek) salona döner
    final j = jsonDecode(s.exportJson()) as Map;
    j['myPlan'] = [];
    expect(s.importJson(jsonEncode(j)), isTrue);
    expect(s.program, 'salon');
  });

  test('ara hedefler, ulaşma kutlaması, yeni hedef ve geçmiş', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 90, hedef: 80));
    expect(milestoneValues(90, 80), [86.5, 83.5, 80]); // ~3 kg adımlar, 0,5'e yuvarlı
    expect(milestoneValues(70, 75), [72.5, 75]);
    expect(milestoneValues(70, 70.4), [70.4]);
    expect(s.milestones().map((m) => m.kg), [86.5, 83.5, 80]);
    expect(s.nextMilestone!.kg, 86.5);

    s.addWeight(today(), 86.4);
    expect(s.newMilestones, [86.5]);
    expect(s.milestones().first.hit, today());
    expect(s.nextMilestone!.kg, 83.5);
    expect(s.goalReached, isFalse);

    s.newMilestones.clear();
    s.addWeight(today(), 79.9);
    expect(s.newMilestones, [83.5, 80]);
    expect(s.goalReached, isTrue);

    s.setGoal(76, null);
    expect(s.goalHistory.single.reached, isTrue);
    expect(s.goalHistory.single.hedef, 80);
    expect(s.profile!.kilo, 79.9); // yeni başlangıç bugünkü kilo
    expect(s.goalStart, today());
    expect(s.goalReached, isFalse);

    // yalnızca tarih değişirse geçmişe yazılmaz
    s.setGoal(76, iso(DateTime.now().add(const Duration(days: 70))));
    expect(s.goalHistory.length, 1);

    final again = await Store.load();
    expect(again.goalHistory.single.start, 90);
    expect(again.goalDate, s.goalDate);
  });

  test('tarihli hedef: gereken hız, sağlıksız hız uyarısı, varış tahmini', () async {
    final s = await Store.load();
    final t = DateTime.now(), now = DateTime(t.year, t.month, t.day); // rate() bugüne göre hesaplar
    String d(int n) => iso(DateTime(now.year, now.month, now.day + n));
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 90, hedef: 80));
    s.weights = [WeightEntry(d(-28), 90), WeightEntry(d(-14), 89), WeightEntry(d(0), 88)];
    s.goalStart = d(-28);
    s.goalDate = d(56); // 8 hafta, 8 kg -> haftada 1 kg
    var gp = s.goalPlan(now)!;
    expect(gp.daysLeft, 56);
    expect(gp.needPerWeek, closeTo(1.0, .01));
    expect(gp.unsafe, isTrue); // 88 kg'nin %1'i = 0,88 kg
    s.goalDate = d(140); // 20 hafta -> 0,4 kg
    gp = s.goalPlan(now)!;
    expect(gp.unsafe, isFalse);
    expect(gp.ratePerWeek, closeTo(0.5, .01)); // 4 haftada 2 kg
    expect(gp.eta, d(112)); // kalan 8 kg / haftada 0,5 kg = 16 hafta
    expect(gp.onTrack, isTrue);
    s.goalDate = d(-3);
    expect(s.goalPlan(now)!.passed, isTrue);
    s.goalDate = null;
    expect(s.goalPlan(now), isNull);
  });

  test('koç: tatlısız ve kızartmasız haftayı ödüllendirir, aşırılıkta öneri verir', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 90, hedef: 80));
    final c = s.calc();
    DateTime day(int i) => DateTime.now().subtract(Duration(days: i));
    void eat(int i, String ad, num kcal, {num p = 0}) => s.dailyFor(iso(day(i))).foods.add(FoodEntry('ogle', ad, kcal.toDouble(), p.toDouble(), 1));

    expect(coach(s).map((m) => m.id), contains('yeni')); // kayıt yok

    for (var i = 0; i < 6; i++) {
      eat(i, 'Izgara tavuk göğsü', c.kcal * .6, p: c.protein);
      eat(i, 'Bulgur pilavı', c.kcal * .4);
    }
    var ids = coach(s, max: 20).map((m) => m.id).toList();
    expect(ids, containsAll(['seker', 'kizartma', 'protein', 'kalori']));
    expect(ids.indexOf('seker'), lessThan(ids.indexOf('protein'))); // ödüller önce
    expect(ids, isNot(contains('yeni')));
    expect(coach(s).length, 3);

    for (var i = 0; i < 5; i++) {
      eat(i, 'Baklava', 330);
      eat(i, 'Patates kızartması (orta)', 320);
    }
    ids = coach(s, max: 20).map((m) => m.id).toList();
    expect(ids, containsAll(['seker-cok', 'kizartma-cok']));
    expect(ids, isNot(contains('seker')));

    // yanlış alarm yok
    expect(isSweet('Kola (şekersiz)', 'İçecek'), isFalse);
    expect(isSweet('Bitter çikolata', 'Atıştırmalık'), isFalse);
    expect(isSweet('Sütlü çikolata', 'Atıştırmalık'), isTrue);
    expect(isSweet('Çay (2 şeker)', 'İçecek'), isTrue);
    expect(isFried('Haşlanmış mısır', 'Fast food'), isFalse);
    expect(isFried('Kızarmış tavuk', 'Fast food'), isTrue);
    expect(isFried('Ülker Çokoprens', null), isFalse);
  });

  test('koç: haftalık antrenman tamam ve ara hedef yakın', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 90, hedef: 80, gun: 2));
    final ws = weekStart(today());
    for (final off in [0, 1]) {
      s.workouts.add(Workout(off, ws, 'Test', 30, [WItem('goblet', [WSet(10, 10)])]));
    }
    s.addWeight(today(), 87.2); // 86,5 ara hedefine 0,7 kg
    final ids = coach(s, max: 20).map((m) => m.id).toList();
    expect(ids, containsAll(['hafta', 'ara-hedef']));
  });

  group('amaca göre öneriler', () {
    String ago(int i) {
      final n = DateTime.now();
      return iso(DateTime(n.year, n.month, n.day - i));
    }

    // Her gün aynı kalori; kilo 28 günde eşit adımlarla değişir
    Future<Store> make(double kilo, double hedef, {int kcalDiff = 0, double haftalik = 0}) async {
      SharedPreferences.setMockInitialValues({});
      final s = await Store.load();
      s.saveProfile(Profile(yas: 25, boy: 180, kilo: kilo, hedef: hedef));
      s.weights.clear();
      for (var i = 28; i >= 0; i -= 4) {
        s.weights.add(WeightEntry(ago(i), kilo - haftalik * i / 7));
      }
      final g = s.calc().kcal + kcalDiff;
      for (var i = 1; i <= 6; i++) {
        s.daily[ago(i)] = Daily(su: 1, foods: [FoodEntry('ogle', 'Pilav', g.toDouble(), s.calc().protein.toDouble(), 1)]);
      }
      return s;
    }

    Map<String, String> msgs(Store s, {DateTime? now}) => {for (final m in coach(s, max: 30, now: now)) m.id: m.text};
    // Kilo alana ve koruyana asla söylenmemesi gerekenler
    final kotu = RegExp('küçült|hafif bir gün|Kilo verirken|fazladan yakmak|Aç karnına sanılan');

    test('kilo alan: eksik kalori uyarısı, porsiyon küçült demez', () async {
      final s = await make(68, 76, kcalDiff: -500);
      expect(s.calc().amac, 'al');
      final m = msgs(s);
      expect(m['dun-az'], contains('altındaydın'));
      expect(m.containsKey('dun'), isFalse);
      expect(m['plato'], contains('eklemeyi'));
      expect(m['protein'], contains('kas olmasının'));
      expect(m.values.where(kotu.hasMatch), isEmpty);
      // akşam: eksik kalori en başta
      s.daily[today()] = Daily(foods: [FoodEntry('ogle', 'Pilav', 1200, 50, 1)]);
      final n = DateTime.now();
      expect(coach(s, now: DateTime(n.year, n.month, n.day, 19)).first.id, 'aksam-az');
      expect(coach(s, now: DateTime(n.year, n.month, n.day, 11)).first.id, isNot('aksam-az'));
    });

    test('kilo alan: hız uygunsa tebrik, hızlıysa ve tersine gidiyorsa öneri', () async {
      expect(msgs(await make(68, 76, haftalik: .3))['hiz'], contains('kas kazanmak'));
      expect(msgs(await make(68, 76, haftalik: .8))['hiz-cok'], contains('hızlı'));
      expect(msgs(await make(68, 76, haftalik: -.4))['ters'], contains('artırmayı'));
      // biraz fazla yemek sorun değil, çok fazlası uyarılır
      final az = await make(68, 76, kcalDiff: 300);
      expect(msgs(az).containsKey('dun'), isFalse);
      final cok = await make(68, 76);
      cok.daily[ago(1)]!.foods.add(FoodEntry('aksam', 'Pizza', cok.calc().kcal * .5, 10, 1));
      expect(msgs(cok)['dun'], contains('hedefinde kalman'));
      expect(msgs(cok).values.where(kotu.hasMatch), isEmpty);
    });

    test('kilo verenin önerileri aynı kaldı', () async {
      final s = await make(90, 78, kcalDiff: 700);
      final m = msgs(s);
      expect(m['dun'], contains('hafif bir gün'));
      expect(m['plato'], contains('küçültmek'));
      expect(m['protein'], contains('Kilo verirken'));
      expect(m.keys, isNot(containsAll(['dun-az', 'ters'])));
      expect(msgs(await make(90, 78, haftalik: -.5))['hiz'], contains('verdin'));
    });

    test('haftalık rapor amaca göre', () async {
      String rapor(Store s) => buildReport(s, weekStart(ago(7))).tips.map((t) => t.text).join('\n');
      Future<Store> hafta(double hedef, double onceki, double bu, {int kcalDiff = 0}) async {
        final s = await make(70, hedef);
        s.weights.clear();
        final w0 = parseIso(weekStart(ago(7)));
        s.weights.add(WeightEntry(iso(w0.subtract(const Duration(days: 5))), onceki));
        s.weights.add(WeightEntry(iso(w0.add(const Duration(days: 2))), bu));
        for (var i = 0; i < 7; i++) {
          s.daily[iso(w0.add(Duration(days: i)))] = Daily(foods: [FoodEntry('ogle', 'Pilav', (s.calc().kcal + kcalDiff).toDouble(), 120, 1)]);
        }
        return s;
      }

      expect(rapor(await hafta(78, 70, 70.3)), contains('Kas kazanmak için uygun'));
      expect(rapor(await hafta(78, 70, 70.8)), contains('biraz hızlı'));
      expect(rapor(await hafta(78, 70, 69.6)), contains('azaldı. Günlük kaloriyi 200-300 artır'));
      expect(rapor(await hafta(78, 70, 70.3, kcalDiff: -400)), contains('altında. Kilo almak için'));
      expect(rapor(await hafta(70, 70, 70.1)), contains('Kilon sabit kaldı'));
      expect(rapor(await hafta(62, 70, 69.5)), contains('Sağlıklı bir hızdasın'));
    });

    test('renk eşiği, ipuçları ve widget', () async {
      final al = await make(68, 76), ver = await make(90, 78);
      expect(al.calc().overLimit, 1.25);
      expect(ver.calc().overLimit, 1.1);
      expect(widgetData(al)['w_amac'], 'al');
      expect(tipsFor('al').any((t) => t.contains('kayıp sağlıklı')), isFalse);
      expect(tipsFor('ver').any((t) => t.contains('kayıp sağlıklı')), isTrue);
    });

    testWidgets('Beslenme: kilo alan için "daha ye", aşınca kırmızı değil', (tester) async {
      final s = await make(68, 76);
      s.introSeen = true;
      s.lastVersion = appVersion;
      s.tipsSeen.add('beslenme');
      s.setTab(2);
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      expect(find.text('kcal daha ye'), findsOneWidget);
      s.addFood(today(), FoodEntry('ogle', 'Pilav', s.calc().kcal * 1.15, 100, 1));
      await tester.pumpAndSettle();
      expect(find.text('hedefin üstü'), findsOneWidget);
      expect(find.text('kcal fazla'), findsNothing);
    });
  });

  test('kardiyo: kalori tahmini, günün hedefine eklenmesi, haftalık dakika, koç ve rozet', () async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 80, hedef: 75));
    final base = s.calc().kcal;
    expect(cardioKcal('yuruyus', 60, 80), 200); // (3,5 - 1) × 80 kg × 1 saat
    expect(s.kcalGoal(), base);

    s.addCardio(today(), 'yuruyus', 60);
    expect(s.burned(today()), 200);
    expect(s.kcalGoal(), base + 100); // yarısı eklenir
    expect(s.kcalGoal(iso(DateTime.now().subtract(const Duration(days: 1)))), base);
    expect(s.lastActiveDay, today());

    s.addCardio(today(), 'kosu', 100, km: 15);
    expect(s.cardioMinutes(), 160);
    expect(coach(s, max: 20).map((m) => m.id), contains('kardiyo'));
    expect(s.badges.keys, containsAll(['kardiyo1', 'kardiyo150']));
    expect(buildReport(s, weekStart(today())).cardioMin, 160);

    final restored = await Store.load();
    expect(restored.cardio.length, 2);
    expect(restored.cardio.last.km, 15);
    s.removeCardio(s.cardio.first.id);
    expect(s.cardio.length, 1);
    expect(Store.load().then((r) => r.cardio.length), completion(1));
  });

  test('ana ekran widget verisi: kalori hedefi, su, sıradaki antrenman', () async {
    final s = await Store.load();
    expect(widgetData(s), {'w_ok': '0'});
    s.saveProfile(Profile(yas: 30, boy: 180, kilo: 80, hedef: 75, gun: 3));
    // Pzt / Çar / Cum kendi plan
    s.saveMyPlan([
      for (var i = 0; i < 7; i++) i.isEven && i < 6 ? PlanDay('Gün ${i + 1}', [PlanEx('goblet', 3, 10)]) : null,
    ]);
    final mon = DateTime(2026, 11, 23, 9); // Pazartesi
    s.addCardio(iso(mon), 'yuruyus', 60);
    s.dailyFor(iso(mon)).su = 4;
    final d = widgetData(s, mon);
    expect(d['w_date'], '2026-11-23');
    expect(d['w_goal'], '${s.calc().kcal + 100}');
    expect(d['w_base'], '${s.calc().kcal}');
    expect(d['w_su'], '4');
    expect(d['w_next'], 'Bugün: Gün 1');
    expect([for (var k = 1; k <= 7; k++) d.containsKey('w_next_$k')], everyElement(isTrue));
    expect(d['w_next_2'], 'Bugün dinlenme · Sıradaki: Çar · Gün 3');
    s.workouts.add(Workout(1, iso(mon), 'Gün 1', 30, [WItem('goblet', [WSet(10, 10)])]));
    expect(widgetData(s, mon)['w_next'], 'Bugünkü antrenman tamam ✓');
    expect(widgetData(s, mon)['w_next_1'], 'Bugün: Gün 1'); // gelecek pazartesi
  });

  group('veri güvenliği', () {
    Future<String> sample() async {
      final s = await Store.load();
      s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62));
      s.addWeight('2026-11-01', 69.4);
      s.addFood('2026-11-01', FoodEntry('ogle', 'Ayran', 75, 4, 1));
      return (await SharedPreferences.getInstance()).getString('fittakip_v1')!;
    }

    test('tek bozuk kayıt diğerlerini düşürmez, ham veri saklanır', () async {
      final j = jsonDecode(await sample()) as Map;
      final n = (j['weights'] as List).length;
      (j['weights'] as List).addAll(['çöp', {'d': 'yanlış', 'kg': 70}, {'d': '2026-02-31', 'kg': 70}]);
      (j['workouts'] as List).add({'id': 1, 'd': '2026-11-02', 'name': 'x', 'dur': 5, 'items': 'bozuk'});
      ((j['daily'] as Map)['2026-11-01']['foods'] as List).add(42);
      (j['daily'] as Map)['dün'] = {'su': 3};
      j['templates'] = 'bozuk';
      final raw = jsonEncode(j);
      SharedPreferences.setMockInitialValues({'fittakip_v1': raw});
      final s = await Store.load();
      expect(s.profile!.boy, 165);
      expect(s.weights.length, n);
      expect(s.workouts, isEmpty);
      expect(s.daily['2026-11-01']!.foods.single.ad, 'Ayran');
      expect(s.loadIssue!.skipped, 7);
      expect(s.damagedCopy, raw);
      // temizlenip kaydedildikten sonra uyarı tekrar çıkmaz, kopya durur
      s.update(() {});
      final s2 = await Store.load();
      expect(s2.loadIssue, isNull);
      expect(s2.damagedCopy, raw);
      s2.reset();
      expect(s2.damagedCopy, isNull);
    });

    test('hiç okunamayan veride son sağlam kopyaya döner', () async {
      final raw = await sample();
      await Store.load(); // sağlam açılış: günlük kopya alınır
      final p = await SharedPreferences.getInstance();
      expect(p.getString('fittakip_v1_kopya'), raw);
      await p.setString('fittakip_v1', raw.substring(0, raw.length ~/ 2));
      final s = await Store.load();
      expect(s.loadIssue!.restoredFrom, today());
      expect(s.weights.any((w) => w.d == '2026-11-01'), isTrue);
      expect(s.damagedCopy, isNotNull);
    });

    test('kopya da yoksa boş başlar ama veri silinmez', () async {
      SharedPreferences.setMockInitialValues({'fittakip_v1': '{bozuk'});
      final s = await Store.load();
      expect(s.profile, isNull);
      expect(s.loadIssue!.lost, isTrue);
      s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62));
      expect(s.damagedCopy, '{bozuk');
    });

    test('geçersiz yedek mevcut veriye dokunmaz', () async {
      await sample();
      final s = await Store.load();
      final before = s.exportJson();
      expect(s.importJson('{"profile":{},"weights":[],"workouts":[]}'), isFalse);
      expect(s.exportJson(), before);
    });

    test('yedeği ertelemek yedek alınmış saymaz', () async {
      final s = await Store.load();
      s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62));
      s.addWeight(iso(DateTime.now().subtract(const Duration(days: 5))), 70);
      expect(s.backupDue, isTrue);
      s.snoozeBackup();
      expect(s.backupDue, isFalse);
      expect(s.lastBackup, isNull);
    });

    test('silmeler geri alınır', () async {
      await sample();
      final s = await Store.load();
      s.addFood('2026-11-01', FoodEntry('ogle', 'Pilav', 200, 6, 1));
      final foods = s.daily['2026-11-01']!.foods;
      final undoFood = s.removeFood('2026-11-01', foods.first);
      expect(foods.single.ad, 'Pilav');
      undoFood();
      expect(foods.map((f) => f.ad), ['Ayran', 'Pilav']); // sırası da aynı

      final undoKg = s.removeWeight('2026-11-01');
      expect(s.weights.any((w) => w.d == '2026-11-01'), isFalse);
      undoKg();
      expect(s.weights.first.kg, 69.4);

      s.addMeasure({measureFields.first.$1: 90});
      final undoM = s.removeMeasure(today());
      expect(s.measures, isEmpty);
      undoM();
      expect(s.measures.single.d, today());

      s.startWorkout(0);
      final it = s.active!.items.first;
      s.toggleSet(it, it.sets.first);
      final undoEx = s.removeExercise(it);
      expect(s.active!.items.contains(it), isFalse);
      undoEx();
      expect(s.active!.items.first, it);
      expect(it.sets.first.done, isTrue);
      final undoSet = s.removeLastSet(it);
      final len = it.sets.length;
      undoSet();
      expect(it.sets.length, len + 1);
      // antrenman iptal edildiyse geri alma hiçbir şeyi bozmaz
      final late = s.removeExercise(it);
      s.cancelWorkout();
      late();
      expect(s.active, isNull);
    });
  });

  testWidgets('bozuk veri: uyarı bir kez çıkar, kurtarma kopyası Profilde durur', (tester) async {
    final j = jsonDecode(demoJson()) as Map;
    (j['weights'] as List).add('bozuk');
    SharedPreferences.setMockInitialValues({'fittakip_v1': jsonEncode(j)});
    final s = await Store.load();
    await tester.pumpWidget(FitApp(store: s));
    await tester.pumpAndSettle();
    expect(find.text('Kayıtlarında bir sorun vardı'), findsOneWidget);
    expect(find.textContaining('1 kayıt bozuk'), findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    s.setTab(1);
    await tester.pumpAndSettle();
    expect(find.text('Kayıtlarında bir sorun vardı'), findsNothing);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Kurtarma dosyasını paylaş'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Kurtarma dosyasını paylaş'), findsOneWidget);
  });

  group('güncelleme uyarısı', () {
    int? code;
    setUp(() {
      Updater.reset();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(Updater.channel, (_) async => code);
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(Updater.channel, null));

    Future<Store> ready() async {
      final s = await Store.load();
      s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62), place: 'salon');
      s.introSeen = true;
      s.lastVersion = appVersion;
      s.tipsSeen.add('ozet');
      return s;
    }

    testWidgets('yeni sürüm: pencere bir kez, kart kalıcı; 3 gün sonra tekrar sorar', (tester) async {
      code = 7;
      final s = await ready();
      await tester.pumpWidget(FitApp(store: s));
      await Updater.refresh(s);
      await tester.pumpAndSettle();
      expect(find.text('Yeni güncelleme geldi'), findsNWidgets(2)); // pencere + kart
      await tester.tap(find.text('Daha sonra'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni güncelleme geldi'), findsOneWidget); // kart
      expect(s.askUpdate, isFalse);
      s.updateAskedDay = iso(DateTime.now().subtract(const Duration(days: 3)));
      expect(s.askUpdate, isTrue);
      s.startWorkout(0);
      expect(s.askUpdate, isFalse); // antrenmanı bölme
      s.cancelWorkout();
      s.markUpdateAsked();
      s.setUpdate(const UpdateInfo('8'));
      expect(s.askUpdate, isTrue); // daha yeni sürüm
      await tester.pumpAndSettle();
      // güncel sürümde kart kalkar
      code = 0;
      Updater.reset();
      await Updater.refresh(s);
      expect(s.pendingUpdate, isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('güncelse ya da denetlenemezse hiçbir şey çıkmaz; Profilden elle denetlenir', (tester) async {
      code = -1; // mağazadan kurulmamış
      final s = await ready();
      await tester.pumpWidget(FitApp(store: s));
      await Updater.refresh(s);
      await tester.pumpAndSettle();
      expect(find.text('Yeni güncelleme geldi'), findsNothing);
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      final b = find.text('Güncellemeleri denetle');
      await tester.scrollUntilVisible(b, 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(b);
      await tester.pumpAndSettle();
      await tester.tap(b);
      await tester.pumpAndSettle();
      expect(find.text('Güncelleme denetlenemedi.'), findsOneWidget);
      expect(find.text('Play Store'), findsOneWidget);
      code = 0;
      await tester.tap(b);
      await tester.pumpAndSettle();
      expect(find.textContaining('FitRota güncel'), findsOneWidget);
    });

    test('App Store: yalnızca daha yeni sürüm bildirilir', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      MockClient store(String body) => MockClient((r) async {
            expect(r.url.queryParameters['bundleId'], 'com.semihkaytaz.fittakip');
            return http.Response(body, 200);
          });
      expect((await Updater.check(client: store('{"results":[{"version":"99.0.0","trackViewUrl":"https://apps.apple.com/x"}]}')))!.url, 'https://apps.apple.com/x');
      expect(await Updater.check(client: store('{"results":[{"version":"$appVersion","trackViewUrl":"x"}]}')), isNull);
      expect(await Updater.check(client: store('{"results":[]}')), isNull);
      await expectLater(Updater.check(client: store('bozuk')), throwsA(isA<UpdateException>()));
      expect(compareVersions('1.10.0', '1.9.9'), greaterThan(0));
    });
  });

  testWidgets('dinlenme şeridi her sekmede görünür, süre dolunca kapanır', (tester) async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62), place: 'salon');
    s.introSeen = true;
    s.lastVersion = appVersion;
    s.startWorkout(0);
    var done = 0;
    RestTimer.attach(s);
    RestTimer.onDone = () => done++;
    addTearDown(RestTimer.detach);
    await tester.pumpWidget(FitApp(store: s));
    s.setRestEnd(DateTime.now().millisecondsSinceEpoch + 60000);
    await tester.pump();
    expect(find.textContaining('Dinlenme: '), findsOneWidget);
    s.setTab(2);
    await tester.pump();
    expect(find.textContaining('Dinlenme: '), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pump();
    expect(find.textContaining('Dinlenme: '), findsNothing);
    expect(done, 0);
    s.setRestEnd(DateTime.now().millisecondsSinceEpoch + 2000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(done, 1);
    expect(s.restEnd, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tarih seçici Türkçe; yemek silme geri alınabilir', (tester) async {
    final s = await Store.load();
    s.saveProfile(Profile(yas: 30, boy: 165, kilo: 70, hedef: 62));
    s.introSeen = true;
    s.lastVersion = appVersion;
    s.tipsSeen.addAll(['ozet', 'beslenme', 'vucut']);
    s.setTab(3);
    await tester.pumpWidget(FitApp(store: s));
    s.addWeight(today(), 70);
    await tester.pump();
    await tester.tap(find.text('Bugün'));
    await tester.pumpAndSettle();
    expect(find.text('İptal'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    s.addFood(today(), FoodEntry('kahvalti', 'Simit', 300, 9, 1));
    s.setTab(2);
    await tester.pumpAndSettle();
    final x = find.byTooltip('Simit kaydını sil');
    await tester.ensureVisible(x);
    await tester.pumpAndSettle();
    await tester.tap(x);
    await tester.pumpAndSettle();
    expect(s.daily[today()]!.foods, isEmpty);
    await tester.tap(find.text('Geri al'));
    await tester.pumpAndSettle();
    expect(s.daily[today()]!.foods.single.ad, 'Simit');
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('sekmeler $scale kat yazıda ve dar ekranda taşmaz', (tester) async {
      await tester.runAsync(loadFonts); // test yazı tipinin harfleri gerçeğinden çok geniş
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({'fittakip_v1': demoJson()});
      final s = await Store.load();
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      for (var t = 0; t < 5; t++) {
        s.setTab(t);
        await tester.pumpAndSettle();
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(tester.takeException(), isNull, reason: 'sekme $t');
      }
      s.startWorkout(0);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: 'antrenman');
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('yenilikler: yalnızca son görülen sürümden sonrakiler', () {
    expect(changesSince(appVersion), isEmpty);
    expect(changesSince(changelog[1].$1).map((c) => c.$1), [appVersion]);
    expect(changesSince('1.0.0').length, changelog.length - 1);
    expect(changesSince(null).length, 1);
    expect(changelog.first.$1, appVersion); // listeye yeni sürüm eklenmeyi unutma
  });

  test('hazır programdan plan kopyalama', () {
    final p3 = planFromProgram('salon', 3);
    expect([for (var i = 0; i < 7; i++) if (p3[i] != null) i], [0, 2, 4]);
    expect(p3.whereType<PlanDay>().map((d) => d.ad), ['Salon Gün A', 'Salon Gün B', 'Salon Gün A']);
    p3[0]!.ex.first.sets = 9;
    expect(programs['salon']!.gun[0].ex.first.sets, 3); // kopyadır
    expect(planFromProgram('ev', 5).whereType<PlanDay>().length, 5);
  });

  testWidgets('ilk açılışta profil formu, tanıtım, ipuçları, sonra sekmeler', (tester) async {
    final s = await Store.load();
    await tester.pumpWidget(FitApp(store: s));
    expect(find.text('Hoş geldin! Önce seni tanıyalım'), findsOneWidget);
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80));
    await tester.pumpAndSettle();
    expect(find.text('FitRota\'ya hoş geldin'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('İleri'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();
    expect(s.introSeen, isTrue);
    expect(s.lastVersion, appVersion); // yeni kullanıcıya "Yenilikler" çıkmaz
    expect(find.text('kcal kaldı'), findsOneWidget);
    expect(find.text('İpucu'), findsOneWidget);
    await tester.tap(find.byTooltip('Anladım'));
    await tester.pumpAndSettle();
    expect(find.text('İpucu'), findsNothing);
    expect(s.tipsSeen, {'ozet'});
    for (final t in ['Antrenman', 'Beslenme', 'Vücut', 'İlerleme']) {
      await tester.tap(find.widgetWithText(NavigationDestination, t));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('İpucu'), findsOneWidget);
    }
  });

  testWidgets('güncellemeden sonra Yenilikler bir kez çıkar; hedef ekranı açılır', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80));
    s.introSeen = true;
    s.lastVersion = changelog[1].$1; // bir önceki sürüm
    s.tipsSeen = {'ozet'};
    await tester.pumpWidget(FitApp(store: s));
    await tester.pumpAndSettle();
    expect(find.text('Yenilikler · $appVersion'), findsOneWidget);
    await tester.tap(find.text('Harika'));
    await tester.pumpAndSettle();
    expect(s.lastVersion, appVersion);
    s.setTab(0);
    await tester.pumpAndSettle();
    expect(find.text('Yenilikler · $appVersion'), findsNothing);
    await tester.scrollUntilVisible(find.text('Hedefe ilerleme'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Koçun'), findsOneWidget);
    await tester.ensureVisible(find.text('Hedefe ilerleme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hedefe ilerleme'));
    await tester.pumpAndSettle();
    expect(find.text('Hedefim'), findsOneWidget);
    expect(find.text('Ara hedefler'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('1.3.0', () {
    Future<Store> ready({String odak = ''}) async {
      final s = await Store.load();
      s.saveProfile(Profile(yas: 25, boy: 178, kilo: 80, hedef: 75), place: 'salon');
      s.introSeen = true;
      s.lastVersion = appVersion;
      s.tipsSeen.addAll(['ozet', 'antrenman', 'beslenme', 'vucut', 'ilerleme', 'hedefsec', 'izin_dinlenme']);
      return s;
    }

    void tall(WidgetTester t, {Size size = const Size(1080, 2400), double ratio = 2.6}) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = ratio;
      addTearDown(t.view.reset);
    }

    test('hazır programlardaki tüm hareketler var; önerilen program hedefe ve seviyeye uyar', () {
      for (final pr in programs.values) {
        expect(pr.haftada, inInclusiveRange(2, 6));
        for (final g in pr.gun) {
          for (final e in g.ex) {
            expect(exById.containsKey(e.id), isTrue, reason: '${pr.ad} ${e.id}');
          }
        }
      }
      for (final o in odaklar.keys) {
        for (var i = 0; i < 3; i++) {
          expect(programs.containsKey(recommendProgram(o, i)), isTrue);
        }
      }
      expect(recommendProgram('guc', 0), 'salon'); // yeni başlayan bara hemen geçmez
      expect(recommendProgram('guc', 1), 'guc');
      expect(recommendProgram('al', 2), 'itcek');
      expect(recommendProgram('al', 2, evde: true), 'ev');
      expect(recommendProgram('kon', 0), 'devre');
      expect(defaultDays(4), [1, 2, 4, 5]);
    });

    test('hedef seçimi: kilo, program, gün ve protein; eski kullanıcı etkilenmez', () async {
      final s = await ready();
      expect(s.calc().protein, 128); // 80 × 1,6: odak seçilmediyse eskisi gibi
      s.chooseGoal('al', 1, hedefKg: 84, programKey: 'ustalt');
      expect(s.profile!.hedef, 84);
      expect(s.calc().amac, 'al');
      expect(s.calc().protein, 144); // 80 × 1,8
      expect(s.program, 'ustalt');
      expect(s.profile!.gun, 4);
      expect(s.reminders.antDays, [1, 2, 4, 5]);
      s.chooseGoal('guc', 1, hedefKg: 80, programKey: 'guc');
      expect(s.calc().amac, 'koru');
      final koru = s.calc().kcal;
      s.profile!.odak = 'koru';
      expect(koru - s.calc().kcal, 100);
      s.profile!.odak = 'guc';
      final r = await Store.load();
      expect(r.profile!.odak, 'guc');
      expect(r.profile!.seviye, 1);
      // hedef seçimi profil düzenlenince kaybolmaz
      final k = s.exportJson();
      s.reset();
      expect(s.importJson(k), isTrue);
      expect(s.profile!.odak, 'guc');
    });

    test('toparlanma puanı, kaydı ve hafif antrenman', () async {
      expect(const Recovery('2026-11-25', 8, 0, 2).durum, Readiness.hazir);
      expect(const Recovery('2026-11-25', 6, 1, 1).durum, Readiness.hafif);
      expect(const Recovery('2026-11-25', 4, 2, 0).durum, Readiness.dinlen);
      final s = await ready();
      s.setRecovery(Recovery(today(), 6.5, 1, 1));
      expect((await Store.load()).recovery[today()]!.uyku, 6.5);
      s.workouts.add(Workout(1, '2026-11-01', 'x', 30, [WItem('goblet', [WSet(20, 10), WSet(20, 10), WSet(20, 10)])]));
      s.startWorkout(0, light: true);
      final it = s.active!.items.first;
      expect(it.sets.length, programs['salon']!.gun.first.ex.first.sets - 1);
      expect(it.sets.first.kg, '18');
      expect(s.suggestKg(it), isNull); // hafif günde ağırlık artırma önerilmez
      expect((await Store.load()).active!.light, isTrue);
      s.cancelWorkout();
      s.startWorkout(0);
      expect(s.active!.items.first.sets.first.kg, '20');
      expect(s.suggestKg(s.active!.items.first), 22.5);
      expect(s.bestKg('goblet'), 20);
    });

    test('toplu kaydetme: gecikmeli yazılır, flush ile hemen; yazılan veri eksiksiz', () async {
      final s = await ready();
      final p = await SharedPreferences.getInstance();
      for (final d in ['2026-11-01', '2026-11-02']) {
        s.addFood(d, FoodEntry('ogle', 'Pilav "özel"', 200, 5, 1));
      }
      s.startWorkout(0);
      s.toggleSet(s.active!.items.first, s.active!.items.first.sets.first);
      s.finishWorkout();
      expect(jsonDecode(p.getString('fittakip_v1')!), jsonDecode(jsonEncode(s.toJson())));
      // eski güne sonradan eklenen yemek de yazılır (saklanan metin bayatlamaz)
      s.addFood('2026-11-01', FoodEntry('ogle', 'Ayran', 75, 4, 1));
      final undo = s.removeFood('2026-11-02', s.daily['2026-11-02']!.foods.first);
      expect(jsonDecode(p.getString('fittakip_v1')!), jsonDecode(jsonEncode(s.toJson())));
      undo();
      expect(jsonDecode(p.getString('fittakip_v1')!), jsonDecode(jsonEncode(s.toJson())));

      Store.saveDelay = const Duration(milliseconds: 50);
      try {
        final before = p.getString('fittakip_v1');
        s.update(() => s.todayDaily.su++);
        expect(p.getString('fittakip_v1'), before);
        await Future<void>.delayed(const Duration(milliseconds: 90));
        expect(jsonDecode(p.getString('fittakip_v1')!)['daily'][today()]['su'], 1);
        s.update(() => s.todayDaily.su++);
        await s.flush();
        expect(jsonDecode(p.getString('fittakip_v1')!)['daily'][today()]['su'], 2);
      } finally {
        Store.saveDelay = Duration.zero;
      }
    });

    testWidgets('antrenman modu: setler, dinlenme, rekor, bitiş', (tester) async {
      await tester.runAsync(loadFonts);
      tall(tester);
      final s = await ready();
      s.program = 'salon';
      s.workouts.add(Workout(1, '2026-11-01', 'x', 30, [WItem('goblet', [WSet(20, 10), WSet(20, 10), WSet(20, 10)])]));
      s.setTab(1);
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Gün A başlat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gün A başlat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(FocusScreen), findsOneWidget);
      expect(find.text('Goblet Squat'), findsWidgets);
      expect(find.textContaining('bugün 22,5 kg dene'), findsOneWidget);
      await tester.tap(find.text('Uygula'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(s.active!.items.first.sets.map((x) => x.kg), everyElement('22,5')); // kalan setlere de
      await tester.tap(find.byTooltip('Tekrarı artır'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('1. seti tamamla'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(s.active!.items.first.sets.first.done, isTrue);
      expect(s.active!.items.first.sets.first.reps, '11');
      expect(find.text('Yeni rekor'), findsOneWidget);
      expect(find.text('Dinlen, nefeslen'), findsOneWidget);
      expect(find.textContaining('Goblet Squat, 2. set'), findsOneWidget);
      final end = s.restEnd;
      await tester.tap(find.text('+30 sn'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(s.restEnd, end + 30000);
      await tester.tap(find.text('Geç'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('2. seti tamamla'), findsOneWidget);
      // tüm setleri bitir
      for (var n = 0; n < 40 && s.active!.items.any((i) => i.sets.any((x) => !x.done)); n++) {
        await tester.tap(find.textContaining('seti tamamla'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        if (find.text('Geç').evaluate().isNotEmpty) {
          await tester.tap(find.text('Geç'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
        }
      }
      expect(find.text('Tüm setler tamam'), findsOneWidget);
      expect(s.restEnd, 0);
      await tester.tap(find.text('Antrenmanı bitir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('Antrenman tamam'), findsOneWidget);
      expect(s.workouts.length, 2);
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text('Özete dön'));
      await tester.pumpAndSettle();
      expect(find.byType(FocusScreen), findsNothing);
      expect(s.tab, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('antrenman modu küçültülünce sürer, listeden geri açılır', (tester) async {
      tall(tester);
      final s = await ready();
      s.setTab(1);
      s.startWorkout(0);
      await tester.pumpWidget(FitApp(store: s));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Antrenman modu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(FocusScreen), findsOneWidget);
      await tester.tap(find.text('Bitir'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Önce en az bir seti tamamla'), findsOneWidget);
      await tester.tap(find.byTooltip('Küçült (antrenman sürer)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(FocusScreen), findsNothing);
      expect(s.active, isNotNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('hızlı ekle: su ve son yenen, geri alınabilir', (tester) async {
      await tester.runAsync(loadFonts);
      tall(tester);
      final s = await ready();
      s.addFood('2026-11-01', FoodEntry('ogle', 'Ayran', 75, 4, 1));
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hızlı ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bir bardak'));
      await tester.pumpAndSettle();
      expect(s.daily[today()]!.su, 1);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(s.daily[today()]!.su, 0);
      await tester.tap(find.byTooltip('Hızlı ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Son yediğin'));
      await tester.pumpAndSettle();
      expect(s.daily[today()]!.foods.single.ad, 'Ayran');
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(s.daily[today()]!.foods, isEmpty);
      for (final (item, beklenen) in [('Yemek', 'Yemek ara'), ('Kardiyo / yürüyüş', 'Kardiyo / yürüyüş ekle'), ('Tartı', 'Bugünkü kilon')]) {
        await tester.tap(find.byTooltip('Hızlı ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(item).last);
        await tester.pumpAndSettle();
        expect(find.textContaining(RegExp(beklenen, caseSensitive: false)), findsWidgets, reason: item);
        await tester.tapAt(const Offset(200, 10));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('hedef seçimi ve toparlanma ekranları çalışır', (tester) async {
      await tester.runAsync(loadFonts);
      tall(tester);
      final s = await ready();
      s.tipsSeen.remove('hedefsec');
      s.workouts.add(Workout(1, '2026-11-01', 'x', 30, [WItem('goblet', [WSet(20, 10)])]));
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Hedefin ne?'), 200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('Hedefin ne?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hedefin ne?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kilo al, kas kazan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orta'));
      await tester.pumpAndSettle();
      expect(find.text('haftada +0,25 kg'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Planımı hazırla'), 200, scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.text('Planımı hazırla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Planımı hazırla'));
      await tester.pumpAndSettle();
      expect(s.profile!.odak, 'al');
      expect(s.profile!.hedef, 84);
      expect(s.program, 'ustalt');
      expect(find.text('Hedefin ne?'), findsNothing); // bir kez sorulur

      openRecovery(tester.element(find.byType(Scaffold).first));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Çok'));
      await tester.tap(find.text('Düşük'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Biraz hafiflet'), 100, scrollable: find.byType(Scrollable).last);
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byTooltip('Uykuyu azalt'));
      }
      await tester.pumpAndSettle();
      expect(find.text('Dinlen'), findsOneWidget);
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(s.recovery[today()]!.durum, Readiness.dinlen);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kilo grafiği: dokununca gün, aralık seçimi', (tester) async {
      tall(tester);
      SharedPreferences.setMockInitialValues({'fittakip_v1': demoJson()});
      final s = await Store.load();
      s.lastVersion = appVersion;
      s.setTab(3);
      await tester.pumpWidget(FitApp(store: s));
      await tester.pumpAndSettle();
      expect(find.text('Bugün'), findsWidgets);
      final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter.runtimeType.toString() == '_WeightPainter');
      final r = tester.getRect(chart);
      final g = await tester.startGesture(Offset(r.left + 5, r.center.dy));
      await g.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(find.text('Dokunup kaydır'), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tümü'));
      await tester.pumpAndSettle();
      expect(find.text(fd(s.weights.first.d)), findsWidgets);
      expect(find.textContaining('Bu gidişle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('günün bölümleri', () {
      expect(dayPart(DateTime(2026, 11, 25, 7)), DayPart.sabah);
      expect(dayPart(DateTime(2026, 11, 25, 13)), DayPart.gun);
      expect(dayPart(DateTime(2026, 11, 25, 21)), DayPart.aksam);
      expect(dayPart(DateTime(2026, 11, 25, 2)), DayPart.aksam);
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('yeni ekranlar $scale kat yazıda ve dar ekranda taşmaz', (tester) async {
        await tester.runAsync(loadFonts);
        tall(tester, size: const Size(320, 640), ratio: 1);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        SharedPreferences.setMockInitialValues({'fittakip_v1': demoJson()});
        final s = await Store.load();
        s.lastVersion = appVersion;
        s.tipsSeen.add('izin_dinlenme');
        await tester.pumpWidget(FitApp(store: s));
        await tester.pumpAndSettle();
        final ctx = tester.element(find.byType(Scaffold).first);
        Future<void> look(String ad) async {
          await tester.pump(const Duration(milliseconds: 900));
          expect(tester.takeException(), isNull, reason: ad);
          for (var i = 0; i < 8; i++) {
            final f = find.byType(Scrollable).last;
            if (f.evaluate().isNotEmpty) await tester.drag(f, const Offset(0, -300), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 200));
          }
          expect(tester.takeException(), isNull, reason: '$ad (kaydırınca)');
        }

        void pop() => Navigator.of(ctx).pop();
        openGoalPicker(ctx);
        await look('hedef seçimi');
        pop();
        await tester.pump(const Duration(milliseconds: 600));
        openRecovery(ctx);
        await look('toparlanma');
        pop();
        await tester.pump(const Duration(milliseconds: 600));
        showWeighSheet(ctx);
        await look('tartı');
        pop();
        await tester.pump(const Duration(milliseconds: 600));
        showQuickAdd(ctx);
        await look('hızlı ekle');
        pop();
        await tester.pump(const Duration(milliseconds: 600));
        startAndFocus(ctx, 0);
        await look('antrenman modu');
        s.toggleSet(s.active!.items.first, s.active!.items.first.sets.first);
        await look('dinlenme');
        s.setRestEnd(0);
        for (final i in s.active!.items) {
          for (final x in i.sets) {
            if (!x.done) s.toggleSet(i, x);
          }
        }
        s.setRestEnd(0);
        await look('tüm setler tamam');
        await tester.ensureVisible(find.text('Antrenmanı bitir'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Antrenmanı bitir'));
        await look('bitiş');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  });

  testWidgets('Planım: hazır programdan doldurulmuş düzenleyici, kaydet', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final s = await Store.load();
    s.saveProfile(Profile(yas: 25, boy: 178, kilo: 92, hedef: 80, gun: 3), place: 'ev');
    s.introSeen = true;
    s.lastVersion = appVersion;
    s.setTab(1);
    await tester.pumpWidget(FitApp(store: s));
    await tester.tap(find.text('Planım'));
    await tester.pumpAndSettle();
    expect(find.text('Benim planım'), findsOneWidget);
    expect(find.text('Ev Gün A · 5 hareket'), findsWidgets); // ev programıyla dolu, günler kapalı özetle açıldı
    // Pazartesiyi aç, ilk hareketin setini artır
    await tester.tap(find.text('Pazartesi'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Ev Gün A'), findsOneWidget);
    await tester.tap(find.byTooltip('Artır').first);
    await tester.pump();
    expect(find.text('4 set'), findsOneWidget);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(s.program, Store.myPlanKey);
    expect(s.reminders.antDays, [1, 3, 5]);
    expect(s.myPlan[0]!.ex.first.sets, 4);
    expect(find.textContaining('Benim planım (haftada 3 gün)'), findsOneWidget);
  });
}

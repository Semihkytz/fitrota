import 'dart:convert';

import 'kardiyo.dart';
import 'util.dart';
import 'yenilikler.dart';

/// Yalnızca mağaza ekran görüntüleri için:
/// `flutter build apk --dart-define=FITTAKIP_DEMO=true`
/// Normal derlemelerde false'tur ve hiçbir etkisi yoktur.
const demoMode = bool.fromEnvironment('FITTAKIP_DEMO');

/// Kurgusal bir kullanıcının ~6 haftalık kaydı (gerçek kişi verisi değildir).
String demoJson() {
  final now = DateTime.now();
  String ago(int n) => iso(DateTime(now.year, now.month, now.day - n));

  final weights = [
    for (var i = 42; i >= 0; i -= 3) {'d': ago(i), 'kg': double.parse((88.4 - (42 - i) * 0.085 + (i % 2) * 0.2).toStringAsFixed(1))},
  ];

  // Haftada 3 antrenman (Pzt/Çar/Cum benzeri), A/B sırayla, ağırlıklar yavaşça artıyor
  final workouts = <Map>[];
  var id = 1;
  for (final n in [41, 39, 37, 34, 32, 30, 27, 25, 23, 20, 18, 16, 13, 11, 9, 6, 4, 2]) {
    final a = id.isOdd, step = id ~/ 2;
    workouts.add({
      'id': id++,
      'd': ago(n),
      'name': a ? 'Tüm vücut' : 'Bacak ve sırt',
      'dur': 44 + (n % 7),
      'items': a
          ? [
              {'ex': 'goblet', 'sets': List.generate(3, (_) => {'kg': 10 + step * 1.0, 'reps': 10})},
              {'ex': 'dbbench', 'sets': List.generate(3, (_) => {'kg': 12 + step * 0.5, 'reps': 10})},
              {'ex': 'latpull', 'sets': List.generate(3, (_) => {'kg': 30 + step * 1.5, 'reps': 10})},
              {'ex': 'plank', 'sets': List.generate(3, (_) => {'kg': 0, 'reps': 30 + step})},
            ]
          : [
              {'ex': 'legpress', 'sets': List.generate(3, (_) => {'kg': 50 + step * 3.0, 'reps': 10})},
              {'ex': 'rdl', 'sets': List.generate(3, (_) => {'kg': 12 + step * 1.0, 'reps': 10})},
              {'ex': 'cablerow', 'sets': List.generate(3, (_) => {'kg': 30 + step * 1.5, 'reps': 10})},
            ],
    });
  }

  Map ex(String id, int sets, int reps) => {'id': id, 'sets': sets, 'reps': reps};
  Map food(String m, String ad, num kcal, num p, num k, num y, [num q = 1, String? amt]) =>
      {'m': m, 'ad': ad, 'kcal': kcal, 'p': p, 'k': k, 'y': y, 'q': q, 'amt': ?amt};
  final days = <String, Map>{};
  for (var i = 0; i < 10; i++) {
    days[ago(i)] = {
      'su': i == 0 ? 7 : 10 + i % 3,
      'kcal': 0,
      'foods': [
        food('kahvalti', 'Haşlanmış yumurta', 75, 6.5, 0.5, 5, 2),
        food('kahvalti', 'Tam buğday ekmeği', 70, 3.5, 12, 1, 2),
        food('kahvalti', 'Beyaz peynir', 80, 5, 0.5, 6.5),
        food('ogle', 'Izgara tavuk göğsü', 250, 46, 0, 6.5, 1.2, '180 g'),
        food('ogle', 'Bulgur pilavı', 200, 6, 36, 4),
        food('ogle', 'Ayran', 75, 4, 6, 4),
        if (i > 0) ...[
          food('aksam', 'Mercimek çorbası', 160, 9, 22, 4),
          food('aksam', 'Kuru fasulye', 280, 15, 38, 7),
          food('aksam', 'Pirinç pilavı', 240, 4.5, 42, 6),
          food('ara', 'Elma', 95, 0.5, 25, 0.3),
          food('ara', 'Süzme yoğurt', 140, 15, 6, 6.5),
          food('ara', 'Muz', 105, 1.3, 27, 0.4),
          food('ara', 'Ceviz', 165, 3.8, 3.5, 16.5),
        ],
      ],
    };
  }

  return jsonEncode({
    'profile': {'ad': 'Ali', 'cins': 'e', 'yas': 27, 'boy': 178, 'kilo': 88.4, 'hedef': 78, 'akt': 1.375, 'gun': 3},
    'weights': weights,
    'measures': [
      {'d': ago(40), 'bel': 97, 'gogus': 104, 'kalca': 103, 'kol': 33, 'bacak': 60},
      {'d': ago(26), 'bel': 95.5, 'gogus': 103.5, 'kalca': 102, 'kol': 33.5, 'bacak': 59.5},
      {'d': ago(12), 'bel': 94, 'gogus': 103, 'kalca': 101, 'kol': 34, 'bacak': 59},
    ],
    'workouts': workouts,
    // Antrenman olmayan günlerde yürüyüş / koşu
    'cardio': [
      for (final (n, t, dk, km) in [(12, 'tempolu', 40, 3.6), (8, 'yuruyus', 45, 3.4), (5, 'hafifkosu', 25, 3.5), (3, 'tempolu', 35, 3.1), (1, 'bisiklet', 30, 9.0), (0, 'tempolu', 30, 2.8)])
        {'id': 1000 + n, 'd': ago(n), 't': t, 'dk': dk, 'kcal': ((cardioById[t]!.met - 1) * 85 * dk / 60).round(), 'km': km},
    ],
    'active': null,
    'daily': days,
    'program': 'benim',
    'nextDay': 0,
    // Pzt / Çar / Cum kendi haftalık planı
    'myPlan': [
      {'ad': 'Tüm vücut', 'ex': [ex('goblet', 3, 10), ex('dbbench', 3, 10), ex('latpull', 3, 10), ex('plank', 3, 30)]},
      null,
      {'ad': 'Bacak ve sırt', 'ex': [ex('legpress', 3, 10), ex('rdl', 3, 10), ex('cablerow', 3, 10), ex('legcurl', 2, 12)]},
      null,
      {'ad': 'Üst vücut ve karın', 'ex': [ex('dbbench', 3, 10), ex('ohp', 3, 10), ex('latraise', 2, 12), ex('deadbug', 3, 10)]},
      null,
      null,
    ],
    'restSec': 75,
    'favorites': ['Izgara tavuk göğsü', 'Süzme yoğurt'],
    'templates': [],
    'lastBackup': ago(2),
    // Ekran görüntülerinde tanıtım ve ipucu kartları çıkmasın
    'introSeen': true,
    'lastVersion': appVersion,
    'goalStart': ago(42),
    'goalDate': ago(-100), // ~3 ay sonrası
    'tipsSeen': ['ozet', 'antrenman', 'beslenme', 'vucut', 'ilerleme'],
  });
}

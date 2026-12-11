import 'package:flutter/material.dart';

import 'util.dart';

/// Kardiyo / yürüyüş türü. [met]: Compendium of Physical Activities'teki yaklaşık MET değeri.
class CardioType {
  final String id, ad;
  final double met;
  final IconData icon;
  final bool km; // mesafe girilebilir mi
  const CardioType(this.id, this.ad, this.met, this.icon, {this.km = false});
}

const cardioTypes = [
  CardioType('yuruyus', 'Yürüyüş', 3.5, Icons.directions_walk, km: true),
  CardioType('tempolu', 'Tempolu yürüyüş', 4.8, Icons.directions_walk, km: true),
  CardioType('hafifkosu', 'Hafif koşu', 7.0, Icons.directions_run, km: true),
  CardioType('kosu', 'Koşu', 9.0, Icons.directions_run, km: true),
  CardioType('bisiklet', 'Bisiklet', 7.0, Icons.directions_bike, km: true),
  CardioType('sabitbisiklet', 'Sabit bisiklet', 6.0, Icons.pedal_bike),
  CardioType('eliptik', 'Eliptik', 5.0, Icons.fitness_center),
  CardioType('ip', 'İp atlama', 11.0, Icons.sports_gymnastics),
  CardioType('yuzme', 'Yüzme', 6.0, Icons.pool, km: true),
  CardioType('merdiven', 'Merdiven / step', 8.0, Icons.stairs),
  CardioType('dans', 'Dans / zumba', 6.0, Icons.music_note),
  CardioType('top', 'Futbol / basketbol', 7.0, Icons.sports_soccer),
  CardioType('yoga', 'Yoga / pilates', 3.0, Icons.self_improvement),
  CardioType('diger', 'Diğer', 4.5, Icons.bolt),
];

final cardioById = {for (final c in cardioTypes) c.id: c};

/// Dinlenmedeki harcama çıkarılmış (net) tahmini kalori: (MET - 1) × kg × saat.
int cardioKcal(String type, int dk, double kg) {
  final met = cardioById[type]?.met ?? 4.5;
  return ((met - 1) * kg * dk / 60).round();
}

/// Yakılan kalorinin günlük hedefe eklenen payı. Tahminler genelde yüksek çıktığı ve
/// aktivite düzeyi zaten hesaba katıldığı için yarısı eklenir.
const cardioEatBack = 0.5;

/// Dünya Sağlık Örgütü'nün yetişkinler için önerdiği haftalık orta yoğunlukta hareket (dk).
const cardioWeekGoal = 150;

class Cardio {
  final int id, dk, kcal;
  final String d, t; // t: CardioType.id
  final double? km;
  Cardio(this.id, this.d, this.t, this.dk, this.kcal, {this.km});
  factory Cardio.fromJson(Map j) =>
      Cardio(toI(j['id']), '${j['d']}', '${j['t']}', toI(j['dk']), toI(j['kcal']), km: j['km'] == null ? null : toD(j['km']));
  Map toJson() => {'id': id, 'd': d, 't': t, 'dk': dk, 'kcal': kcal, if (km != null) 'km': km};
  CardioType get type => cardioById[t] ?? cardioById['diger']!;
  String get label => '${type.ad} · $dk dk${km != null ? ' · ${f1(km!)} km' : ''}';
}

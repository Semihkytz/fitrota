import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'store.dart';
import 'util.dart';

class BadgeDef {
  final String id, ad, desc;
  final IconData icon;
  const BadgeDef(this.id, this.ad, this.desc, this.icon);
}

class BadgeStatus {
  final BadgeDef def;
  final double cur, goal;
  BadgeStatus(this.def, this.cur, this.goal);
  bool get done => cur >= goal;
  double get progress => goal <= 0 ? 1 : (cur / goal).clamp(0, 1).toDouble();
}

const _ant = Icons.fitness_center, _kilo = Icons.monitor_weight, _seri = Icons.local_fire_department;

List<BadgeStatus> evaluateBadges(Store s) {
  final p = s.profile;
  if (p == null) return [];
  final n = s.workouts.length.toDouble();

  // Bir harekette önceki en iyi ağırlığı geçti mi?
  var pr = 0.0;
  final best = <String, double>{};
  for (final w in s.workouts) {
    for (final it in w.items) {
      final mx = it.sets.fold(0.0, (a, x) => math.max(a, x.kg));
      final old = best[it.ex] ?? 0;
      if (old > 0 && mx > old) pr = 1;
      best[it.ex] = math.max(old, mx);
    }
  }

  // Hedefe doğru kilo ilerlemesi
  final start = p.kilo; // profildeki başlangıç kilosu
  final w = s.currentWeight ?? start;
  final down = p.hedef < start;
  final moved = math.max(0.0, down ? start - w : w - start);
  final total = (start - p.hedef).abs();
  final yon = down ? 'ver' : 'al';

  final suGoal = s.calc().su;
  final suDays = s.daily.values.where((d) => d.su >= suGoal).length.toDouble();
  final foodDays = s.daily.values.where((d) => d.foods.isNotEmpty).length.toDouble();
  final bestStreak = s.bestWeekStreak().toDouble();
  var bestCardioWeek = 0;
  for (final ws in {for (final c in s.cardio) weekStart(c.d)}) {
    bestCardioWeek = math.max(bestCardioWeek, s.cardioMinutes(ws));
  }

  return [
    BadgeStatus(const BadgeDef('ant1', 'İlk adım', 'İlk antrenmanını tamamla', _ant), n, 1),
    BadgeStatus(const BadgeDef('ant10', 'Alışkanlık', '10 antrenman tamamla', _ant), n, 10),
    BadgeStatus(const BadgeDef('ant25', 'Kararlı', '25 antrenman tamamla', _ant), n, 25),
    BadgeStatus(const BadgeDef('ant50', 'Demir irade', '50 antrenman tamamla', _ant), n, 50),
    BadgeStatus(const BadgeDef('ant100', 'Efsane', '100 antrenman tamamla', Icons.military_tech), n, 100),
    BadgeStatus(const BadgeDef('rekor', 'Güçleniyorum', 'Bir harekette ağırlığını artır', Icons.emoji_events), pr, 1),
    BadgeStatus(const BadgeDef('seri2', 'Seri başladı', '2 hafta üst üste haftalık hedefini tuttur', _seri), bestStreak, 2),
    BadgeStatus(const BadgeDef('seri4', 'Bir ay tam', '4 hafta üst üste haftalık hedefini tuttur', _seri), bestStreak, 4),
    BadgeStatus(const BadgeDef('seri8', 'Durdurulamaz', '8 hafta üst üste haftalık hedefini tuttur', _seri), bestStreak, 8),
    if (total >= 1) BadgeStatus(BadgeDef('kg1', 'İlk kilo', 'Hedefine doğru 1 kg $yon', _kilo), moved, 1),
    if (total >= 5) BadgeStatus(BadgeDef('kg5', 'Fark edilir', 'Hedefine doğru 5 kg $yon', _kilo), moved, 5),
    if (total >= 10) BadgeStatus(BadgeDef('kg10', 'Yeni ben', 'Hedefine doğru 10 kg $yon', _kilo), moved, 10),
    if (total >= 1) BadgeStatus(const BadgeDef('hedef', 'Hedefe ulaştın!', 'Hedef kilona ulaş', Icons.flag), moved, total),
    BadgeStatus(const BadgeDef('tarti10', 'Düzenli tartı', '10 kez kilo kaydet', Icons.scale), s.weights.length.toDouble(), 10),
    BadgeStatus(const BadgeDef('su7', 'Su ustası', '7 gün su hedefini tuttur', Icons.water_drop), suDays, 7),
    BadgeStatus(const BadgeDef('yemek7', 'Bilinçli beslenme', '7 gün yemek kaydı tut', Icons.restaurant), foodDays, 7),
    BadgeStatus(const BadgeDef('kardiyo1', 'İlk tur', 'İlk kardiyo ya da yürüyüşünü kaydet', Icons.directions_walk), s.cardio.length.toDouble(), 1),
    BadgeStatus(const BadgeDef('kardiyo150', 'Haftalık 150', 'Bir haftada 150 dakika kardiyo yap', Icons.directions_run), bestCardioWeek.toDouble(), 150),
    BadgeStatus(const BadgeDef('olcu', 'Mezura', 'İlk vücut ölçünü kaydet', Icons.straighten), s.measures.length.toDouble(), 1),
  ];
}

String badgeProgressText(BadgeStatus b) {
  if (b.done) return 'Kazanıldı';
  final kg = b.def.id.startsWith('kg') || b.def.id == 'hedef';
  return '${kg ? f1(b.cur) : b.cur.floor()} / ${kg ? f1(b.goal) : b.goal.round()}${kg ? ' kg' : b.def.id == 'kardiyo150' ? ' dk' : ''}';
}

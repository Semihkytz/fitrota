import 'dart:math' as math;

import 'foods.dart' show normTr;
import 'goals.dart';
import 'kardiyo.dart';
import 'store.dart';
import 'util.dart';

/// Koç mesajının türü: ödül (kendini şımart), tebrik, öneri, bilgi.
enum CoachKind { odul, tebrik, oneri, bilgi }

class CoachMsg {
  final String id;
  final CoachKind kind;
  final String text;
  const CoachMsg(this.id, this.kind, this.text);
  @override
  String toString() => '$id: $text';
}

const _sweetWords = [
  'cikolata', 'kurabiye', 'gofret', 'biskuvi', 'pasta', 'tatli', 'dondurma', 'baklava', 'kunefe', 'lokum', 'helva',
  'waffle', 'milkshake', 'kola', 'gazoz', 'limonata', 'enerji icecegi', 'soguk cay', 'meyve suyu (paket)', 'seker', 'kek', 'brownie',
];
const _friedWords = ['kizart', 'kizarmis', 'cips', 'nugget', 'kokorec', 'sinema misiri', 'hamburger', 'burger', 'pizza', 'doner', 'sosisli', 'kumpir'];

/// Tatlı ya da şekerli içecek mi? (kategori + addan tahmin; "şekersiz" hariç)
bool isSweet(String ad, String? kat) {
  final n = normTr(ad);
  if (n.contains('sekersiz') || n.contains('bitter')) return false;
  return kat == 'Tatlı' || _sweetWords.any(n.contains);
}

/// Kızartma ya da fast food mu?
bool isFried(String ad, String? kat) {
  final n = normTr(ad);
  if (n.contains('haslanmis') || n.contains('kestane') || n.contains('sade')) return false;
  return kat == 'Fast food' || _friedWords.any(n.contains);
}

/// Kayıtlara göre bugünün koç mesajları (en fazla [max]); önce ödül ve tebrikler.
List<CoachMsg> coach(Store s, {DateTime? now, int max = 3}) {
  final n = now ?? DateTime.now();
  final t = iso(n);
  final p = s.profile!, c = s.calc();
  String ago(int i) => iso(DateTime(n.year, n.month, n.day - i));
  final week = [for (var i = 0; i < 7; i++) ago(i)]; // bugün dahil son 7 gün
  final logged = [for (final d in week) if (s.daily[d]?.foods.isNotEmpty ?? false) d];
  final past = [for (final d in logged) if (d != t) d]; // bugün hariç (gün bitmedi)
  String? katOf(String ad) => s.findFood(ad)?.kat;
  int daysWith(bool Function(String, String?) f) =>
      logged.where((d) => s.daily[d]!.foods.any((e) => f(e.ad, katOf(e.ad)))).length;

  // Kilo alırken: gün bitmeden eksik kalori en önemli mesaj, bu yüzden en başa konur
  final once = <CoachMsg>[];
  final odul = <CoachMsg>[], tebrik = <CoachMsg>[], oneri = <CoachMsg>[], bilgi = <CoachMsg>[];
  final todayKcal = s.daily[t]?.totalKcal ?? 0;
  final left = s.kcalGoal(t) - todayKcal;

  // --- Beslenme (en az 4 günlük kayıt) ---
  if (logged.length >= 4) {
    final sweet = daysWith(isSweet), fried = daysWith(isFried);
    if (sweet == 0) {
      odul.add(CoachMsg('seker', CoachKind.odul,
          'Son 7 günde hiç tatlı ya da şekerli içecek kaydetmedin, harikasın! Bunu kutla: bugün küçük bir tatlıyla kendini ödüllendirebilirsin'
          '${left >= 200 ? ' (bugün ~${(left / 50).floor() * 50} kcal payın var)' : ''}. 🍰'));
    } else if (sweet >= 4) {
      oneri.add(CoachMsg('seker-cok', CoachKind.oneri,
          'Son 7 günün $sweet gününde tatlı ya da şekerli içecek var. ${c.gain ? 'Kaloriyi kuruyemiş, süt, muz, yulaf gibi besleyici kaynaklardan almak kas için daha iyi.' : 'Tatlı krizi gelince meyve, yoğurt ya da 2 kare bitter çikolata dene.'}'));
    }
    if (fried == 0) {
      odul.add(CoachMsg('kizartma', CoachKind.odul,
          'Son 7 günde kızartma ve fast food yok, süpersin! 🍔 Canın çekiyorsa bu hafta bir öğünde sevdiğin bir şeyi ye${c.gain ? '.' : '; sadece porsiyonu küçük tut.'}'));
    } else if (fried >= 3) {
      oneri.add(CoachMsg('kizartma-cok', CoachKind.oneri,
          'Bu hafta $fried gün kızartma ya da fast food var. ${c.gain ? 'Kalorin artsın ama kaynağı iyi olsun: ızgara et, pilav, makarna, zeytinyağı ve kuruyemiş dene.' : 'Bir sonrakinde ızgara ya da fırın seçeneğini dene; kalorinin neredeyse yarısı gider.'}'));
    }
  }
  if (past.length >= 3) {
    final prot = past.where((d) => s.daily[d]!.totalP >= c.protein * 0.95).length;
    final avgP = past.fold(0, (a, d) => a + s.daily[d]!.totalP) / past.length;
    if (prot >= 5) {
      tebrik.add(CoachMsg('protein', CoachKind.tebrik, 'Protein hedefini son günlerin $prot tanesinde tutturdun 💪 ${switch (c.amac) { 'ver' => 'Kilo verirken kasını korumanın en iyi yolu bu.', 'al' => 'Aldığın kilonun kas olmasının en iyi yolu bu.', _ => 'Kasların için en iyisi bu.' }}'));
    } else if (avgP < c.protein * 0.7) {
      oneri.add(CoachMsg('protein-az', CoachKind.oneri,
          'Protein ortalaman ${avgP.round()} g, hedefin ${c.protein} g. Öğünlerine yumurta, yoğurt, tavuk ya da baklagil eklemeyi dene.'));
    }
    final inRange = past.where((d) => (s.daily[d]!.totalKcal - s.kcalGoal(d)).abs() <= s.kcalGoal(d) * 0.12).length;
    if (inRange >= 5) {
      tebrik.add(CoachMsg('kalori', CoachKind.tebrik, 'Son günlerin $inRange tanesinde kalori hedefine yakın kaldın. İşte istikrar bu! 👏'));
    }
  }
  final y = s.daily[ago(1)], yGoal = s.kcalGoal(ago(1));
  if (y != null && y.foods.isNotEmpty) {
    final fark = y.totalKcal - yGoal, yaklasik = (fark.abs() / 50).round() * 50;
    if (c.gain) {
      if (fark < -yGoal * 0.12) {
        oneri.add(CoachMsg('dun-az', CoachKind.oneri,
            'Dün hedefinin ~$yaklasik kcal altındaydın. Bugün bir ara öğün ekle: süt, muz ve fıstık ezmesi ya da bir avuç kuruyemiş işini görür.'));
      } else if (fark > yGoal * 0.35) {
        oneri.add(CoachMsg('dun', CoachKind.oneri,
            'Dün hedefinin ~$yaklasik kcal üstündeydin. Çok fazlası kas yerine yağ olur; bugün hedefinde kalman yeter.'));
      }
    } else if (fark > yGoal * 0.2) {
      oneri.add(CoachMsg('dun', CoachKind.oneri,
          'Dün hedefinin ~$yaklasik kcal üstündeydin. Dert etme; bugün sebze ağırlıklı, hafif bir gün yap ve biraz yürü.'));
    }
  }
  if (c.gain && n.hour >= 17 && todayKcal > 0 && left >= 300) {
    once.add(CoachMsg('aksam-az', CoachKind.oneri,
        'Bugünkü hedefine ~${(left / 50).round() * 50} kcal kaldı. ${left > 900 ? 'Akşam yemeğini güçlü tut, yanına bir ara öğün ekle; tamamı olmasa da yaklaşman yeter.' : 'Akşam yemeğine ek bir ara öğün (süt, muz, yulaf, kuruyemiş) açığı kapatır.'}'));
  }
  if ([1, 2, 3].every((i) => (s.daily[ago(i)]?.su ?? 0) >= c.su)) {
    tebrik.add(CoachMsg('su', CoachKind.tebrik, '3 gündür su hedefini tutturuyorsun 💧 ${c.amac == 'ver' ? 'Aç karnına sanılan çoğu his aslında susuzluk; böyle devam.' : 'Performansın ve toparlanman için harika; böyle devam.'}'));
  }

  // --- Antrenman ---
  final wc = s.weekCount();
  final doneToday = s.workouts.any((w) => w.d == t);
  if (wc >= p.gun) {
    tebrik.add(CoachMsg('hafta', CoachKind.tebrik,
        'Bu haftanın $wc antrenmanını tamamladın! Kendini tebrik et 🎉 Dinlenmek de gelişimin bir parçası, gönül rahatlığıyla dinlen.'));
  } else if (s.active == null && !doneToday) {
    final pr = s.currentProgram;
    final todayIdx = pr.wd?.indexOf(n.weekday) ?? -1;
    if (todayIdx >= 0) {
      oneri.add(CoachMsg('bugun', CoachKind.oneri, 'Bugün plan günün: ${pr.gun[todayIdx].ad}. Hazırsan Antrenman sekmesinden başla, sonrası çok daha iyi hissettirir.'));
    } else if (s.lastActiveDay != null) {
      final gap = daysBetween(s.lastActiveDay!, t);
      if (gap >= 4) {
        oneri.add(CoachMsg('ara', CoachKind.oneri, '$gap gündür antrenman ya da kardiyo yok. 20 dakikalık kısa bir antrenman ya da yürüyüş bile alışkanlığı korur.'));
      }
    }
  }

  // --- Kardiyo ---
  final cm = s.cardioMinutes();
  final cardio7 = s.cardio.where((x) => daysBetween(x.d, t) < 7).length;
  if (cm >= cardioWeekGoal) {
    tebrik.add(CoachMsg('kardiyo', CoachKind.tebrik,
        'Bu hafta $cm dakika kardiyo yaptın; önerilen haftalık 150 dakikayı geçtin! 🏃 ${c.gain ? 'Kalbin için harika; kilo alırken yaktığını yemeyi unutma.' : 'Kalbin ve kilon için harika.'}'));
  } else if (c.amac == 'ver' && cardio7 == 0 && (logged.length >= 2 || s.workouts.isNotEmpty)) {
    bilgi.add(const CoachMsg('yuruyus', CoachKind.bilgi,
        'Son 7 günde kardiyo ya da yürüyüş kaydın yok. Günde 30 dakika tempolu yürüyüş, haftada yaklaşık 1.000 kcal fazladan yakmak demek. Antrenman sekmesinden ekleyebilirsin.'));
  }

  // --- Kilo ve hedef ---
  final r = s.rate();
  if (c.amac == 'ver' && r != null && r < -0.15 && r >= -c.w * 0.01) {
    tebrik.add(CoachMsg('hiz', CoachKind.tebrik, 'Son 4 haftada haftada ortalama ${f1(-r)} kg verdin; sağlıklı ve sürdürülebilir bir hız. Aynen devam!'));
  }
  if (c.gain && r != null) {
    if (r > 0.5) {
      oneri.add(CoachMsg('hiz-cok', CoachKind.oneri,
          'Son 4 haftada haftada ortalama ${f1(r)} kg aldın; bu biraz hızlı, fazlası yağ olabilir. Günde 100-150 kcal azaltmayı dene.'));
    } else if (r >= 0.1) {
      tebrik.add(CoachMsg('hiz', CoachKind.tebrik, 'Son 4 haftada haftada ortalama ${f1(r)} kg aldın; kas kazanmak için uygun bir hız. Aynen devam!'));
    } else if (r < -0.1) {
      oneri.add(CoachMsg('ters', CoachKind.oneri,
          'Kilo almak istiyorsun ama son 4 haftada haftada ${f1(-r)} kg vermişsin. Günlük kaloriyi 200-300 artırmayı dene.'));
    }
  }
  final ws14 = s.weights.where((w) => daysBetween(w.d, t) <= 14).toList();
  if (c.amac != 'koru' && ws14.length >= 4 && daysBetween(ws14.first.d, t) >= 10) {
    final mx = ws14.map((w) => w.kg).reduce(math.max), mn = ws14.map((w) => w.kg).reduce(math.min);
    if (mx - mn <= 0.4) {
      bilgi.add(CoachMsg('plato', CoachKind.bilgi, c.gain
          ? '2 haftadır kilon artmıyor; bu çok normal. Günde 150-200 kcal eklemeyi dene: bir bardak süt ile bir avuç kuruyemiş kadar.'
          : '2 haftadır kilon yerinde sayıyor; bu çok normal, vücut alışıyor. Porsiyonları biraz küçültmek ya da günlük yürüyüşü artırmak işe yarar.'));
    }
  }
  if (s.weights.isNotEmpty && daysBetween(s.weights.last.d, t) >= 7) {
    oneri.add(const CoachMsg('tarti', CoachKind.oneri, 'Bir haftadır tartılmadın. Sabah, aç karnına tartılıp Özet\'e yaz; gidişatı görmek motive eder.'));
  }
  final goal = <CoachMsg>[];
  if (!s.goalKeep) {
    final m = s.nextMilestone;
    final w = s.currentWeight!;
    if (s.goalReached) {
      goal.add(const CoachMsg('hedef-tamam', CoachKind.tebrik, 'Hedef kilona ulaştın! 🏆 Bu büyük bir emek. İstersen Hedef ekranından yeni bir hedef koy.'));
    } else if (m != null && (w - m.kg).abs() <= 1) {
      goal.add(CoachMsg('ara-hedef', CoachKind.tebrik, '${f1(m.kg)} kg ${m.last ? 'hedefine' : 'ara hedefine'} yalnızca ${f1((w - m.kg).abs())} kg kaldı. Az kaldı! 🎯'));
    }
    final gp = s.goalPlan(n);
    if (gp != null && !s.goalReached) {
      if (gp.passed) {
        goal.add(const CoachMsg('tarih-gecti', CoachKind.bilgi, 'Hedef tarihin geçti ama yolun yarısını geçtiysen bu bir başarı. Hedef ekranından yeni bir tarih seç.'));
      } else if (gp.unsafe) {
        goal.add(CoachMsg('tarih-hizli', CoachKind.oneri,
            'Hedef tarihine yetişmek için haftada ${f1(gp.needPerWeek)} kg gerekiyor; bu sağlıklı hızın (${f1(gp.maxSafe)} kg) üstünde. Tarihi biraz ileri almanı öneririm.'));
      } else if (gp.ratePerWeek != null && gp.ratePerWeek! >= gp.needPerWeek) {
        goal.add(CoachMsg('tarih-ok', CoachKind.tebrik, 'Hedef tarihine göre öndesin: gereken haftada ${f1(gp.needPerWeek)} kg, sen ${f1(gp.ratePerWeek!)} kg gidiyorsun. 🚀'));
      }
    }
  }

  // --- Yeni başlayan ---
  if (logged.length < 2 && s.workouts.isEmpty && s.cardio.isEmpty) {
    bilgi.add(const CoachMsg('yeni', CoachKind.bilgi,
        'Birkaç gün yemeklerini, kilonu ve antrenmanlarını kaydet; sana göre tebrikler, ödüller ve önerilerle burada olacağım.'));
  }

  final all = [...once, ...odul, ...goal.where((m) => m.kind == CoachKind.tebrik), ...tebrik, ...goal.where((m) => m.kind != CoachKind.tebrik), ...oneri, ...bilgi];
  return all.take(max).toList();
}

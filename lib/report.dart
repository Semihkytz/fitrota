import 'dart:math' as math;

import 'data.dart';
import 'store.dart';
import 'util.dart';

enum TipKind { good, warn, info }

class Tip {
  final TipKind kind;
  final String text;
  const Tip(this.kind, this.text);
}

class WeekReport {
  final String start, end; // pazartesi … pazar (dahil)
  final bool current; // bugünü içeren hafta mı
  final int days; // sayılan gün (geçerli haftada bugüne kadar)
  final int workouts, goal, minutes, sets;
  final int cardioMin, cardioKcal, cardioCount;
  final double volume;
  final List<String> prs;
  final double? weight, prevWeight; // haftalık ortalama kilo
  final int loggedDays, onTargetDays, waterDays;
  final int? avgKcal, avgP, avgK, avgY;
  final List<Tip> tips;

  WeekReport({
    required this.start,
    required this.end,
    required this.current,
    required this.days,
    required this.workouts,
    required this.goal,
    required this.minutes,
    required this.sets,
    required this.cardioMin,
    required this.cardioKcal,
    required this.cardioCount,
    required this.volume,
    required this.prs,
    required this.weight,
    required this.prevWeight,
    required this.loggedDays,
    required this.onTargetDays,
    required this.waterDays,
    required this.avgKcal,
    required this.avgP,
    required this.avgK,
    required this.avgY,
    required this.tips,
  });

  double? get weightChange => weight != null && prevWeight != null ? weight! - prevWeight! : null;
}

String _add(String d, int n) => iso(parseIso(d).add(Duration(days: n)));

double? _avgWeight(Store s, String from, String toExcl) {
  final w = s.weights.where((x) => x.d.compareTo(from) >= 0 && x.d.compareTo(toExcl) < 0).map((x) => x.kg).toList();
  return w.isEmpty ? null : w.reduce((a, b) => a + b) / w.length;
}

/// `ws` (pazartesi) ile başlayan haftanın raporu.
WeekReport buildReport(Store s, String ws) {
  final p = s.profile!, c = s.calc(), t = today();
  final next = _add(ws, 7);
  final current = t.compareTo(ws) >= 0 && t.compareTo(next) < 0;
  final days = current ? daysBetween(ws, t) + 1 : 7;
  bool inWeek(String d) => d.compareTo(ws) >= 0 && d.compareTo(next) < 0;

  // Antrenman
  final wk = s.workouts.where((w) => inWeek(w.d)).toList();
  final minutes = wk.fold(0, (a, w) => a + w.dur);
  final sets = wk.fold(0, (a, w) => a + w.setCount);
  final volume = wk.fold(0.0, (a, w) => a + w.volume);
  final prs = <String>[];
  final ids = {for (final w in wk) for (final i in w.items) i.ex};
  for (final id in ids) {
    double best(Iterable<Workout> ws) =>
        ws.expand((w) => w.items.where((i) => i.ex == id)).expand((i) => i.sets).fold(0.0, (a, x) => math.max(a, x.kg));
    final before = best(s.workouts.where((w) => w.d.compareTo(ws) < 0));
    final now = best(wk);
    if (before > 0 && now > before) prs.add(exById[id]?.ad ?? id);
  }

  // Kardiyo
  final ck = s.cardio.where((x) => inWeek(x.d)).toList();
  final cardioMin = ck.fold(0, (a, x) => a + x.dk);

  // Kilo
  final weight = _avgWeight(s, ws, next);
  final prevWeight = _avgWeight(s, _add(ws, -7), ws);
  final prev2 = _avgWeight(s, _add(ws, -14), _add(ws, -7));

  // Beslenme ve su
  final logged = [
    for (var i = 0; i < days; i++)
      if ((s.daily[_add(ws, i)]?.totalKcal ?? 0) > 0) s.daily[_add(ws, i)]!
  ];
  int? avg(int Function(Daily) f) => logged.isEmpty ? null : (logged.fold(0, (a, d) => a + f(d)) / logged.length).round();
  final avgKcal = avg((d) => d.totalKcal), avgP = avg((d) => d.totalP);
  final onTarget = [
    for (var i = 0; i < days; i++)
      if ((s.daily[_add(ws, i)]?.totalKcal ?? 0) > 0 && (s.daily[_add(ws, i)]!.totalKcal - s.kcalGoal(_add(ws, i))).abs() <= s.kcalGoal(_add(ws, i)) * .1) 1
  ].length;
  var waterDays = 0;
  for (var i = 0; i < days; i++) {
    if ((s.daily[_add(ws, i)]?.su ?? 0) >= c.su) waterDays++;
  }

  // Öneriler
  final tips = <Tip>[];
  final left = p.gun - wk.length;
  if (left <= 0) {
    tips.add(Tip(TipKind.good, 'Haftalık ${p.gun} antrenman hedefini tutturdun. Böyle devam!'));
  } else if (current) {
    final remainingDays = 7 - days;
    tips.add(Tip(left > remainingDays ? TipKind.warn : TipKind.info,
        'Hedefe $left antrenman kaldı${remainingDays > 0 ? ', haftanın bitmesine $remainingDays gün var' : ''}.'));
  } else {
    tips.add(Tip(TipKind.warn,
        '${wk.length} antrenman yaptın, hedefin ${p.gun}. Antrenman günlerini önceden belirleyip hatırlatıcı kurmak işe yarar.'));
  }
  if (cardioMin >= 150) {
    tips.add(Tip(TipKind.good, '$cardioMin dakika kardiyo yaptın; önerilen haftalık 150 dakikayı tamamladın.'));
  } else if (cardioMin > 0) {
    tips.add(Tip(TipKind.info, '$cardioMin dakika kardiyo yaptın. Haftalık 150 dakikaya ${150 - cardioMin} dk kaldı; kısa yürüyüşler de sayılır.'));
  }
  if (prs.isNotEmpty) tips.add(Tip(TipKind.good, 'Güçleniyorsun: ${prs.join(', ')} hareketinde ağırlığını artırdın.'));

  final ch = weight != null && prevWeight != null ? weight - prevWeight : null;
  if (ch != null && c.amac == 'ver') {
    if (ch < -c.w * .01) {
      tips.add(Tip(TipKind.warn, 'Haftada ${f1(-ch)} kg verdin; bu biraz hızlı. Kas kaybetmemek için günde 100-200 kcal daha fazla yiyebilirsin.'));
    } else if (ch <= -.2) {
      tips.add(Tip(TipKind.good, 'Ortalama kilon ${f1(-ch)} kg azaldı. Sağlıklı bir hızdasın.'));
    } else if (ch > .3) {
      tips.add(const Tip(TipKind.info,
          'Ortalama kilon arttı. Tek haftalık artış çoğu zaman su ve tuzdandır; bir hafta daha izle, sürerse kaloriye bak.'));
    } else {
      final plateau = prev2 != null && (prevWeight! - prev2).abs() <= .2;
      tips.add(Tip(TipKind.info, plateau
          ? '2 haftadır kilon yerinde sayıyor. Günlük kaloriyi 100-150 azaltmayı ya da günde 2.000 adım eklemeyi dene.'
          : 'Kilon bu hafta pek değişmedi. Tek hafta normal; gidişata bakmak için tartıya düzenli çıkmaya devam et.'));
    }
  } else if (ch != null && c.gain) {
    if (ch > .5) {
      tips.add(Tip(TipKind.warn, 'Haftada ${f1(ch)} kg aldın; bu biraz hızlı. Fazlası yağ olmasın diye günde 100-150 kcal azaltabilirsin.'));
    } else if (ch >= .1) {
      tips.add(Tip(TipKind.good, 'Ortalama kilon ${f1(ch)} kg arttı. Kas kazanmak için uygun bir hızdasın.'));
    } else if (ch <= -.2) {
      tips.add(Tip(TipKind.warn, 'Kilo almak istiyorsun ama ortalama kilon ${f1(-ch)} kg azaldı. Günlük kaloriyi 200-300 artır.'));
    } else {
      final plateau = prev2 != null && (prevWeight! - prev2).abs() <= .2;
      tips.add(Tip(TipKind.info, plateau
          ? '2 haftadır kilon artmıyor. Günde 150-200 kcal eklemeyi dene.'
          : 'Kilon bu hafta pek değişmedi. Tek hafta normal; hedef kalorine ulaşmaya ve düzenli tartılmaya devam et.'));
    }
  } else if (ch != null) {
    tips.add(ch.abs() <= .4
        ? const Tip(TipKind.good, 'Kilon sabit kaldı. Koruma hedefin için tam istenen bu.')
        : Tip(TipKind.info, 'Ortalama kilon ${f1(ch.abs())} kg ${ch > 0 ? 'arttı' : 'azaldı'}. Tek hafta su ve tuzdan olabilir; sürerse kalorini gözden geçir.'));
  } else if (weight == null) {
    tips.add(const Tip(TipKind.info, 'Bu hafta kilo kaydı yok. Haftada en az 2-3 kez sabah tartılmak gidişatı görmeyi kolaylaştırır.'));
  }

  if (logged.isEmpty) {
    tips.add(const Tip(TipKind.info, 'Bu hafta yemek kaydı yok. Birkaç gün bile kaydetmek ne kadar yediğini görmeni sağlar.'));
  } else {
    if (logged.length < math.min(4, days)) {
      tips.add(Tip(TipKind.info, 'Sadece ${logged.length} gün yemek kaydettin; ortalamalar her gün kaydedince daha doğru olur.'));
    }
    if (avgP! < c.protein * .8) {
      tips.add(Tip(TipKind.warn, 'Protein ortalaman $avgP g, hedefin ${c.protein} g. Her öğüne yumurta, tavuk, yoğurt ya da baklagil ekle.'));
    } else {
      tips.add(Tip(TipKind.good, 'Protein ortalaman ($avgP g) hedefe yakın. Kasların için çok iyi.'));
    }
    if (c.amac == 'ver' && avgKcal! > c.kcal * 1.1) {
      tips.add(Tip(TipKind.warn, 'Kalori ortalaman ($avgKcal) hedefinin (${c.kcal}) üstünde. Atıştırmalıkları ve şekerli içecekleri gözden geçir.'));
    } else if (c.gain && avgKcal! < c.kcal * .92) {
      tips.add(Tip(TipKind.warn, 'Kalori ortalaman ($avgKcal) hedefinin (${c.kcal}) altında. Kilo almak için günde bir ara öğün ekle: süt, muz, yulaf ya da kuruyemiş.'));
    } else if (c.gain && avgKcal! > c.kcal * 1.25) {
      tips.add(Tip(TipKind.info, 'Kalori ortalaman ($avgKcal) hedefinin (${c.kcal}) epey üstünde. Fazlası kas yerine yağ olabilir.'));
    } else if (avgKcal! < c.kcal * .75) {
      tips.add(Tip(TipKind.warn, 'Kalori ortalaman ($avgKcal) hedefin çok altında. Çok az yemek enerjini ve kas kütleni düşürür.'));
    }
  }
  if (waterDays < math.min(4, days)) {
    tips.add(Tip(TipKind.info, 'Su hedefini $days günün $waterDays gününde tutturdun. Yanında şişe taşımak işe yarar.'));
  }

  return WeekReport(
    start: ws,
    end: _add(ws, 6),
    current: current,
    days: days,
    workouts: wk.length,
    goal: p.gun,
    minutes: minutes,
    sets: sets,
    cardioMin: cardioMin,
    cardioKcal: ck.fold(0, (a, x) => a + x.kcal),
    cardioCount: ck.length,
    volume: volume,
    prs: prs,
    weight: weight,
    prevWeight: prevWeight,
    loggedDays: logged.length,
    onTargetDays: onTarget,
    waterDays: waterDays,
    avgKcal: avgKcal,
    avgP: avgP,
    avgK: avg((d) => d.totalK),
    avgY: avg((d) => d.totalY),
    tips: tips,
  );
}

/// Varsayılan rapor haftası: pazartesi-salı geçen hafta, diğer günler bu hafta.
String defaultReportWeek() {
  final ws = weekStart(today());
  return DateTime.now().weekday <= 2 ? _add(ws, -7) : ws;
}

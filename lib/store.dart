import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'badges.dart';
import 'data.dart';
import 'demo.dart';
import 'foods.dart';
import 'goals.dart';
import 'guncelleme.dart';
import 'kardiyo.dart';
import 'toparlanma.dart';
import 'util.dart';

// JSON anahtarları web sürümüyle (index.html) aynıdır; yedekler iki yönde de taşınabilir.

class Profile {
  String ad, cins; // cins: 'e' | 'k'
  int yas, gun;
  double boy, kilo, hedef, akt;

  /// Seçilen hedef türü (bkz. odaklar); hiç seçilmediyse null.
  String? odak;

  /// 0 yeni, 1 orta, 2 ileri
  int seviye;
  Profile({this.ad = '', this.cins = 'e', required this.yas, required this.boy, required this.kilo, required this.hedef, this.akt = 1.375, this.gun = 3, this.odak, this.seviye = 0});
  factory Profile.fromJson(Map j) => Profile(
      ad: '${j['ad'] ?? ''}', cins: j['cins'] == 'k' ? 'k' : 'e', yas: toI(j['yas']), boy: toD(j['boy']),
      kilo: toD(j['kilo']), hedef: toD(j['hedef']), akt: toD(j['akt'] ?? 1.375), gun: toI(j['gun'] ?? 3),
      odak: odaklar.containsKey(j['odak']) ? j['odak'] : null, seviye: toI(j['seviye'] ?? 0).clamp(0, 2));
  Map toJson() => {'ad': ad, 'cins': cins, 'yas': yas, 'boy': boy, 'kilo': kilo, 'hedef': hedef, 'akt': akt, 'gun': gun,
        if (odak != null) 'odak': odak, if (seviye > 0) 'seviye': seviye};
}

class WeightEntry {
  final String d;
  final double kg;
  WeightEntry(this.d, this.kg);
  Map toJson() => {'d': d, 'kg': kg};
}

class Measure {
  final String d;
  final Map<String, double> v;
  Measure(this.d, this.v);
  factory Measure.fromJson(Map j) => Measure('${j['d']}', {for (final f in measureFields) if (j[f.$1] != null) f.$1: toD(j[f.$1])});
  Map toJson() => {'d': d, ...v};
}

class WSet {
  final double kg, reps;
  WSet(this.kg, this.reps);
  Map toJson() => {'kg': kg, 'reps': reps};
}

class WItem {
  final String ex;
  final List<WSet> sets;
  WItem(this.ex, this.sets);
  Map toJson() => {'ex': ex, 'sets': sets.map((s) => s.toJson()).toList()};
  factory WItem.fromJson(Map j) => WItem('${j['ex']}', [for (final s in (j['sets'] as List? ?? [])) WSet(toD(s['kg']), toD(s['reps']))]);
}

class Workout {
  final int id, dur;
  final String d, name;
  final List<WItem> items;
  Workout(this.id, this.d, this.name, this.dur, this.items);
  factory Workout.fromJson(Map j) => Workout(toI(j['id']), '${j['d']}', '${j['name']}', toI(j['dur']), [for (final i in (j['items'] as List? ?? [])) WItem.fromJson(i)]);
  Map toJson() => {'id': id, 'd': d, 'name': name, 'dur': dur, 'items': items.map((i) => i.toJson()).toList()};
  int get setCount => items.fold(0, (a, i) => a + i.sets.length);
  double get volume => items.fold(0.0, (a, i) => a + i.sets.fold(0.0, (b, s) => b + s.kg * s.reps));
}

class ASet {
  String kg, reps;
  bool done;
  ASet({this.kg = '', this.reps = '', this.done = false});
  Map toJson() => {'kg': kg, 'reps': reps, 'done': done};
}

class AItem {
  final String ex;
  final List<int>? t; // [set, tekrar] hedefi
  final List<ASet> sets;
  AItem(this.ex, this.t, this.sets);
  Map toJson() => {'ex': ex, 't': t, 'sets': sets.map((s) => s.toJson()).toList()};
  factory AItem.fromJson(Map j) => AItem('${j['ex']}', j['t'] is List ? [for (final x in j['t']) toI(x)] : null,
      [for (final s in (j['sets'] as List? ?? [])) ASet(kg: '${s['kg'] ?? ''}', reps: '${s['reps'] ?? ''}', done: s['done'] == true)]);
}

class Active {
  final int start, day;
  final String name;
  final List<AItem> items;

  /// Toparlanma düşük diye hafifletilmiş antrenman.
  final bool light;
  Active(this.start, this.name, this.day, this.items, {this.light = false});
  factory Active.fromJson(Map j) => Active(toI(j['start']), '${j['name']}', toI(j['day']), [for (final i in (j['items'] as List? ?? [])) AItem.fromJson(i)], light: j['light'] == true);
  Map toJson() => {'start': start, 'name': name, 'day': day, 'items': items.map((i) => i.toJson()).toList(), if (light) 'light': true};
}

class FoodEntry {
  final String m, ad; // m: öğün anahtarı (bkz. meals)
  final double kcal, p, k, y, q; // porsiyon başına değerler, q: porsiyon sayısı

  /// Gramla girildiyse gösterim metni (ör. "180 g"); porsiyonla girildiyse null.
  final String? amt;
  FoodEntry(this.m, this.ad, this.kcal, this.p, this.q, {this.k = 0, this.y = 0, this.amt});
  factory FoodEntry.fromJson(Map j) => FoodEntry('${j['m']}', '${j['ad']}', toD(j['kcal']), toD(j['p']), toD(j['q'] ?? 1),
      k: toD(j['k'] ?? 0), y: toD(j['y'] ?? 0), amt: j['amt'] as String?);
  Map toJson() => {'m': m, 'ad': ad, 'kcal': kcal, 'p': p, 'k': k, 'y': y, 'q': q, if (amt != null) 'amt': amt};
  FoodEntry toMeal(String meal) => FoodEntry(meal, ad, kcal, p, q, k: k, y: y, amt: amt);
  double get totalKcal => kcal * q;
  double get totalP => p * q;
  double get totalK => k * q;
  double get totalY => y * q;
}

class MealTemplate {
  final String ad;
  final List<FoodEntry> items;
  MealTemplate(this.ad, this.items);
  factory MealTemplate.fromJson(Map j) => MealTemplate('${j['ad']}', [for (final i in (j['items'] as List? ?? [])) FoodEntry.fromJson(i)]);
  Map toJson() => {'ad': ad, 'items': items.map((i) => i.toJson()).toList()};
  int get kcal => items.fold(0.0, (a, i) => a + i.totalKcal).round();
}

class Daily {
  int su;
  int kcal; // hızlı eklenen kalori (yemek seçmeden)
  List<FoodEntry> foods;
  Daily({this.su = 0, this.kcal = 0, List<FoodEntry>? foods}) : foods = foods ?? [];
  factory Daily.fromJson(Map j) =>
      Daily(su: toI(j['su'] ?? 0), kcal: toI(j['kcal'] ?? 0), foods: [for (final f in (j['foods'] as List? ?? [])) FoodEntry.fromJson(f)]);
  Map toJson() => {'su': su, 'kcal': kcal, if (foods.isNotEmpty) 'foods': foods.map((f) => f.toJson()).toList()};
  int get totalKcal => kcal + foods.fold(0.0, (a, f) => a + f.totalKcal).round();
  int get totalP => foods.fold(0.0, (a, f) => a + f.totalP).round();
  int get totalK => foods.fold(0.0, (a, f) => a + f.totalK).round();
  int get totalY => foods.fold(0.0, (a, f) => a + f.totalY).round();
}

class Reminders {
  bool ant, su, tarti;
  bool rapor, yedek; // Pazar akşamı haftalık rapor / yedek hatırlatması
  bool ogun, uyku, mola;
  int antH, antM, suStart, suEnd, suEvery, tartiH, tartiM;
  int ogunH, ogunM; // öğün kaydı hatırlatma saati
  int uykuH, uykuM; // yatma saati (hatırlatma 30 dk önce)
  int molaStart, molaEnd, molaEvery; // hafta içi hareket molası
  List<int> antDays; // 1 = Pazartesi … 7 = Pazar
  Reminders({
    this.ant = false,
    this.antH = 18,
    this.antM = 0,
    List<int>? antDays,
    this.su = false,
    this.suStart = 10,
    this.suEnd = 20,
    this.suEvery = 2,
    this.tarti = false,
    this.tartiH = 8,
    this.tartiM = 0,
    this.rapor = false,
    this.yedek = false,
    this.ogun = false,
    this.ogunH = 21,
    this.ogunM = 0,
    this.uyku = false,
    this.uykuH = 23,
    this.uykuM = 0,
    this.mola = false,
    this.molaStart = 10,
    this.molaEnd = 18,
    this.molaEvery = 2,
  }) : antDays = antDays ?? [1, 3, 5];
  factory Reminders.fromJson(Map j) {
    int i(String k, int d) => toI(j[k] ?? d);
    return Reminders(
      ant: j['ant'] == true,
      antH: i('antH', 18),
      antM: i('antM', 0),
      antDays: [for (final d in (j['antDays'] as List? ?? [1, 3, 5])) toI(d)],
      su: j['su'] == true,
      suStart: i('suStart', 10),
      suEnd: i('suEnd', 20),
      suEvery: i('suEvery', 2),
      tarti: j['tarti'] == true,
      tartiH: i('tartiH', 8),
      tartiM: i('tartiM', 0),
      rapor: j['rapor'] == true,
      yedek: j['yedek'] == true,
      ogun: j['ogun'] == true,
      ogunH: i('ogunH', 21),
      ogunM: i('ogunM', 0),
      uyku: j['uyku'] == true,
      uykuH: i('uykuH', 23),
      uykuM: i('uykuM', 0),
      mola: j['mola'] == true,
      molaStart: i('molaStart', 10),
      molaEnd: i('molaEnd', 18),
      molaEvery: i('molaEvery', 2),
    );
  }
  Map toJson() => {
        'ant': ant, 'antH': antH, 'antM': antM, 'antDays': antDays, 'su': su, 'suStart': suStart, 'suEnd': suEnd,
        'suEvery': suEvery, 'tarti': tarti, 'tartiH': tartiH, 'tartiM': tartiM, 'rapor': rapor, 'yedek': yedek,
        'ogun': ogun, 'ogunH': ogunH, 'ogunM': ogunM, 'uyku': uyku, 'uykuH': uykuH, 'uykuM': uykuM,
        'mola': mola, 'molaStart': molaStart, 'molaEnd': molaEnd, 'molaEvery': molaEvery,
      };
  bool get any => ant || su || tarti || rapor || yedek || ogun || uyku || mola;

  /// Yatma saatinden 30 dk önce (saat, dakika).
  (int, int) get uykuAlert {
    final m = (uykuH * 60 + uykuM - 30) % (24 * 60);
    return (m ~/ 60, m % 60);
  }
}

class Calc {
  final double w, tdee, bmi;
  final int kcal, protein, su;
  final String amac, bmiAd; // amac: ver | al | koru
  Calc(this.w, this.tdee, this.bmi, this.kcal, this.protein, this.su, this.amac, this.bmiAd);

  bool get gain => amac == 'al';

  /// Günlük hedefin kaç katından sonrası "fazla" sayılır: kilo alırken biraz aşmak sorun değil.
  double get overLimit => gain ? 1.25 : 1.1;

  /// Yağ: kalorinin ~%28'i; karbonhidrat: protein ve yağdan kalan.
  int get fat => (kcal * .28 / 9).round();
  int get carb => math.max(0, (kcal - protein * 4 - fat * 9) / 4).round();
}

class LastPerf {
  final String d;
  final List<WSet> sets;
  LastPerf(this.d, this.sets);
}

class FinishResult {
  final int dur, sets;
  final double volume;
  final List<String> prs;
  FinishResult(this.dur, this.sets, this.volume, this.prs);
}

/// Açılışta kayıtlarda bulunan sorun (bkz. [Store.load]).
class LoadIssue {
  /// Okunamadığı için atlanan kayıt sayısı.
  final int skipped;

  /// Ana kayıt hiç okunamadı; bu günün otomatik kopyası yüklendi.
  final String? restoredFrom;

  /// Ana kayıt okunamadı ve kullanılabilecek bir kopya da yoktu.
  final bool lost;
  const LoadIssue({this.skipped = 0, this.restoredFrom, this.lost = false});
}

class Store extends ChangeNotifier {
  static const _key = 'fittakip_v1';

  /// Sorunsuz açılan son günün kopyası ve tarihi; ana kayıt bozulursa buradan dönülür.
  static const _prevKey = 'fittakip_v1_kopya', _prevDayKey = 'fittakip_v1_kopya_gun';

  /// Okunamayan verinin olduğu gibi saklanan hali (üzerine yazılıp kaybolmasın).
  static const _badKey = 'fittakip_v1_bozuk';
  final SharedPreferences _prefs;

  Profile? profile;
  List<WeightEntry> weights = [];
  List<Measure> measures = [];
  List<Workout> workouts = [];

  /// Kardiyo / yürüyüş kayıtları.
  List<Cardio> cardio = [];
  Active? active;
  Map<String, Daily> daily = {};

  /// Günlük toparlanma kayıtları: tarih -> uyku, ağrı, enerji.
  Map<String, Recovery> recovery = {};
  String program = 'salon';
  int nextDay = 0;

  /// Kullanıcının kendi haftalık planı: 0 = Pazartesi … 6 = Pazar; null = dinlenme günü.
  List<PlanDay?> myPlan = List.filled(7, null);

  /// Setler arası dinlenme sayacı (sn).
  int restSec = 90;

  /// Tanıtım sayfaları görüldü mü; kapatılan sekme ipuçları.
  bool introSeen = false;
  Set<String> tipsSeen = {};

  /// Kilo hedefi: hedef tarihi (isteğe bağlı), hedefin başladığı gün ve eski hedefler.
  String? goalDate, goalStart;
  List<GoalRec> goalHistory = [];

  /// "Yenilikler" penceresinin en son gösterildiği sürüm.
  String? lastVersion;
  List<Food> customFoods = [];
  Set<String> favorites = {}; // yemek adları
  List<MealTemplate> templates = [];
  Reminders reminders = Reminders();

  /// Kazanılan rozetler: rozet id -> kazanıldığı tarih
  Map<String, String> badges = {};

  /// Son yedek alınan gün (yyyy-MM-dd); hiç alınmadıysa null.
  String? lastBackup;

  /// Yedek hatırlatmasının "Sonra" denerek ertelendiği gün.
  String? backupSnooze;

  // Kalıcı olmayan arayüz durumu
  int tab = 0;
  int restEnd = 0;

  /// Açılışta bulunan veri sorunu; kullanıcıya bir kez gösterilir.
  LoadIssue? loadIssue;
  int _skipped = 0;

  /// Mağazada bekleyen yeni sürüm (bkz. guncelleme.dart).
  UpdateInfo? pendingUpdate;

  /// Güncelleme penceresinin en son gösterildiği sürüm ve gün.
  String? updateAskedId, updateAskedDay;

  void setUpdate(UpdateInfo? u) {
    if (u?.id == pendingUpdate?.id) return;
    pendingUpdate = u;
    notifyListeners();
  }

  /// Pencere şimdi gösterilsin mi? Aynı sürüm için en çok 3 günde bir, antrenman sırasında hiç.
  bool get askUpdate {
    final u = pendingUpdate;
    if (u == null || active != null) return false;
    return updateAskedId != u.id || updateAskedDay == null || daysBetween(updateAskedDay!, today()) >= 3;
  }

  void markUpdateAsked() {
    updateAskedId = pendingUpdate?.id;
    updateAskedDay = today();
    saveQuiet();
  }

  /// Henüz kullanıcıya duyurulmamış yeni rozetler
  final List<String> newBadges = [];

  /// Henüz duyurulmamış, yeni ulaşılan ara hedefler (kg)
  final List<double> newMilestones = [];

  Store._(this._prefs);

  static Future<Store> load() async {
    final s = Store._(await SharedPreferences.getInstance());
    final raw = s._prefs.getString(_key) ?? (demoMode ? demoJson() : null);
    if (raw != null) await s._open(raw);
    s._syncBadges(announce: false); // eski veriden gelen rozetleri sessizce işle
    return s;
  }

  /// Kaydı açar. Bozuk kısım varsa ham veri önce kenara alınır, sonra kurtarılabilen
  /// her şey yüklenir; hiç okunamıyorsa son sağlam kopyaya dönülür.
  Future<void> _open(String raw) async {
    if (_tryRead(raw)) {
      if (_skipped > 0) {
        await _quarantine(raw);
        loadIssue = LoadIssue(skipped: _skipped);
      } else if (profile != null && _prefs.getString(_prevDayKey) != today()) {
        await _prefs.setString(_prevKey, raw);
        await _prefs.setString(_prevDayKey, today());
      }
      return;
    }
    await _quarantine(raw);
    final prev = _prefs.getString(_prevKey);
    if (prev != null && _tryRead(prev)) {
      loadIssue = LoadIssue(restoredFrom: _prefs.getString(_prevDayKey) ?? today());
      return;
    }
    _fromJson({});
    loadIssue = const LoadIssue(lost: true);
  }

  bool _tryRead(String raw) {
    try {
      _fromJson(jsonDecode(raw) as Map);
      return true;
    } catch (e) {
      debugPrint('Kayıt okunamadı: $e');
      return false;
    }
  }

  Future<void> _quarantine(String raw) async {
    // Daha önce saklanan kopya daha kapsamlıysa onu koru
    if ((_prefs.getString(_badKey)?.length ?? 0) < raw.length) await _prefs.setString(_badKey, raw);
  }

  /// Saklanan okunamamış veri (yoksa null).
  String? get damagedCopy => _prefs.getString(_badKey);
  void discardDamagedCopy() {
    _prefs.remove(_badKey);
    notifyListeners();
  }

  /// Listeyi okur; bozuk öğeyi atlar ve sayar.
  List<T> _list<T extends Object>(Object? raw, T? Function(Map m) f) {
    final out = <T>[];
    if (raw != null && raw is! List) _skipped++;
    for (final x in raw is List ? raw : const []) {
      T? v;
      try {
        v = x is Map ? f(x) : null;
      } catch (_) {/* aşağıda sayılır */}
      v == null ? _skipped++ : out.add(v);
    }
    return out;
  }

  T? _one<T extends Object>(Object? raw, T Function(Map m) f) {
    if (raw == null) return null;
    try {
      if (raw is Map) return f(raw);
    } catch (_) {/* aşağıda sayılır */}
    _skipped++;
    return null;
  }

  void _syncBadges({required bool announce}) {
    if (profile == null) return;
    for (final b in evaluateBadges(this)) {
      if (b.done && !badges.containsKey(b.def.id)) {
        badges[b.def.id] = today();
        if (announce) newBadges.add(b.def.id);
      }
    }
  }

  /// Kaydı okur. Tek bir bozuk öğe diğerlerini düşürmez; atlananlar [_skipped] ile sayılır.
  void _fromJson(Map j) {
    _skipped = 0;
    String? day(Object? v) => v is String && validIso(v) ? v : null;
    profile = _one(j['profile'], (m) {
      final p = Profile.fromJson(m);
      if (p.boy < 50 || p.kilo < 20 || p.hedef < 20 || p.yas < 1) throw const FormatException('profil');
      return p;
    });
    weights = _list(j['weights'], (w) {
      final e = WeightEntry('${w['d']}', toD(w['kg']));
      return validIso(e.d) && e.kg > 0 ? e : null;
    })
      ..sort((a, b) => a.d.compareTo(b.d));
    measures = _list(j['measures'], (m) => day(m['d']) == null ? null : Measure.fromJson(m));
    workouts = _list(j['workouts'], (w) => day(w['d']) == null ? null : Workout.fromJson(w));
    cardio = _list(j['cardio'], (c) => day(c['d']) == null ? null : Cardio.fromJson(c))..sort((a, b) => a.d.compareTo(b.d));
    active = _one(j['active'], (m) => Active.fromJson(m)..items.removeWhere((i) => !exById.containsKey(i.ex)));
    daily = {};
    final dm = j['daily'];
    for (final e in (dm is Map ? dm : const {}).entries) {
      final k = '${e.key}';
      final d = validIso(k) ? _one(e.value ?? const {}, _readDaily) : null;
      if (d != null) {
        daily[k] = d;
      } else if (!validIso(k)) {
        _skipped++;
      }
    }
    if (dm != null && dm is! Map) _skipped++;
    recovery = {};
    for (final r in _list(j['recovery'], (m) => day(m['d']) == null ? null : Recovery.fromJson(m))) {
      recovery[r.d] = r;
    }
    _dayJson.clear();
    _foodMap = null;
    final mp = j['myPlan'] is List ? j['myPlan'] as List : const [];
    myPlan = [for (var i = 0; i < 7; i++) i < mp.length ? _one(mp[i], PlanDay.fromJson) : null];
    myPlan = [for (final d in myPlan) d != null && d.ex.isNotEmpty ? d : null];
    program = programs.containsKey(j['program']) || (j['program'] == myPlanKey && hasMyPlan) ? j['program'] : 'salon';
    nextDay = toI(j['nextDay'] ?? 0);
    restSec = toI(j['restSec'] ?? 90).clamp(15, 600);
    introSeen = j['introSeen'] == true;
    tipsSeen = _strings(j['tipsSeen']).toSet();
    goalDate = day(j['goalDate']);
    goalStart = day(j['goalStart']);
    goalHistory = _list(j['goalHistory'], (g) => day(g['from']) == null || day(g['to']) == null ? null : GoalRec.fromJson(g));
    lastVersion = j['lastVersion'] is String ? j['lastVersion'] : null;
    customFoods = _list(j['customFoods'], Food.fromJson);
    favorites = _strings(j['favorites']).toSet();
    templates = _list(j['templates'], MealTemplate.fromJson);
    reminders = _one(j['reminders'], Reminders.fromJson) ?? Reminders();
    badges = {
      if (j['badges'] is Map)
        for (final e in (j['badges'] as Map).entries)
          if (validIso('${e.value}')) '${e.key}': '${e.value}',
    };
    lastBackup = day(j['lastBackup']);
    backupSnooze = day(j['backupSnooze']);
    updateAskedId = j['updateAskedId'] is String ? j['updateAskedId'] : null;
    updateAskedDay = day(j['updateAskedDay']);
  }

  /// Son yüklemede atlanan bozuk kayıt sayısı.
  int get skippedRecords => _skipped;

  static List<String> _strings(Object? v) => [if (v is List) for (final x in v) '$x'];

  /// Günün kaydı; içindeki bozuk yemek atlanır, gün kaybolmaz.
  Daily _readDaily(Map m) => Daily(su: toI(m['su'] ?? 0), kcal: toI(m['kcal'] ?? 0), foods: _list(m['foods'], FoodEntry.fromJson));

  Map toJson() => {
        ..._head(),
        'workouts': workouts.map((w) => w.toJson()).toList(),
        'daily': daily.map((k, v) => MapEntry(k, v.toJson())),
      };

  /// Zamanla büyüyen antrenman ve gün kayıtları dışındaki her şey.
  Map _head() => {
        'profile': profile?.toJson(),
        'weights': weights.map((w) => w.toJson()).toList(),
        'measures': measures.map((m) => m.toJson()).toList(),
        'cardio': cardio.map((c) => c.toJson()).toList(),
        'recovery': recovery.values.map((r) => r.toJson()).toList(),
        'active': active?.toJson(),
        'program': program,
        'nextDay': nextDay,
        'myPlan': [for (final d in myPlan) d?.toJson()],
        'restSec': restSec,
        'introSeen': introSeen,
        'tipsSeen': tipsSeen.toList(),
        'goalDate': goalDate,
        'goalStart': goalStart,
        'goalHistory': goalHistory.map((g) => g.toJson()).toList(),
        'lastVersion': lastVersion,
        'customFoods': customFoods.map((f) => f.toJson()).toList(),
        'favorites': favorites.toList(),
        'templates': templates.map((t) => t.toJson()).toList(),
        'reminders': reminders.toJson(),
        'badges': badges,
        'lastBackup': lastBackup,
        'backupSnooze': backupSnooze,
        'updateAskedId': updateAskedId,
        'updateAskedDay': updateAskedDay,
      };

  void markBackup() => update(() {
        lastBackup = today();
        backupSnooze = null;
      });

  /// Hatırlatmayı bir hafta erteler; yedek alınmış saymaz.
  void snoozeBackup() => update(() => backupSnooze = today());

  /// Yedek hatırlatması gösterilsin mi? Hiç yedek yoksa 3 günlük kayıttan sonra,
  /// varsa son yedekten 7 gün sonra.
  bool get backupDue {
    if (profile == null) return false;
    if (backupSnooze != null && daysBetween(backupSnooze!, today()) < 7) return false;
    if (lastBackup != null) return daysBetween(lastBackup!, today()) >= 7;
    final first = [
      ...weights.map((w) => w.d),
      ...workouts.map((w) => w.d),
      ...daily.keys,
    ].fold<String?>(null, (a, d) => a == null || d.compareTo(a) < 0 ? d : a);
    return first != null && daysBetween(first, today()) >= 3;
  }

  String exportJson() => const JsonEncoder.withIndent(' ').convert(toJson());

  /// Geçersizse false döner, mevcut veriye dokunmaz.
  bool importJson(String raw) {
    final before = jsonEncode(toJson());
    try {
      final j = jsonDecode(raw);
      if (j is! Map || j['profile'] is! Map || j['weights'] is! List || j['workouts'] is! List) return false;
      final seen = introSeen, ver = lastVersion;
      _fromJson(j);
      if (profile == null) throw const FormatException('profil');
      introSeen = introSeen || seen; // eski yedekten dönünce tanıtımı tekrar gösterme
      lastVersion = ver ?? lastVersion; // yenilikleri yedek yüzünden tekrar gösterme
      tab = 0;
      restEnd = 0;
      _syncBadges(announce: false);
      _commit();
      flush();
      return true;
    } catch (_) {
      _fromJson(jsonDecode(before));
      return false;
    }
  }

  void _commit() {
    _syncBadges(announce: true);
    saveQuiet();
    notifyListeners();
  }

  /// Değişiklikler bu kadar biriktirilip birlikte yazılır; her dokunuşta tüm veriyi
  /// yazmak bir yıllık kayıtta takılmaya yol açıyordu. Testlerde sıfır.
  static Duration saveDelay = const Duration(milliseconds: 350);
  Timer? _saveTimer;

  /// Arayüzü yeniden çizmeden kaydeder (yazarken kullanılır).
  void saveQuiet() {
    if (saveDelay == Duration.zero) {
      flush();
    } else {
      _saveTimer ??= Timer(saveDelay, flush);
    }
  }

  /// Bekleyen değişikliği hemen yazar (uygulama arka plana geçerken de çağrılır).
  Future<void> flush() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    await _prefs.setString(_key, _encode());
  }

  // Eski günler ve antrenmanlar değişmediği için metinleri saklanır; yalnızca değişen yeniden yazılır.
  final _dayJson = <String, String>{};
  final _workoutJson = Expando<String>();

  String _encode() {
    final head = jsonEncode(_head());
    final ws = workouts.map((w) => _workoutJson[w] ??= jsonEncode(w.toJson())).join(',');
    final t = today();
    final ds = daily.entries.map((e) {
      final v = e.key == t ? jsonEncode(e.value.toJson()) : (_dayJson[e.key] ??= jsonEncode(e.value.toJson()));
      return '"${e.key}":$v';
    }).join(',');
    return '${head.substring(0, head.length - 1)},"workouts":[$ws],"daily":{$ds}}';
  }

  /// Dinlenme sayacının biteceği an (ms); 0 = sayaç yok.
  void setRestEnd(int ms) {
    restEnd = ms;
    notifyListeners();
  }

  void update(VoidCallback fn) {
    fn();
    _commit();
  }

  void setTab(int t) {
    tab = t;
    notifyListeners();
  }

  void reset() {
    profile = null;
    weights = [];
    measures = [];
    workouts = [];
    cardio = [];
    active = null;
    daily = {};
    recovery = {};
    _dayJson.clear();
    _foodMap = null;
    program = 'salon';
    nextDay = 0;
    myPlan = List.filled(7, null);
    restSec = 90;
    introSeen = false;
    tipsSeen = {};
    goalDate = null;
    goalStart = null;
    goalHistory = [];
    newMilestones.clear();
    customFoods = [];
    favorites = {};
    templates = [];
    reminders = Reminders();
    badges = {};
    lastBackup = null;
    backupSnooze = null;
    loadIssue = null;
    newBadges.clear();
    tab = 0;
    restEnd = 0;
    for (final k in [_prevKey, _prevDayKey, _badKey]) {
      _prefs.remove(k); // "tüm veriyi sil" kopyaları da siler
    }
    _commit();
    flush();
  }

  // ---------- Hesaplar ----------
  double? get currentWeight => weights.isNotEmpty ? weights.last.kg : profile?.kilo;

  Calc calc() {
    final p = profile!, w = currentWeight!;
    final bmr = 10 * w + 6.25 * p.boy - 5 * p.yas + (p.cins == 'e' ? 5 : -161);
    final tdee = bmr * p.akt;
    final amac = p.hedef < w - 0.5 ? 'ver' : (p.hedef > w + 0.5 ? 'al' : 'koru');
    var kcal = amac == 'ver' ? tdee - 450 : (amac == 'al' ? tdee + 250 : tdee);
    if (amac == 'koru' && p.odak == 'guc') kcal += 100;
    kcal = math.max(kcal, p.cins == 'e' ? 1500 : 1200);
    final bmi = w / math.pow(p.boy / 100, 2);
    final bmiAd = bmi < 18.5 ? 'Zayıf' : bmi < 25 ? 'Normal' : bmi < 30 ? 'Fazla kilolu' : 'Obez';
    return Calc(w, tdee, bmi, (kcal / 10).round() * 10, (w * (odaklar[p.odak]?.protein ?? 1.6)).round(), (w * 35 / 250).round(), amac, bmiAd);
  }

  LastPerf? lastPerf(String id) {
    for (var i = workouts.length - 1; i >= 0; i--) {
      for (final it in workouts[i].items) {
        if (it.ex == id && it.sets.isNotEmpty) return LastPerf(workouts[i].d, it.sets);
      }
    }
    return null;
  }

  int weekCount() {
    final ws = weekStart(today());
    return workouts.where((w) => w.d.compareTo(ws) >= 0).length;
  }

  /// Son 28 gündeki kilo değişimi, kg/hafta.
  double? rate() {
    final t = today();
    final a = weights.where((x) => daysBetween(x.d, t) <= 28).toList();
    if (a.length < 2) return null;
    final dd = daysBetween(a.first.d, a.last.d);
    if (dd < 7) return null;
    return (a.last.kg - a.first.kg) / dd * 7;
  }

  // ---------- Kardiyo ----------
  List<Cardio> cardioOn(String d) => cardio.where((c) => c.d == d).toList();

  /// O gün kardiyoyla yakılan tahmini kalori.
  int burned(String d) => cardio.where((c) => c.d == d).fold(0, (a, c) => a + c.kcal);

  /// O günün kalori hedefi: temel hedef + yakılanın [cardioEatBack] kadarı.
  int kcalGoal([String? d]) => calc().kcal + (burned(d ?? today()) * cardioEatBack).round();

  /// `ws` (pazartesi) haftasındaki kardiyo dakikası; verilmezse bu hafta.
  int cardioMinutes([String? ws]) {
    final from = ws ?? weekStart(today());
    final to = iso(parseIso(from).add(const Duration(days: 7)));
    return cardio.where((c) => c.d.compareTo(from) >= 0 && c.d.compareTo(to) < 0).fold(0, (a, c) => a + c.dk);
  }

  /// Antrenman ya da kardiyo yapılan en son gün.
  String? get lastActiveDay {
    final ds = [...workouts.map((w) => w.d), ...cardio.map((c) => c.d)];
    return ds.isEmpty ? null : ds.reduce((a, b) => a.compareTo(b) > 0 ? a : b);
  }

  void addCardio(String d, String type, int dk, {double? km, int? kcal}) => update(() {
        var id = DateTime.now().millisecondsSinceEpoch;
        while (cardio.any((c) => c.id == id)) {
          id++;
        }
        cardio.add(Cardio(id, d, type, dk, kcal ?? cardioKcal(type, dk, currentWeight ?? 70), km: km));
        cardio.sort((a, b) => a.d.compareTo(b.d));
      });

  void removeCardio(int id) => update(() => cardio.removeWhere((c) => c.id == id));

  Daily get todayDaily => dailyFor(today());
  Daily dailyFor(String d) {
    _dayJson.remove(d); // değişecek
    return daily.putIfAbsent(d, () => Daily());
  }

  /// `weekStart` haftasında hedefi tutturdu mu?
  bool weekMet(String ws) {
    final end = iso(parseIso(ws).add(const Duration(days: 7)));
    return workouts.where((w) => w.d.compareTo(ws) >= 0 && w.d.compareTo(end) < 0).length >= profile!.gun;
  }

  /// Üst üste hedefi tutturulan hafta sayısı. Bu hafta henüz bitmediği için
  /// tutturulmadıysa seriyi bozmaz.
  int weekStreak() {
    if (profile == null) return 0;
    var d = parseIso(weekStart(today()));
    var n = 0;
    if (weekMet(iso(d))) n++;
    while (true) {
      d = d.subtract(const Duration(days: 7));
      if (!weekMet(iso(d))) break;
      n++;
    }
    return n;
  }

  int bestWeekStreak() {
    if (workouts.isEmpty || profile == null) return 0;
    var d = parseIso(weekStart(workouts.map((w) => w.d).reduce((a, b) => a.compareTo(b) < 0 ? a : b)));
    final end = parseIso(weekStart(today()));
    var best = 0, cur = 0;
    while (!d.isAfter(end)) {
      cur = weekMet(iso(d)) ? cur + 1 : 0;
      best = math.max(best, cur);
      d = d.add(const Duration(days: 7));
    }
    return best;
  }

  /// Kendi eklediklerin + hazır liste. Kendi eklediğin aynı isimdeki hazırı gölgeler.
  List<Food> get allFoods {
    final mine = {for (final f in customFoods) f.ad};
    return [...customFoods, ...foods.where((f) => !mine.contains(f.ad))];
  }

  Map<String, Food>? _foodMap;
  Food? findFood(String ad) => (_foodMap ??= {for (final f in allFoods.reversed) f.ad: f})[ad];

  /// Son kullanılan yemekler (en yeni önce, tekrarsız).
  List<Food> recentFoods([int n = 8]) {
    final seen = <String>{}, out = <Food>[];
    final keys = daily.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final k in keys) {
      for (final f in daily[k]!.foods.reversed) {
        if (seen.add(f.ad)) {
          out.add(findFood(f.ad) ?? Food(f.ad, 'Benim', '1 porsiyon', 0, f.kcal, f.p, f.k, f.y));
        }
        if (out.length >= n) return out;
      }
    }
    return out;
  }

  void addFood(String d, FoodEntry e) => update(() => dailyFor(d).foods.add(e));

  /// Silme işlemleri, geri almak için çağrılacak işlevi döner.
  VoidCallback removeFood(String d, FoodEntry e) {
    final i = daily[d]?.foods.indexOf(e) ?? -1;
    if (i < 0) return () {};
    update(() => dailyFor(d).foods.removeAt(i));
    return () => update(() {
          final l = dailyFor(d).foods;
          l.insert(math.min(i, l.length), e);
        });
  }

  void addCustomFood(Food f) => update(() {
        customFoods.removeWhere((x) => x.ad == f.ad || (f.barcode != null && x.barcode == f.barcode));
        customFoods.add(f.withKat('Benim'));
        _foodMap = null;
      });
  void removeCustomFood(String ad) => update(() {
        customFoods.removeWhere((x) => x.ad == ad);
        favorites.remove(ad);
        _foodMap = null;
      });
  Food? foodByBarcode(String code) => customFoods.where((f) => f.barcode == code).firstOrNull;

  void toggleFavorite(String ad) => update(() => favorites.contains(ad) ? favorites.remove(ad) : favorites.add(ad));

  void saveTemplate(String ad, List<FoodEntry> items) => update(() {
        templates.removeWhere((t) => t.ad == ad);
        templates.add(MealTemplate(ad, [for (final i in items) i.toMeal('')]));
      });
  void deleteTemplate(String ad) => update(() => templates.removeWhere((t) => t.ad == ad));
  void applyTemplate(String d, String meal, MealTemplate t) => update(() => dailyFor(d).foods.addAll(t.items.map((i) => i.toMeal(meal))));

  /// `from` gününün `meal` öğününü `to` gününe kopyalar; kopyalanan sayıyı döner.
  int copyMeal(String from, String to, String meal) {
    final src = daily[from]?.foods.where((f) => f.m == meal).toList() ?? [];
    if (src.isNotEmpty) update(() => dailyFor(to).foods.addAll(src.map((f) => f.toMeal(meal))));
    return src.length;
  }

  // ---------- Antrenman planı ----------
  static const myPlanKey = 'benim';

  bool get hasMyPlan => myPlan.any((d) => d != null && d.ex.isNotEmpty);
  bool get usingMyPlan => program == myPlanKey;

  /// Kendi planındaki antrenman günleri (1 = Pazartesi … 7 = Pazar).
  List<int> get myPlanDays => [for (var i = 0; i < 7; i++) if (myPlan[i] != null && myPlan[i]!.ex.isNotEmpty) i + 1];

  /// Seçili program; kendi plan seçiliyse haftanın günlerine göre kurulur.
  Program get currentProgram {
    if (!usingMyPlan || !hasMyPlan) return programs[usingMyPlan ? 'salon' : program]!;
    final days = myPlanDays;
    return Program(
      '',
      'Benim planım (haftada ${days.length} gün)',
      'Boş bıraktığın günler dinlenme günü. Planı istediğin zaman düzenleyebilirsin.',
      [
        for (final d in days)
          ProgDay(myPlan[d - 1]!.ad.trim().isEmpty ? gunUzun[d - 1] : myPlan[d - 1]!.ad.trim(),
              [for (final e in myPlan[d - 1]!.ex) ProgEx(e.id, e.sets, e.reps)]),
      ],
      wd: days,
    );
  }

  /// Sıradaki antrenman günü (currentProgram.gun içindeki sıra). Kendi planda bugünden
  /// itibaren ilk plan günü; bugün antrenman yapıldıysa bir sonraki.
  int nextIndex([DateTime? now]) {
    final pr = currentProgram;
    if (pr.wd == null) return nextDay % pr.gun.length;
    final n = now ?? DateTime.now();
    final doneToday = workouts.any((w) => w.d == iso(n));
    for (var k = doneToday ? 1 : 0; k <= 7; k++) {
      final i = pr.wd!.indexOf((n.weekday - 1 + k) % 7 + 1);
      if (i >= 0) return i;
    }
    return 0;
  }

  /// Gün etiketi: kendi planda "Çar · Bacak", hazır programda "Gün A".
  String dayLabel(Program pr, int i) => pr.wd == null ? pr.gun[i].ad : '${gunKisa[pr.wd![i] - 1]} · ${pr.gun[i].ad}';

  /// Kendi planı kaydeder ve seçer; haftalık hedef ve antrenman hatırlatıcısı günleri plandan alınır.
  /// Planda hiç antrenman günü yoksa false döner.
  bool saveMyPlan(List<PlanDay?> plan) {
    final clean = [for (var i = 0; i < 7; i++) i < plan.length && plan[i] != null && plan[i]!.ex.isNotEmpty ? plan[i]!.copy() : null];
    if (!clean.any((d) => d != null)) return false;
    myPlan = clean;
    program = myPlanKey;
    _syncPlanGoal();
    _commit();
    return true;
  }

  void _syncPlanGoal() {
    final days = myPlanDays;
    if (days.isEmpty) return;
    profile?.gun = days.length;
    reminders.antDays = [...days];
  }

  /// Program değiştirir. Kendi plan henüz yoksa false döner (önce plan kurulmalı).
  bool selectProgram(String key) {
    if (key == myPlanKey && !hasMyPlan) return false;
    if (key != myPlanKey && !programs.containsKey(key)) return false;
    program = key;
    nextDay = 0;
    if (key == myPlanKey) _syncPlanGoal();
    _commit();
    return true;
  }

  void setRestSec(int sec) => update(() => restSec = sec.clamp(15, 600));

  void dismissTip(String id) => update(() => tipsSeen.add(id));

  // ---------- İşlemler ----------
  void saveProfile(Profile p, {String? place}) {
    final first = profile == null;
    if (first) {
      if (place != null) program = place;
      weights = [WeightEntry(today(), p.kilo)];
      goalStart = today();
    }
    profile = p;
    if (usingMyPlan) _syncPlanGoal(); // kendi planda haftalık hedef plandan gelir
    _commit();
  }

  void addWeight(String d, double kg) {
    final before = profile == null ? <double>{} : {for (final m in milestones()) if (m.done) m.kg};
    weights.removeWhere((x) => x.d == d);
    weights.add(WeightEntry(d, kg));
    weights.sort((a, b) => a.d.compareTo(b.d));
    if (profile != null) {
      newMilestones.addAll([for (final m in milestones()) if (m.done && !before.contains(m.kg)) m.kg]);
    }
    _commit();
  }

  VoidCallback removeWeight(String d) {
    final old = weights.where((x) => x.d == d).firstOrNull;
    if (old == null) return () {};
    update(() => weights.remove(old));
    return () {
      if (weights.any((x) => x.d == d)) return; // bu arada aynı güne yeni kayıt girilmiş
      update(() => weights
        ..add(old)
        ..sort((a, b) => a.d.compareTo(b.d)));
    };
  }

  void addMeasure(Map<String, double> v) {
    final d = today();
    final i = measures.indexWhere((m) => m.d == d);
    if (i >= 0) {
      measures[i] = Measure(d, {...measures[i].v, ...v});
    } else {
      measures.add(Measure(d, v));
      measures.sort((a, b) => a.d.compareTo(b.d));
    }
    _commit();
  }

  VoidCallback removeMeasure(String d) {
    final old = measures.where((m) => m.d == d).firstOrNull;
    if (old == null) return () {};
    update(() => measures.remove(old));
    return () {
      if (measures.any((m) => m.d == d)) return;
      update(() => measures
        ..add(old)
        ..sort((a, b) => a.d.compareTo(b.d)));
    };
  }

  /// [light]: toparlanma düşükse her hareketten bir set az ve ~%10 hafif.
  void startWorkout(int day, {bool light = false}) {
    final pr = currentProgram;
    var name = 'Serbest antrenman';
    var items = <AItem>[];
    if (day >= pr.gun.length) day = -1;
    if (day >= 0) {
      final g = pr.gun[day];
      name = pr.kisa.isEmpty ? g.ad : '${pr.kisa} ${g.ad}';
      items = [
        for (final e in g.ex)
          () {
            final n = light && e.sets > 1 ? e.sets - 1 : e.sets;
            return AItem(e.id, [n, e.reps], List.generate(n, (j) => ASet(kg: _prefillKg(e.id, j, light: light))));
          }()
      ];
    }
    active = Active(DateTime.now().millisecondsSinceEpoch, name, day, items, light: light);
    tab = 1;
    _commit();
  }

  String _prefillKg(String id, int j, {bool light = false}) {
    final lp = lastPerf(id);
    if (lp == null) return '';
    var kg = lp.sets[math.min(j, lp.sets.length - 1)].kg;
    if (light && kg > 0) kg = math.max(0.5, (kg * .9 * 2).floor() / 2);
    return kg > 0 ? f1(kg) : '';
  }

  void addExercise(String id) => update(() => active!.items.add(AItem(id, null, List.generate(3, (_) => ASet(kg: _prefillKg(id, 0))))));

  VoidCallback removeExercise(AItem it) {
    final a = active, i = a?.items.indexOf(it) ?? -1;
    if (a == null || i < 0) return () {};
    update(() => a.items.removeAt(i));
    return () {
      if (identical(active, a)) update(() => a.items.insert(math.min(i, a.items.length), it));
    };
  }

  VoidCallback removeLastSet(AItem it) {
    final a = active, old = it.sets.last;
    update(() => it.sets.removeLast());
    return () {
      if (identical(active, a)) update(() => it.sets.add(old));
    };
  }

  /// Seti tamamlar/geri alır. Tekrar boşsa hedef tekrar yazılır; hedef de yoksa false döner.
  bool toggleSet(AItem it, ASet s) {
    if (!s.done && (parseNum(s.reps) ?? 0) <= 0) {
      if (it.t == null) return false;
      s.reps = '${it.t![1]}';
    }
    s.done = !s.done;
    if (s.done) restEnd = DateTime.now().millisecondsSinceEpoch + restSec * 1000;
    _commit();
    return true;
  }

  /// Geçen sefer tüm setler hedef tekrarda bittiyse denenebilecek ağırlık; yoksa null.
  double? suggestKg(AItem it) {
    final lp = lastPerf(it.ex), t = it.t;
    if (lp == null || t == null || lp.sets.length < t[0] || (active?.light ?? false)) return null;
    final kg = lp.sets.map((x) => x.kg).reduce(math.max);
    if (kg <= 0 || !lp.sets.every((x) => x.reps >= t[1])) return null;
    return kg + (kg < 20 ? 1 : 2.5);
  }

  /// Bu harekette bugüne kadar kaldırılan en yüksek ağırlık.
  double bestKg(String ex) {
    var best = 0.0;
    for (final w in workouts) {
      for (final i in w.items.where((i) => i.ex == ex)) {
        for (final x in i.sets) {
          best = math.max(best, x.kg);
        }
      }
    }
    return best;
  }

  void setRecovery(Recovery r) => update(() => recovery[r.d] = r);

  /// Hedef türünü ve seviyeyi seçer; önerilen programa geçer. [hedefKg] verilirse hedef kilo da değişir.
  void chooseGoal(String odak, int seviye, {double? hedefKg, String? programKey}) {
    final p = profile!;
    if (hedefKg != null && (hedefKg - p.hedef).abs() >= 0.05) setGoal(hedefKg, null);
    p.odak = odak;
    p.seviye = seviye;
    tipsSeen.add('hedefsec');
    if (programKey != null && programs.containsKey(programKey)) {
      program = programKey;
      nextDay = 0;
      p.gun = programs[programKey]!.haftada;
      reminders.antDays = defaultDays(p.gun);
    }
    _commit();
  }

  void cancelWorkout() {
    active = null;
    restEnd = 0;
    _commit();
  }

  /// Hiç tamamlanmış set yoksa null döner.
  FinishResult? finishWorkout() {
    final a = active!;
    final items = <WItem>[];
    for (final it in a.items) {
      final sets = [
        for (final s in it.sets)
          if (s.done && (parseNum(s.reps) ?? 0) > 0) WSet(math.max(0, parseNum(s.kg) ?? 0), parseNum(s.reps)!)
      ];
      if (sets.isNotEmpty) items.add(WItem(it.ex, sets));
    }
    if (items.isEmpty) return null;
    final prs = <String>[];
    for (final it in items) {
      final mx = it.sets.map((s) => s.kg).reduce(math.max);
      if (mx <= 0) continue;
      var old = 0.0;
      for (final w in workouts) {
        for (final i in w.items.where((i) => i.ex == it.ex)) {
          for (final s in i.sets) {
            old = math.max(old, s.kg);
          }
        }
      }
      if (old > 0 && mx > old) prs.add(exById[it.ex]?.ad ?? it.ex);
    }
    final dur = math.max(1, ((DateTime.now().millisecondsSinceEpoch - a.start) / 60000).round());
    final w = Workout(DateTime.now().millisecondsSinceEpoch, today(), a.name, dur, items);
    workouts.add(w);
    final pr = currentProgram;
    if (a.day >= 0 && pr.wd == null) nextDay = (a.day + 1) % pr.gun.length;
    active = null;
    restEnd = 0;
    _commit();
    return FinishResult(dur, w.setCount, w.volume, prs);
  }

  void deleteWorkout(int id) => update(() => workouts.removeWhere((w) => w.id == id));
}

import 'store.dart';
import 'util.dart';

/// Bitmiş (ya da yerine yenisi konmuş) bir kilo hedefi.
class GoalRec {
  final double start, hedef;
  final String from, to;
  final bool reached;
  const GoalRec(this.start, this.hedef, this.from, this.to, this.reached);
  Map toJson() => {'start': start, 'hedef': hedef, 'from': from, 'to': to, 'reached': reached};
  factory GoalRec.fromJson(Map j) => GoalRec(toD(j['start']), toD(j['hedef']), '${j['from']}', '${j['to']}', j['reached'] == true);
}

/// Bir ara hedef; [hit] ulaşıldığı gün (yoksa null).
class Milestone {
  final double kg;
  final String? hit;
  final bool last;
  const Milestone(this.kg, this.hit, {this.last = false});
  bool get done => hit != null;
}

/// [w] kilosu [target]'a ulaştı mı ([down]: kilo veriliyor).
bool reachedKg(double w, double target, bool down) => down ? w <= target + 0.05 : w >= target - 0.05;

/// Başlangıçtan hedefe ~3 kg'lık adımlar (en fazla 5), 0,5'e yuvarlı; son eleman hedefin kendisi.
List<double> milestoneValues(double start, double goal) {
  final diff = (goal - start).abs();
  if (diff < 1) return [goal];
  final n = (diff / 3).round().clamp(1, 5);
  final out = <double>[];
  for (var k = 1; k < n; k++) {
    final v = ((start + (goal - start) * k / n) * 2).round() / 2;
    if ((v - start).abs() >= 0.5 && (v - goal).abs() >= 0.5 && !out.contains(v)) out.add(v);
  }
  return [...out, goal];
}

extension Goals on Store {
  /// Kilo vermeye mi çalışıyor (başlangıç > hedef)?
  bool get goalDown => profile!.hedef < profile!.kilo;

  /// Hedef "kilonu koru" ise (fark 0,5 kg'dan az) ara hedef yok.
  bool get goalKeep => (profile!.hedef - profile!.kilo).abs() < 0.5;

  /// Şu anki hedefin başladığı gün.
  String get goalFrom => goalStart ?? (weights.isNotEmpty ? weights.first.d : today());

  List<Milestone> milestones() {
    final p = profile!;
    if (goalKeep) return const [];
    final from = goalFrom;
    final ws = weights.where((w) => w.d.compareTo(from) >= 0).toList();
    final vals = milestoneValues(p.kilo, p.hedef);
    return [
      for (var i = 0; i < vals.length; i++)
        Milestone(vals[i], ws.where((w) => reachedKg(w.kg, vals[i], goalDown)).firstOrNull?.d, last: i == vals.length - 1),
    ];
  }

  Milestone? get nextMilestone => milestones().where((m) => !m.done).firstOrNull;

  bool get goalReached => !goalKeep && reachedKg(currentWeight!, profile!.hedef, goalDown);

  /// Yeni hedef koyar. Hedef kilo değiştiyse eskisi geçmişe yazılır ve başlangıç bugünkü kilo olur.
  void setGoal(double kg, String? date) {
    final p = profile!;
    final w = currentWeight!;
    if ((kg - p.hedef).abs() >= 0.05) {
      goalHistory.add(GoalRec(p.kilo, p.hedef, goalFrom, today(), reachedKg(w, p.hedef, goalDown)));
      p.kilo = w;
      p.hedef = kg;
      goalStart = today();
    }
    goalDate = date;
    update(() {});
  }

  /// Tarihli hedefin hesabı; tarih yoksa null.
  GoalPlan? goalPlan([DateTime? now]) {
    final d = goalDate;
    if (d == null || goalKeep) return null;
    final t = iso(now);
    final w = currentWeight!, h = profile!.hedef;
    final left = daysBetween(t, d);
    final remain = h - w; // kilo verirken negatif
    final need = left > 0 ? remain / (left / 7) : remain;
    final r = rate();
    String? eta;
    if (r != null && r.abs() >= 0.05 && r.sign == remain.sign && !goalReached) {
      final days = (remain / r * 7).round();
      if (days < 3650) eta = iso(parseIso(t).add(Duration(days: days)));
    }
    final down = goalDown;
    final maxSafe = down ? (w * 0.01).clamp(0.5, 1.0) : 0.5;
    return GoalPlan(
      date: d,
      daysLeft: left,
      remain: remain.abs(),
      needPerWeek: need.abs(),
      ratePerWeek: r == null ? null : (down ? -r : r), // hedef yönünde pozitif
      eta: eta,
      unsafe: left > 0 && need.abs() > maxSafe + 0.001 && !goalReached,
      maxSafe: maxSafe,
    );
  }
}

class GoalPlan {
  final String date;
  final int daysLeft;
  final double remain, needPerWeek, maxSafe;

  /// Son 4 haftadaki hız, hedef yönünde pozitif (kg/hafta); yeterli veri yoksa null.
  final double? ratePerWeek;

  /// Bu hızla hedefe varış günü (tahmin).
  final String? eta;
  final bool unsafe;
  const GoalPlan(
      {required this.date,
      required this.daysLeft,
      required this.remain,
      required this.needPerWeek,
      required this.ratePerWeek,
      required this.eta,
      required this.unsafe,
      required this.maxSafe});

  bool get passed => daysLeft < 0;
  bool get onTrack => eta != null && eta!.compareTo(date) <= 0;
}

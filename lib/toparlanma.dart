import 'util.dart';

/// Antrenmandan önceki kısa yoklama: uyku (saat), kas ağrısı ve enerji (0 düşük … 2 yüksek).
class Recovery {
  final String d;
  final double uyku;
  final int agri, enerji;
  const Recovery(this.d, this.uyku, this.agri, this.enerji);
  factory Recovery.fromJson(Map j) =>
      Recovery('${j['d']}', toD(j['uyku']).clamp(0, 24).toDouble(), toI(j['agri']).clamp(0, 2), toI(j['enerji']).clamp(0, 2));
  Map toJson() => {'d': d, 'uyku': uyku, 'agri': agri, 'enerji': enerji};

  /// 0-100. Uyku 40, kas ağrısı 30, enerji 30 puan. Tıbbi bir ölçü değildir.
  int get puan => ((uyku / 8).clamp(0, 1) * 40 + const [30, 20, 5][agri] + const [5, 20, 30][enerji]).round();

  Readiness get durum => puan >= 75 ? Readiness.hazir : (puan >= 45 ? Readiness.hafif : Readiness.dinlen);
}

enum Readiness { hazir, hafif, dinlen }

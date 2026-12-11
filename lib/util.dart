const _ay = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

String iso([DateTime? d]) {
  d ??= DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String today() => iso();

DateTime parseIso(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]); // UTC: yaz saati kaymaları gün farkını bozmasın
}

/// Geçerli bir yyyy-MM-dd tarihi mi?
bool validIso(String s) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return false;
  return iso(parseIso(s)) == s; // 2026-02-31 gibi olmayan günleri ele
}

/// "14 Kas" (bu yıl değilse yıl eklenir).
String fd(String s) {
  final d = parseIso(s);
  return '${d.day} ${_ay[d.month - 1]}${d.year != DateTime.now().year ? ' ${d.year}' : ''}';
}

/// Tek ondalıklı, Türkçe virgüllü sayı.
String f1(num n) {
  final r = (n * 10).round() / 10;
  final s = r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
  return s.replaceAll('.', ',');
}

/// Binlik ayraçlı tam sayı: 12.500
String fint(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

int daysBetween(String a, String b) => parseIso(b).difference(parseIso(a)).inDays;

String weekStart(String s) {
  final d = parseIso(s);
  return iso(d.subtract(Duration(days: d.weekday - 1)));
}

/// "12,5" ya da "12.5" kabul eder; geçersizse null.
double? parseNum(String? v) {
  if (v == null) return null;
  final n = double.tryParse(v.trim().replaceAll(',', '.'));
  return n != null && n.isFinite ? n : null;
}

double toD(dynamic v) => v is num ? (v.isFinite ? v.toDouble() : 0) : (parseNum('$v') ?? 0);
int toI(dynamic v) => toD(v).round();

/// Saate göre selamlama.
String greeting([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h >= 5 && h < 11) return 'Günaydın';
  if (h >= 11 && h < 17) return 'İyi günler';
  if (h >= 17 && h < 22) return 'İyi akşamlar';
  return 'İyi geceler';
}

String mmss(int sec) => '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

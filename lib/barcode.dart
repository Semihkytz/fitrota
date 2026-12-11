import 'dart:convert';

import 'package:http/http.dart' as http;

import 'foods.dart';

class BarcodeResult {
  /// 100 g / 100 ml başına değerlerle ürün. Ürün bulunamadıysa ya da besin
  /// değeri yoksa null.
  final Food? food;

  /// Paketin üzerindeki porsiyon (g/ml), biliniyorsa.
  final double? serving;

  /// Ürün bulundu ama besin değerleri eksik.
  final bool noNutrition;
  final String? name;
  const BarcodeResult({this.food, this.serving, this.noNutrition = false, this.name});
}

class BarcodeException implements Exception {
  final String message;
  BarcodeException(this.message);
  @override
  String toString() => message;
}

const userAgent = 'FitRota/1.0 (Flutter app)';

/// Open Food Facts'te barkodu arar. Yalnızca barkod numarası gönderilir.
Future<BarcodeResult> lookupBarcode(String code, {http.Client? client}) async {
  final c = client ?? http.Client();
  final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {
    'fields': 'product_name,product_name_tr,brands,nutriments,serving_quantity,quantity,product_quantity_unit',
  });
  http.Response r;
  try {
    // HTTP başlıkları yalnızca ASCII olabilir (Türkçe karakter isteği düşürür).
    r = await c.get(uri, headers: {'User-Agent': userAgent}).timeout(const Duration(seconds: 12));
  } catch (_) {
    throw BarcodeException('Bağlantı kurulamadı. İnternetini kontrol et.');
  } finally {
    if (client == null) c.close();
  }
  if (r.statusCode == 404) return const BarcodeResult();
  if (r.statusCode != 200) throw BarcodeException('Ürün veritabanı şu an yanıt vermiyor (${r.statusCode}).');

  final Map j;
  try {
    j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
  } catch (_) {
    throw BarcodeException('Ürün bilgisi okunamadı.');
  }
  if (j['status'] != 1 || j['product'] is! Map) return const BarcodeResult();
  final p = j['product'] as Map;
  final n = (p['nutriments'] as Map?) ?? {};
  double? v(String k) {
    final x = n[k];
    if (x is num) return x.toDouble();
    return double.tryParse('${x ?? ''}'.replaceAll(',', '.'));
  }

  String s(Object? x) => '${x ?? ''}'.trim();
  var name = s(p['product_name_tr']).isNotEmpty ? s(p['product_name_tr']) : s(p['product_name']);
  final brand = s(p['brands']).split(',').first.trim();
  if (name.isEmpty) name = 'Ürün $code';
  if (brand.isNotEmpty && !name.toLowerCase().contains(brand.toLowerCase())) name = '$brand $name';

  var kcal = v('energy-kcal_100g');
  if (kcal == null) {
    final kj = v('energy-kj_100g') ?? v('energy_100g');
    if (kj != null) kcal = kj / 4.184;
  }
  if (kcal == null) return BarcodeResult(noNutrition: true, name: name);

  final unit = '${s(p['product_quantity_unit'])} ${s(p['quantity'])}'.toLowerCase();
  final ml = RegExp(r'\d\s*(ml|cl|l)\b').hasMatch(unit) || unit.trim().startsWith('ml');
  final serving = v('serving_quantity') ?? double.tryParse(s(p['serving_quantity']));

  return BarcodeResult(
    name: name,
    serving: serving != null && serving > 0 && serving < 2000 ? serving : null,
    food: Food(name, 'Benim', '100 ${ml ? 'ml' : 'g'}', 100, _r(kcal), _r(v('proteins_100g') ?? 0), _r(v('carbohydrates_100g') ?? 0),
        _r(v('fat_100g') ?? 0),
        ml: ml, barcode: code),
  );
}

double _r(double x) => (x * 10).round() / 10;

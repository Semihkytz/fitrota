/// Uygulama sürümü ve "Yenilikler" listesi. Her yeni sürümde pubspec'teki sürümle birlikte
/// buraya en üste bir giriş ekle.
const appVersion = '1.3.0';

const changelog = <(String, List<String>)>[
  ('1.3.0', [
    'Yeni tasarım: Özet saate göre değişiyor; sabah tartı, gün içinde antrenman, akşam günün sonucu öne çıkıyor',
    'Antrenman modu: tam ekran, büyük rakamlar, ağırlık önerisi, geri sayan dinlenme halkası, rekor kutlaması; ekran kapanmıyor',
    'Hedef türü seç: kilo ver, kilo al, koru, güçlen ya da kondisyon; seviyene göre program önerilir',
    'Yeni programlar: Üst-Alt, İt-Çek-Bacak, Temel güç ve Kondisyon devresi',
    '"Bugün nasılsın?": uyku, kas ağrısı ve enerjine göre antrenmanını hafifletir',
    'Kilo grafiğine dokununca o günün kilosu; 30 gün, 90 gün ve tümü',
    'Uygulama uzun süreli kullanımda daha hızlı',
  ]),
  ('1.2.1', [
    'Kilo almak isteyenler için: koç, haftalık rapor, ipuçları ve renkler artık amacına göre. Eksik kaldığında ne ekleyeceğini söyler',
    'Kilonu koruyorsan rapor sabit kalmanı da takip ediyor',
  ]),
  ('1.2.0', [
    'Kardiyo ve yürüyüş kaydı: yürüyüş, koşu, bisiklet ve daha fazlası. Yaktığın kalorinin yarısı o günün hedefine eklenir',
    'Su bildiriminde "+1 bardak içtim" düğmesi: uygulamayı açmadan su ekle',
    "Ana ekran widget'ı: bugünkü kalori, su ve sıradaki antrenmanın; widget'tan tek dokunuşla su ekle",
    'Koç, haftalık rapor, takvim ve rozetler artık kardiyoyu da sayıyor',
    'Dinlenme sayacı her sekmede görünüyor; ekran kapalıyken ya da başka uygulamadayken de süre dolunca bildirim geliyor',
    'Yeni sürüm çıkınca uygulama haber veriyor ve seni doğrudan mağazaya götürüyor',
    'Yanlışlıkla sildiğin yemek, kilo, ölçü ya da hareketi "Geri al" ile geri getirebilirsin',
    'Takvim Türkçe, açık temada yazılar daha okunaklı, büyük yazıda taşmalar giderildi',
    'Kayıtların artık her gün otomatik kopyalanıyor; bir bozulma olursa kurtarılıyor',
  ]),
  ('1.1.0', [
    'Uygulamanın yeni adı: FitRota',
    'Koçun: kayıtlarına bakıp her gün tebrik, ödül ve öneri veriyor (ör. bir hafta tatlısız geçirdiysen küçük bir tatlıyı hak ettin!)',
    'Tarihli kilo hedefi: hedef tarihine göre haftada ne kadar gerektiğini ve bu gidişle ne zaman varacağını görürsün',
    'Ara hedefler: büyük hedef küçük adımlara bölündü, her birinde kutlama var',
    'Hedef geçmişi: yeni hedef koyunca eskisi kaybolmaz',
  ]),
  ('1.0.0', ['İlk sürüm']),
];

/// Sürüm numaralarını karşılaştırır ("1.10.0" > "1.9.0").
int compareVersions(String a, String b) {
  List<int> parts(String v) => [for (final x in v.split('.')) int.tryParse(x) ?? 0];
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

/// [last] sürümünden sonra gelen yenilikler (en yeni önce). [last] null ise yalnızca son sürüm.
List<(String, List<String>)> changesSince(String? last) {
  if (last == null) return changelog.take(1).toList();
  return [for (final c in changelog) if (compareVersions(c.$1, last) > 0) c];
}

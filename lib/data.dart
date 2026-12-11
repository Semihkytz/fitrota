import 'package:flutter/material.dart' show IconData, Icons;

/// Hareket kütüphanesi, hazır programlar ve ipuçları.
class Ex {
  final String id, ad, kas, ek, z, ip;
  final List<String> adim, hata;

  /// Vücut ağırlığıyla yapılır (ek kg opsiyonel).
  final bool bw;

  /// Tekrar yerine süre (sn) ile ölçülür.
  final bool time;

  const Ex(this.id, this.ad, this.kas, this.ek, this.z,
      {required this.adim, required this.hata, required this.ip, this.bw = false, this.time = false});
}

const List<Ex> exercises = [
  Ex('goblet', 'Goblet Squat', 'Bacak', 'Dambıl', 'Başlangıç',
      adim: ['Dambılı iki elinle göğsünün önünde dik tut.', 'Ayaklar omuz genişliğinde, parmak uçları hafif dışa baksın.', 'Kalçanı geriye ve aşağı indir; sandalyeye oturur gibi.', 'Uylukların yere paralel olunca topuklarından iterek kalk.'],
      hata: ['Dizlerin içe çökmesi', 'Topukların yerden kalkması', 'Sırtın öne yuvarlanması'],
      ip: 'Göğsün dik, bakışın karşıda olsun. Squat öğrenmenin en güvenli yolu budur.'),
  Ex('legpress', 'Leg Press', 'Bacak', 'Makine', 'Başlangıç',
      adim: ['Sırtını ve kalçanı mindere tam yasla.', 'Ayaklarını platforma omuz genişliğinde koy.', 'Emniyeti aç, dizlerin 90° olana kadar kontrollü indir.', 'Topuklarından iterek geri it; dizleri sonda kilitleme.'],
      hata: ['Kalçanın minderden kalkması', 'Dizleri tam kilitlemek', 'Çok kısa hareket mesafesi'],
      ip: 'Ağırlığı hızlı bırakma; iniş 2-3 saniye sürsün.'),
  Ex('rdl', 'Romanian Deadlift (Dambıl)', 'Arka Bacak', 'Dambıl', 'Başlangıç',
      adim: ['Dambılları uyluklarının önünde tut, dizler hafif bükük.', 'Kalçanı geriye doğru it, sırtın düz kalsın.', 'Dambıllar bacaklarına yakın, kaval kemiğinin ortasına kadar in.', 'Arka bacağında gerilmeyi hisset, kalçanı öne iterek doğrul.'],
      hata: ['Sırtı kamburlaştırmak', "Dizleri fazla bükmek (squat'a dönmesi)", 'Ağırlığı bacaktan uzak tutmak'],
      ip: 'Hareket belden değil kalçadan menteşe gibi olmalı.'),
  Ex('legcurl', 'Leg Curl', 'Arka Bacak', 'Makine', 'Başlangıç',
      adim: ['Makineyi diz eklemin pivot noktasıyla aynı hizada olacak şekilde ayarla.', 'Pedi bileğinin hemen üstüne yerleştir.', 'Topuklarını kalçana doğru çek.', 'Kontrollü şekilde başlangıca dön.'],
      hata: ['Kalçayı kaldırmak', 'Ağırlığı savurmak'],
      ip: 'Tepe noktada 1 saniye sık.'),
  Ex('legext', 'Leg Extension', 'Bacak', 'Makine', 'Başlangıç',
      adim: ['Sırtını yasla, pedi ayak bileğinin önüne al.', 'Bacaklarını düz olana kadar kaldır.', 'Tepe noktada ön bacağını sık.', 'Yavaşça indir.'],
      hata: ['Hızlı ve kontrolsüz yapmak', 'Aşırı ağır yüklenmek'],
      ip: 'Diz hassasiyetin varsa hafif ağırlıkla çalış.'),
  Ex('calf', 'Calf Raise', 'Baldır', 'Vücut / Dambıl', 'Başlangıç', bw: true,
      adim: ['Ayak uçların bir basamağın kenarında dur.', 'Topuklarını olabildiğince yükselt.', '1 saniye bekle.', 'Topuklarını basamak seviyesinin altına indir.'],
      hata: ['Yarım hareket', 'Zıplayarak yapmak'],
      ip: 'Dengeni korumak için bir yere tutun.'),
  Ex('dbbench', 'Dambıl Bench Press', 'Göğüs', 'Dambıl + Sehpa', 'Başlangıç',
      adim: ['Sehpaya uzan, ayakların yerde sabit.', 'Dambılları göğüs hizasında, dirsekler gövdeyle ~45° açıda tut.', 'Dambılları yukarı it, tepe noktada kolların düz.', 'Kontrollü şekilde göğüs hizasına indir.'],
      hata: ['Dirsekleri 90° yana açmak (omuzu zorlar)', 'Kalçayı sehpadan kaldırmak', 'Dambılları çarpıştırmak'],
      ip: 'Kürek kemiklerini geriye ve aşağı sık, öyle kal.'),
  Ex('chestpress', 'Chest Press Makinesi', 'Göğüs', 'Makine', 'Başlangıç',
      adim: ['Koltuk yüksekliğini tutamaklar göğüs ortasına gelecek şekilde ayarla.', 'Sırtını yasla, tutamakları kavra.', 'Kollarını öne doğru it.', 'Yavaşça geri dön, ağırlıklar birbirine değmeden tekrar it.'],
      hata: ['Omuzları öne yuvarlamak', 'Sırtı koltuktan ayırmak'],
      ip: 'Yeni başlayanlar için göğüs çalışmanın en güvenli yolu.'),
  Ex('pushup', 'Şınav', 'Göğüs', 'Vücut', 'Orta', bw: true,
      adim: ['Eller omuz genişliğinden biraz açık, vücut baştan topuğa düz çizgi.', 'Karnını ve kalçanı sık.', 'Göğsün yere yaklaşana kadar in.', 'Yeri iterek kalk.'],
      hata: ['Kalçanın düşmesi ya da havaya kalkması', 'Dirsekleri tamamen yana açmak', 'Yarım inmek'],
      ip: 'Zor geliyorsa önce dizüstü şınavla başla.'),
  Ex('kneepushup', 'Dizüstü Şınav', 'Göğüs', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Dizlerin yerde, eller omuz genişliğinden biraz açık.', 'Dizden başa kadar düz bir çizgi oluştur.', 'Göğsünü yere yaklaştır.', 'İterek kalk.'],
      hata: ['Kalçayı geride bırakmak', 'Boynu öne uzatmak'],
      ip: '3 set 12 tekrar yapabildiğinde normal şınava geç.'),
  Ex('latpull', 'Lat Pulldown', 'Sırt', 'Makine', 'Başlangıç',
      adim: ['Dizlerini pedin altına sabitle.', 'Barı omuz genişliğinden biraz geniş tut.', 'Göğsünü hafif yukarı kaldır, barı köprücük kemiğine çek.', 'Dirseklerini aşağı ve geriye sür; yavaşça bırak.'],
      hata: ['Barı ensenin arkasına çekmek', 'Gövdeyi geriye savurmak', 'Sadece kollarla çekmek'],
      ip: 'Barı çekmeyi değil, dirseklerini cebine sokmayı düşün.'),
  Ex('cablerow', 'Seated Cable Row', 'Sırt', 'Makine', 'Başlangıç',
      adim: ['Otur, ayaklarını platforma koy, dizler hafif bükük.', 'Sırtın dik, tutamağı kavra.', 'Tutamağı karnına doğru çek, kürek kemiklerini birbirine yaklaştır.', 'Kollarını kontrollü şekilde uzat.'],
      hata: ['Gövdeyi ileri geri sallamak', 'Omuzları kulaklara kaldırmak'],
      ip: 'Çekişin sonunda 1 saniye sıkıştır.'),
  Ex('dbrow', 'Tek Kol Dambıl Row', 'Sırt', 'Dambıl + Sehpa', 'Başlangıç',
      adim: ['Bir dizini ve aynı taraftaki elini sehpaya koy.', 'Sırtın yere paralel ve düz.', 'Dambılı kalçana doğru çek.', 'Kontrollü indir, tekrarları bitirince taraf değiştir.'],
      hata: ['Gövdeyi döndürmek', 'Dambılı omuza doğru çekmek'],
      ip: 'Tekrar sayısı her kol içindir.'),
  Ex('pullup', 'Barfiks', 'Sırt', 'Bar', 'İleri', bw: true,
      adim: ['Barı omuz genişliğinden biraz geniş, avuçlar karşıya bakacak şekilde tut.', 'Kollar düz asılı başla.', 'Çenen barın üstüne gelene kadar kendini çek.', 'Kontrollü in.'],
      hata: ['Sallanarak yapmak', 'Yarım tekrar'],
      ip: 'Yapamıyorsan lat pulldown ile güçlen ya da direnç bandı kullan.'),
  Ex('ohp', 'Dambıl Shoulder Press', 'Omuz', 'Dambıl', 'Başlangıç',
      adim: ['Otur, sırtın dik; dambıllar omuz hizasında.', 'Dambılları başının üstüne doğru it.', 'Kolların düzleşince dur, kilitleme.', 'Kulak hizasına kadar indir.'],
      hata: ['Beli aşırı çukurlaştırmak', 'Dambılları öne doğru itmek'],
      ip: 'Karnını sık tut, belini korur.'),
  Ex('latraise', 'Lateral Raise', 'Omuz', 'Dambıl', 'Başlangıç',
      adim: ['Dambıllar yanlarda, dirsekler hafif bükük.', 'Kollarını yana doğru omuz hizasına kadar kaldır.', 'Tepede kısa bir an dur.', 'Yavaşça indir.'],
      hata: ['Çok ağır alıp savurmak', 'Omuzları kulaklara çekmek', 'Omuz hizasının üstüne çıkmak'],
      ip: 'Bu harekette hafif ağırlık yeterlidir (2-5 kg).'),
  Ex('facepull', 'Face Pull', 'Omuz', 'Kablo', 'Orta',
      adim: ['Halatı yüz hizasında bağla.', 'Halatı iki elinle tut, bir adım geri çekil.', 'Halatı yüzüne doğru çek, dirsekler yukarıda.', 'Kontrollü bırak.'],
      hata: ['Dirsekleri düşürmek', 'Çok ağır yüklenmek'],
      ip: 'Duruşu düzeltmek için harika bir harekettir.'),
  Ex('curl', 'Dambıl Biceps Curl', 'Kol', 'Dambıl', 'Başlangıç',
      adim: ['Dambıllar yanlarda, avuçlar öne bakıyor.', 'Dirseklerini gövdene sabitle.', 'Dambılları omuzlarına doğru kaldır.', 'Yavaşça indir.'],
      hata: ['Belden sallanmak', 'Dirsekleri öne götürmek'],
      ip: 'İniş kısmını yavaş yap; kas orada da çalışır.'),
  Ex('pushdown', 'Triceps Pushdown', 'Kol', 'Kablo', 'Başlangıç',
      adim: ['Kablonun karşısında dur, barı/halatı tut.', 'Dirseklerini gövdene yapıştır.', 'Kolların düzleşene kadar aşağı it.', 'Ön kolların yere paralel olana kadar geri dön.'],
      hata: ['Dirsekleri oynatmak', 'Gövdeyle bastırmak'],
      ip: 'Sadece ön kolun hareket etmeli.'),
  Ex('chairdip', 'Sandalye Dips', 'Kol', 'Sandalye', 'Başlangıç', bw: true,
      adim: ['Sağlam bir sandalyenin kenarına ellerini koy, kalçan önde.', 'Dizler bükük, ayaklar yerde.', 'Dirseklerini bükerek kalçanı indir (~90°).', 'İterek kalk.'],
      hata: ['Omuzları öne düşürmek', 'Çok derine inmek'],
      ip: 'Omzunda ağrı olursa bırak, şınav yap.'),
  Ex('bwsquat', 'Vücut Ağırlığıyla Squat', 'Bacak', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Ayaklar omuz genişliğinde.', 'Kollarını öne uzat, kalçanı geriye-aşağı indir.', 'Uylukların yere paralel olunca dur.', 'Topuklarından iterek kalk.'],
      hata: ['Dizlerin içe çökmesi', 'Topukların kalkması'],
      ip: 'Arkanda sandalye varmış gibi düşün.'),
  Ex('lunge', 'Lunge', 'Bacak', 'Vücut / Dambıl', 'Başlangıç', bw: true,
      adim: ['Dik dur, bir ayağınla öne büyük bir adım at.', 'İki dizin de ~90° olana kadar in.', 'Arka diz yere değmeden dur.', 'Ön topuğundan iterek başlangıca dön, bacak değiştir.'],
      hata: ['Ön dizin içe kaçması', 'Gövdeyi öne eğmek', 'Kısa adım atmak'],
      ip: 'Tekrar sayısı her bacak içindir.'),
  Ex('bridge', 'Glute Bridge', 'Kalça', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Sırtüstü yat, dizler bükük, ayaklar yerde.', 'Topuklarından iterek kalçanı kaldır.', 'Omuz-kalça-diz düz çizgi olunca kalçanı sık.', 'Yavaşça indir.'],
      hata: ['Beli aşırı çukurlaştırmak', 'Ayak ucundan itmek'],
      ip: 'Tepe noktada 2 saniye bekle.'),
  Ex('hipthrust', 'Hip Thrust', 'Kalça', 'Sehpa + Ağırlık', 'Orta',
      adim: ['Sırtının üst kısmını sehpaya yasla, ağırlık kasığının üstünde.', 'Ayaklar yerde, dizler bükük.', 'Kalçanı gövden yere paralel olana kadar kaldır.', 'Tepede sık, kontrollü indir.'],
      hata: ['Çeneyi yukarı kaldırıp beli çukurlaştırmak'],
      ip: 'Çeneni göğsüne yakın tut.'),
  Ex('plank', 'Plank', 'Karın', 'Vücut', 'Başlangıç', bw: true, time: true,
      adim: ['Dirseklerin omuzlarının altında, ön kolların yerde.', 'Ayak uçlarına yüksel; baştan topuğa düz çizgi.', 'Karnını ve kalçanı sık.', 'Normal nefes alarak süreyi tamamla.'],
      hata: ['Kalçanın düşmesi', 'Kalçayı havaya dikmek', 'Nefesi tutmak'],
      ip: 'Form bozulduğu an bırak; kısa ama düzgün daha iyidir.'),
  Ex('deadbug', 'Dead Bug', 'Karın', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Sırtüstü yat; kollar tavana, dizler 90° havada.', 'Belini yere bastır.', 'Sağ kolunu ve sol bacağını yere doğru uzat.', 'Geri dön, diğer tarafla tekrarla.'],
      hata: ['Belin yerden kalkması', 'Hızlı yapmak'],
      ip: 'Bel dostu en iyi karın hareketlerinden biri.'),
  Ex('crunch', 'Mekik (Crunch)', 'Karın', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Sırtüstü yat, dizler bükük.', 'Ellerini şakaklarına koy.', 'Kürek kemiklerin yerden kalkana kadar gövdeni kıvır.', 'Yavaşça in.'],
      hata: ['Boynu elle çekmek', 'Tam oturuşa kalkmak'],
      ip: 'Yukarı çıkarken nefes ver.'),
  Ex('birddog', 'Bird Dog', 'Sırt', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Eller ve dizler üzerinde dur.', 'Sağ kolunu öne, sol bacağını geriye uzat.', '2 saniye bekle, dengede kal.', 'Geri dön, taraf değiştir.'],
      hata: ['Kalçayı yana döndürmek', 'Beli çukurlaştırmak'],
      ip: 'Sırtında bir bardak su varmış gibi düşün.'),
  Ex('superman', 'Superman', 'Sırt', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Yüzüstü yat, kollar öne uzanmış.', 'Kollarını, göğsünü ve bacaklarını aynı anda yerden kaldır.', '2 saniye tut.', 'Yavaşça indir.'],
      hata: ['Boynu geriye kırmak', 'Savurarak kalkmak'],
      ip: 'Bakışın yerde kalsın.'),
  Ex('climber', 'Mountain Climber', 'Kardiyo', 'Vücut', 'Orta', bw: true,
      adim: ['Şınav pozisyonunda başla.', 'Bir dizini göğsüne çek.', 'Hızla bacak değiştir.', 'Kalçanı sabit tutarak devam et.'],
      hata: ['Kalçayı havaya kaldırmak', 'Elleri omuzdan ileri koymak'],
      ip: 'Tekrar sayısı toplam adım sayısıdır.'),
  Ex('jack', 'Jumping Jack', 'Kardiyo', 'Vücut', 'Başlangıç', bw: true,
      adim: ['Ayaklar bitişik, kollar yanda.', 'Zıplayarak bacaklarını aç, kollarını başının üstünde birleştir.', 'Zıplayarak başlangıca dön.', 'Ritmik devam et.'],
      hata: ['Topuk üstüne sert inmek'],
      ip: 'Isınma için 30-60 saniye idealdir.'),
  Ex('walk', 'Tempolu Yürüyüş / Koşu Bandı', 'Kardiyo', 'Bant / Dışarı', 'Başlangıç', bw: true, time: true,
      adim: ['Rahat konuşabileceğin ama hafif terleyeceğin tempoda yürü.', 'Dik dur, kollarını doğal salla.', 'Bantta tutamaklara asılma.', 'Süreyi saniye olarak gir (10 dk = 600).'],
      hata: ['İlk günden çok uzun/yoğun yapmak'],
      ip: 'Kilo kaybında günlük adım sayısı (7-10 bin) çok etkilidir.'),
  Ex('bbsquat', 'Barbell Squat', 'Bacak', 'Bar + Kafes', 'İleri',
      adim: ['Barı üst sırtına (trapez) yerleştir, kafesten çıkar.', 'Ayaklar omuz genişliğinde, nefes al ve karnını sık.', 'Kalçanı geriye-aşağı indir, uyluklar paralel olana kadar.', 'Topuklarından iterek kalk.'],
      hata: ['Sırtın yuvarlanması', 'Dizlerin içe çökmesi', 'Emniyet kollarını kurmamak'],
      ip: 'Önce goblet squat ile formu otur; mümkünse bir eğitmene izlet.'),
  Ex('deadlift', 'Deadlift', 'Arka Bacak', 'Bar', 'İleri',
      adim: ['Bar ayak ortasının üstünde; kaval kemiğin bara yakın.', 'Eğil, barı omuz genişliğinde kavra; sırtın düz, göğsün yukarıda.', 'Yeri ayaklarınla iterek barı bacaklarına yakın kaldır.', 'Tam dik dur, sonra kalçanı geriye iterek indir.'],
      hata: ['Sırtı kamburlaştırmak', 'Barı vücuttan uzaklaştırmak', 'Belden çekmek'],
      ip: 'Teknik bir harekettir; hafif ağırlıkla ve mümkünse gözetimle öğren.'),
  Ex('bbbench', 'Barbell Bench Press', 'Göğüs', 'Bar + Sehpa', 'Orta',
      adim: ['Gözlerin barın altında olacak şekilde uzan.', 'Barı omuz genişliğinden biraz geniş tut, kürek kemiklerini sık.', 'Barı göğsünün alt-orta kısmına kontrollü indir.', 'Yukarı it.'],
      hata: ['Barı göğüste sektirmek', 'Bilekleri geriye kırmak', 'Yardımcısız ağır denemek'],
      ip: 'Ağır setlerde mutlaka yardımcı (spotter) iste.'),
];

final Map<String, Ex> exById = {for (final e in exercises) e.id: e};
const List<String> muscles = ['Tümü', 'Bacak', 'Arka Bacak', 'Kalça', 'Baldır', 'Göğüs', 'Sırt', 'Omuz', 'Kol', 'Karın', 'Kardiyo'];

class ProgEx {
  final String id;
  final int sets, reps;
  const ProgEx(this.id, this.sets, this.reps);
}

class ProgDay {
  final String ad;
  final List<ProgEx> ex;
  const ProgDay(this.ad, this.ex);
}

class Program {
  final String kisa, ad, not;
  final List<ProgDay> gun;

  /// Haftanın gününe bağlı planlarda her günün haftadaki yeri (1 = Pazartesi … 7 = Pazar).
  /// Hazır programlarda null: günler sırayla döner.
  final List<int>? wd;

  /// Haftada önerilen antrenman sayısı.
  final int haftada;
  const Program(this.kisa, this.ad, this.not, this.gun, {this.wd, this.haftada = 3});
}

const List<String> gunKisa = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const List<String> gunUzun = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

/// Kullanıcının kendi planındaki bir hareket (düzenlenebilir).
class PlanEx {
  String id;
  int sets, reps;
  PlanEx(this.id, this.sets, this.reps);
  PlanEx copy() => PlanEx(id, sets, reps);
  Map toJson() => {'id': id, 'sets': sets, 'reps': reps};
  static PlanEx? fromJson(Map j) {
    final id = '${j['id']}';
    if (!exById.containsKey(id)) return null; // kaldırılmış hareket
    int n(Object? v, int d) => (v is num ? v.round() : int.tryParse('$v') ?? d).clamp(1, 300);
    return PlanEx(id, n(j['sets'], 3), n(j['reps'], 10));
  }
}

/// Kendi planındaki bir antrenman günü.
class PlanDay {
  String ad;
  List<PlanEx> ex;
  PlanDay(this.ad, this.ex);
  PlanDay copy() => PlanDay(ad, [for (final e in ex) e.copy()]);
  Map toJson() => {'ad': ad, 'ex': ex.map((e) => e.toJson()).toList()};
  static PlanDay fromJson(Map j) =>
      PlanDay('${j['ad'] ?? ''}', [for (final e in (j['ex'] as List? ?? [])) if (e is Map) ?PlanEx.fromJson(e)]);
}

/// Haftada [perWeek] antrenman için uygun günler (1 = Pazartesi).
List<int> defaultDays(int perWeek) =>
    const {2: [1, 4], 3: [1, 3, 5], 4: [1, 2, 4, 5], 5: [1, 2, 3, 5, 6], 6: [1, 2, 3, 4, 5, 6]}[perWeek.clamp(2, 6)]!.toList();

/// Hazır programı haftanın günlerine yayar (A, B, A … sırasıyla).
List<PlanDay?> planFromProgram(String key, int perWeek) {
  final pr = programs[key]!;
  final days = defaultDays(perWeek);
  final out = List<PlanDay?>.filled(7, null);
  for (var i = 0; i < days.length; i++) {
    final g = pr.gun[i % pr.gun.length];
    out[days[i] - 1] = PlanDay('${pr.kisa} ${g.ad}', [for (final e in g.ex) PlanEx(e.id, e.sets, e.reps)]);
  }
  return out;
}

const Map<String, Program> programs = {
  'salon': Program('Salon', 'Salon – Tüm Vücut (haftada 3 gün)',
      'Örn. Pzt-Çar-Cum. Her seferinde sıradaki günü yap (A, B, A, B…). Setler arası 60-90 sn dinlen.', [
    ProgDay('Gün A', [ProgEx('goblet', 3, 10), ProgEx('dbbench', 3, 10), ProgEx('latpull', 3, 10), ProgEx('ohp', 2, 10), ProgEx('legcurl', 2, 12), ProgEx('plank', 3, 30)]),
    ProgDay('Gün B', [ProgEx('legpress', 3, 10), ProgEx('rdl', 3, 10), ProgEx('cablerow', 3, 10), ProgEx('chestpress', 3, 10), ProgEx('latraise', 2, 12), ProgEx('deadbug', 3, 10)]),
  ]),
  'ev': Program('Ev', 'Ev – Ekipmansız (haftada 3 gün)',
      'Ekipman gerekmez. Hareketler kolaylaştıkça tekrar sayısını artır.', [
    ProgDay('Gün A', [ProgEx('bwsquat', 3, 12), ProgEx('kneepushup', 3, 8), ProgEx('bridge', 3, 12), ProgEx('superman', 3, 10), ProgEx('plank', 3, 20)]),
    ProgDay('Gün B', [ProgEx('lunge', 3, 8), ProgEx('kneepushup', 3, 8), ProgEx('birddog', 3, 10), ProgEx('chairdip', 2, 8), ProgEx('climber', 3, 20), ProgEx('crunch', 3, 12)]),
  ]),
  'ustalt': Program('Üst-Alt', 'Üst – Alt vücut (haftada 4 gün)',
      'Örn. Pzt-Sal-Per-Cum. Her kas haftada iki kez çalışır; kas kazanmak için dengeli bir program.', [
    ProgDay('Üst A', [ProgEx('dbbench', 3, 8), ProgEx('latpull', 3, 10), ProgEx('ohp', 3, 10), ProgEx('cablerow', 3, 10), ProgEx('curl', 2, 12), ProgEx('pushdown', 2, 12)]),
    ProgDay('Alt A', [ProgEx('legpress', 3, 10), ProgEx('rdl', 3, 10), ProgEx('legext', 3, 12), ProgEx('legcurl', 3, 12), ProgEx('calf', 3, 15), ProgEx('plank', 3, 40)]),
    ProgDay('Üst B', [ProgEx('chestpress', 3, 10), ProgEx('dbrow', 3, 10), ProgEx('latraise', 3, 12), ProgEx('pullup', 3, 6), ProgEx('facepull', 3, 15), ProgEx('curl', 2, 12)]),
    ProgDay('Alt B', [ProgEx('goblet', 3, 10), ProgEx('hipthrust', 3, 10), ProgEx('lunge', 3, 10), ProgEx('legcurl', 3, 12), ProgEx('calf', 3, 15), ProgEx('deadbug', 3, 10)]),
  ], haftada: 4),
  'itcek': Program('İt-Çek', 'İt – Çek – Bacak (haftada 5 gün)',
      'İleri seviye. İtiş, çekiş ve bacak günleri sırayla döner. Toparlanmana dikkat et.', [
    ProgDay('İt', [ProgEx('bbbench', 4, 8), ProgEx('ohp', 3, 8), ProgEx('chestpress', 3, 10), ProgEx('latraise', 3, 12), ProgEx('pushdown', 3, 12)]),
    ProgDay('Çek', [ProgEx('pullup', 3, 6), ProgEx('latpull', 3, 10), ProgEx('cablerow', 3, 10), ProgEx('facepull', 3, 15), ProgEx('curl', 3, 12)]),
    ProgDay('Bacak', [ProgEx('bbsquat', 4, 8), ProgEx('rdl', 3, 8), ProgEx('legpress', 3, 10), ProgEx('legcurl', 3, 12), ProgEx('calf', 4, 15)]),
  ], haftada: 5),
  'guc': Program('Güç', 'Temel güç (haftada 3 gün)',
      'Az tekrar, ağır set. Setler arası 2-3 dk dinlen; formun bozulursa ağırlığı düşür. Barla yeni başlıyorsan önce Salon programını yap.', [
    ProgDay('Güç A', [ProgEx('bbsquat', 5, 5), ProgEx('bbbench', 5, 5), ProgEx('dbrow', 4, 6), ProgEx('plank', 3, 45)]),
    ProgDay('Güç B', [ProgEx('deadlift', 3, 5), ProgEx('ohp', 5, 5), ProgEx('latpull', 4, 6), ProgEx('deadbug', 3, 10)]),
  ]),
  'devre': Program('Devre', 'Kondisyon devresi (haftada 2 gün)',
      'Ekipman gerekmez. Kısa dinlenmelerle yap; diğer günlerde yürüyüş ya da koşu ekle.', [
    ProgDay('Devre A', [ProgEx('bwsquat', 3, 15), ProgEx('pushup', 3, 10), ProgEx('climber', 3, 30), ProgEx('lunge', 3, 12), ProgEx('plank', 3, 40)]),
    ProgDay('Devre B', [ProgEx('jack', 3, 30), ProgEx('kneepushup', 3, 12), ProgEx('bridge', 3, 15), ProgEx('birddog', 3, 12), ProgEx('crunch', 3, 15)]),
  ], haftada: 2),
};

/// Hedef türü. [yon]: hedef kilo başlangıca göre -1 aşağı, 1 yukarı, 0 aynı.
class Odak {
  final String ad, acik, hiz, tekrar, olcut;
  final int yon;
  final double protein; // g / kg
  final IconData icon;
  const Odak(this.ad, this.acik, this.hiz, this.tekrar, this.olcut, this.yon, this.protein, this.icon);
}

const Map<String, Odak> odaklar = {
  'ver': Odak('Kilo ver', 'Yağ azalsın, kas kalsın', 'haftada −0,5 kg', '3 × 8-12', 'Kilo ve bel', -1, 1.8, Icons.arrow_downward),
  'al': Odak('Kilo al, kas kazan', 'Yavaş ve kaliteli artış', 'haftada +0,25 kg', '3-4 × 8-12', 'Kilo, kol ve göğüs', 1, 1.8, Icons.arrow_upward),
  'koru': Odak('Kilomu koru, şekillen', 'Aynı kiloda daha fazla kas', 'kilo sabit', '3 × 8-12', 'Bel ve güç', 0, 1.8, Icons.drag_handle),
  'guc': Odak('Güçlen', 'Daha ağır kaldır', 'güç odaklı', '3-5 × 5-6', 'En ağır set', 0, 1.8, Icons.fitness_center),
  'kon': Odak('Kondisyon', 'Nefesin ve kalbin güçlensin', 'haftada 150 dk', '3 × 12-15', 'Süre ve mesafe', 0, 1.6, Icons.monitor_heart_outlined),
};

const seviyeler = ['Yeni', 'Orta', 'İleri'];

/// Hedef, seviye ve yere göre önerilen hazır program.
String recommendProgram(String odak, int seviye, {bool evde = false}) {
  if (odak == 'kon') return 'devre';
  if (evde) return 'ev';
  if (seviye == 0) return 'salon'; // yeni başlayan önce hareketleri öğrenir
  if (odak == 'guc') return 'guc';
  return seviye == 1 ? 'ustalt' : 'itcek';
}

const List<String> tips = [
  'İlk 2 hafta hafif ağırlıkla başla; amaç hareketi öğrenmek, kas yakmak değil.',
  'Antrenmandan önce 5 dk hafif kardiyo + eklem ısınması yap.',
  'Son 2 tekrar zor ama düzgün yapılabiliyorsa ağırlık doğrudur.',
  'Tüm setleri hedef tekrarda bitirdiysen bir sonraki sefer ağırlığı biraz artır.',
  'Kilo her gün dalgalanır; haftalık ortalamaya bak, tek güne takılma.',
  'Tartıya sabah, aç karnına, tuvaletten sonra çık — hep aynı koşulda.',
  'Her gün yeterli protein (kilonun kg başına ~1,6 g) kaslarının temel ihtiyacıdır.',
  '7-8 saat uyku, antrenman kadar önemlidir.',
  'Keskin ya da eklem ağrısı hissedersen hareketi bırak; kas yorgunluğu normal, ağrı değil.',
];

/// Amaca göre ek ipuçları (ver | al | koru).
const Map<String, List<String>> goalTips = {
  'ver': [
    'Haftada 0,5 kg civarı kayıp sağlıklı ve sürdürülebilir bir hızdır.',
    'Tabağın yarısını sebze yapmak, az kaloriyle tok tutar.',
  ],
  'al': [
    'Haftada 0,25-0,5 kg artış, alınanın çoğunun kas olması için uygun bir hızdır.',
    'Az yer çok kalori: kuruyemiş, fıstık ezmesi, zeytinyağı, süt ve yulaf öğünlerine kolayca eklenir.',
    'Tok hissediyorsan kalorini iç: süt, muz ve yulafla yapılan bir içecek 500 kcal kadar eder.',
    'Kilo almak için antrenman şart: ağırlık kaldırmadan alınan kalori yağ olur.',
  ],
  'koru': [
    'Kilon sabitken de kas kazanabilirsin: antrenmanda ağırlığı yavaş yavaş artır.',
  ],
};

List<String> tipsFor(String amac) => [...tips, ...?goalTips[amac]];

const List<(String, String)> measureFields = [('bel', 'Bel'), ('gogus', 'Göğüs'), ('kalca', 'Kalça'), ('kol', 'Kol'), ('bacak', 'Uyluk')];

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'ana_ekran.dart';
import 'dinlenme.dart';
import 'store.dart';
import 'util.dart';

// ===================== Planlama (eklentiden bağımsız, test edilebilir) =====================

enum Repeat { none, daily, weekly }

class Planned {
  final int id;
  final String title, body, payload;
  final DateTime at; // yerel saat, ilk çalma anı
  final Repeat repeat;
  const Planned(this.id, this.title, this.body, this.payload, this.at, this.repeat);
}

const _suMsg = [
  ('Su içme zamanı 💧', 'Bir bardak su iç ve uygulamaya ekle.'),
  ('Susamayı bekleme', 'Susadığını hissettiğinde vücudun zaten biraz susuz kalmıştır. Bir bardak iç.'),
  ('Performans için su', 'Vücut ağırlığının %2\'si kadar su kaybı bile gücünü düşürür. Bir bardak su iç.'),
  ('Bir bardak su molası', 'Yeterli su yorgunluğu ve baş ağrısını azaltır. Bir bardak iç.'),
  ('Ritmi bozma 💧', 'Gün içine yayılan su, akşam bir anda içilenden daha faydalı.'),
  ('Kasların su istiyor', 'Kas dokusunun yaklaşık %75\'i sudur. Bir bardak iç ve ekle.'),
];

const _uykuMsg = [
  ('Yatma vakti yaklaşıyor 😴', 'Kaslar uykuda onarılır. Ekranı bırakıp hazırlanma zamanı.'),
  ('İyi uyku, iyi antrenman', '7-8 saat uyku, yarınki performansının yarısı. 30 dakikan var.'),
  ('Gece atıştırmasına dikkat', 'Uyumadan önce ağır yemek uykunu bozar. Yatmaya hazırlan.'),
  ('Yarın için dinlen', 'Yeterli uyku iştahı da dengeler; geç saatte gelen tatlı isteği azalır.'),
];

const _molaMsg = [
  ('Hareket molası 🚶', 'Kalk, 2 dakika yürü. Gün içindeki küçük hareketler de sayılır.'),
  ('Biraz esne', 'Boynunu, omuzlarını ve kalçanı esnet. Uzun oturmak sırtını yorar.'),
  ('Su + adım', 'Kalkıp bir bardak su doldur: hem su hedefin hem adımların için.'),
  ('Duruşunu düzelt', 'Omuzlarını geriye al, ayağa kalk ve birkaç kez derin nefes al.'),
];

List<int> waterHours(Reminders r) => [for (var h = r.suStart; h <= r.suEnd; h += r.suEvery) h];
List<int> molaHours(Reminders r) => [for (var h = r.molaStart; h <= r.molaEnd; h += r.molaEvery) h];

int _dayKey(DateTime d) => (DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000) % 1000;
int waterId(DateTime day, int h) => 100000 + _dayKey(day) * 24 + h;
int mealId(DateTime day) => 200000 + _dayKey(day);

DateTime _nextAt(DateTime now, int h, int m, {int? weekday}) {
  var d = DateTime(now.year, now.month, now.day, h, m);
  while (!d.isAfter(now) || (weekday != null && d.weekday != weekday)) {
    d = DateTime(d.year, d.month, d.day + 1, h, m);
  }
  return d;
}

/// Bugün için su hatırlatmaları (hedefe ulaşıldıysa boş).
List<Planned> planWaterToday(Reminders r, DateTime now, {required bool done}) {
  if (!r.su || done) return [];
  final day = DateTime(now.year, now.month, now.day);
  return [
    for (final h in waterHours(r))
      if (DateTime(day.year, day.month, day.day, h).isAfter(now)) _water(day, h),
  ];
}

Planned _water(DateTime day, int h) {
  final m = _suMsg[(_dayKey(day) + h) % _suMsg.length];
  return Planned(waterId(day, h), m.$1, m.$2, 'su', DateTime(day.year, day.month, day.day, h), Repeat.none);
}

Planned? planMealToday(Reminders r, DateTime now, {required bool logged}) {
  if (!r.ogun || logged) return null;
  final at = DateTime(now.year, now.month, now.day, r.ogunH, r.ogunM);
  return at.isAfter(now) ? _meal(at) : null;
}

Planned _meal(DateTime at) => Planned(mealId(at), 'Bugünkü yemeklerini girdin mi? 🍽️',
    'Kaydetmek ne kadar yediğini görmenin en kolay yolu. 1 dakika sürer.', 'ogun', at, Repeat.none);

/// Tüm hatırlatmalar. Su ve öğün, "bugün tamamlandıysa susabilsin" diye
/// tek seferlik olarak [days] gün ileriye kurulur; diğerleri tekrarlıdır.
List<Planned> planReminders(Reminders r, DateTime now, {bool waterDone = false, bool mealLogged = false, int days = 10}) {
  final out = <Planned>[];
  if (r.ant) {
    for (final d in r.antDays) {
      out.add(Planned(100 + d, 'Bugün antrenman günü 💪', 'Sıradaki antrenmanın seni bekliyor. Başlamak için dokun.', 'ant',
          _nextAt(now, r.antH, r.antM, weekday: d), Repeat.weekly));
    }
  }
  if (r.tarti) {
    out.add(Planned(300, 'Tartı zamanı ⚖️', 'Aç karnına tartıl ve kilonu kaydet. Her gün aynı saatte tartılmak en doğrusu.', 'tarti',
        _nextAt(now, r.tartiH, r.tartiM), Repeat.daily));
  }
  if (r.rapor) {
    out.add(Planned(400, 'Haftalık raporun hazır 📊', 'Bu haftaki antrenman, kilo ve beslenme özetine göz at.', 'rapor',
        _nextAt(now, 20, 0, weekday: 7), Repeat.weekly));
  }
  if (r.yedek) {
    out.add(Planned(401, 'Yedek alma zamanı ☁️', 'Kayıtlarını kaybetmemek için Profil > Yedek dosyası paylaş ile yedek al.', 'yedek',
        _nextAt(now, 20, 5, weekday: 7), Repeat.weekly));
  }
  if (r.uyku) {
    final (h, m) = r.uykuAlert;
    for (var d = 1; d <= 7; d++) {
      final msg = _uykuMsg[d % _uykuMsg.length];
      out.add(Planned(500 + d, msg.$1, msg.$2, 'uyku', _nextAt(now, h, m, weekday: d), Repeat.weekly));
    }
  }
  if (r.mola) {
    var i = 0;
    for (var d = 1; d <= 5; d++) {
      for (final h in molaHours(r)) {
        final msg = _molaMsg[i++ % _molaMsg.length];
        out.add(Planned(600 + d * 24 + h, msg.$1, msg.$2, 'mola', _nextAt(now, h, 0, weekday: d), Repeat.weekly));
      }
    }
  }
  out.addAll(planWaterToday(r, now, done: waterDone));
  final meal = planMealToday(r, now, logged: mealLogged);
  if (meal != null) out.add(meal);
  for (var d = 1; d < days; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    if (r.su) out.addAll(waterHours(r).map((h) => _water(day, h)));
    if (r.ogun) out.add(_meal(DateTime(day.year, day.month, day.day, r.ogunH, r.ogunM)));
  }
  return out;
}

// ===================== Eklenti =====================

/// Su hatırlatmasındaki "+1 bardak içtim" düğmesi.
const suActionId = 'su+1';

/// Bildirim düğmesine uygulama kapalıyken basılınca arka planda çalışır.
@pragma('vm:entry-point')
void notificationBackground(NotificationResponse r) {
  if (r.actionId == suActionId) addWaterFromOutside();
}


/// Hatırlatıcı bildirimleri. Yalnızca Android ve iOS'ta çalışır; diğer
/// platformlarda (web, test) sessizce hiçbir şey yapmaz.
class Notifier {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static String? _appliedDay;
  static (bool, bool)? _todayState;

  /// Bildirime dokunulunca çağrılır (payload: 'su', 'ogun', 'ant', …).
  static void Function(String payload)? onTap;

  static bool get supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// [background]: bildirim / widget düğmesi için açılan arka plan isolate'i.
  static Future<void> init({bool background = false}) async {
    if (!supported || _ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _p.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_fitrota'),
          // İzin, kullanıcı bir hatırlatıcıyı açınca istenir
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestSoundPermission: false, requestBadgePermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => r.actionId == suActionId ? addWaterFromOutside() : onTap?.call(r.payload ?? ''),
        onDidReceiveBackgroundNotificationResponse: notificationBackground,
      );
      _ready = true;
      if (background) return;
      // Uygulama bir bildirime dokunularak açıldıysa
      final launch = await _p.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) onTap?.call(launch?.notificationResponse?.payload ?? '');
    } catch (e) {
      debugPrint('Bildirimler başlatılamadı: $e');
    }
  }

  /// İzin verildiyse (ya da gerekmiyorsa) true.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? true;
    }
    return await _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true, badge: true) ??
        false;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'hatirlatici',
      'Hatırlatıcılar',
      channelDescription: 'Antrenman, su, öğün, uyku ve tartı hatırlatmaları',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _waterDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'hatirlatici',
      'Hatırlatıcılar',
      channelDescription: 'Antrenman, su, öğün, uyku ve tartı hatırlatmaları',
      importance: Importance.high,
      priority: Priority.high,
      actions: [AndroidNotificationAction(suActionId, '+1 bardak içtim', showsUserInterface: false, cancelNotification: true)],
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Kısa, sessiz bilgi bildirimi (ör. su eklendi); birkaç saniye sonra kendiliğinden kapanır.
  static const _infoDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'bilgi',
      'Kısa bilgiler',
      channelDescription: 'Bildirimden ya da ana ekrandan su eklenince çıkan onay',
      importance: Importance.low,
      priority: Priority.low,
      timeoutAfter: 4000,
    ),
  );

  /// Uygulama dışından su eklenince kısa bir onay gösterir.
  static Future<void> waterLogged(int su, int goal) async {
    if (!supported || !_ready) return;
    try {
      await _p.show(
        id: 2,
        title: su >= goal ? 'Bugünkü su hedefi tamam! 🎉' : '💧 Su eklendi',
        body: '$su / $goal bardak${su >= goal ? '. Bugünün su hatırlatmaları sustu.' : ''}',
        notificationDetails: _infoDetails,
        payload: 'su',
      );
    } catch (_) {}
  }

  // ---- Dinlenme sayacı ----
  // Android'de sayacı ve zamanında uyarıyı RestService.kt gösterir; buradaki yalnızca
  // hizmet çalışamazsa (ör. sistem kapattıysa) devreye giren yedektir. iOS'ta asıl uyarı budur.
  static const _restId = 3;

  static const _restDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'dinlenme',
      'Dinlenme bitti',
      channelDescription: 'Setler arası dinlenme süresi dolunca haber verir',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      timeoutAfter: 120000,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> scheduleRest(int end) async {
    if (!supported) return;
    await init();
    if (!_ready) return;
    final late = defaultTargetPlatform == TargetPlatform.android ? 3000 : 0; // önce hizmet denesin
    try {
      await _p.zonedSchedule(
        id: _restId,
        title: 'Dinlenme bitti 💪',
        body: 'Sıradaki set seni bekliyor.',
        payload: 'ant',
        scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, end + late),
        notificationDetails: _restDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Dinlenme alarmı kurulamadı: $e');
    }
  }

  /// Yedek alarmı (ve göründüyse bildirimini) kaldırır.
  static Future<void> cancelRest() async {
    if (!supported || !_ready) return;
    try {
      await _p.cancel(id: _restId);
    } catch (_) {}
  }

  static Future<void> _schedule(Planned n) => _p.zonedSchedule(
        id: n.id,
        title: n.title,
        body: n.body,
        payload: n.payload,
        scheduledDate: tz.TZDateTime(tz.local, n.at.year, n.at.month, n.at.day, n.at.hour, n.at.minute),
        notificationDetails: n.payload == 'su' ? _waterDetails : _details,
        // Tam zamanlı alarm izni istememek için esnek zamanlama (birkaç dk sapabilir)
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: switch (n.repeat) {
          Repeat.daily => DateTimeComponents.time,
          Repeat.weekly => DateTimeComponents.dayOfWeekAndTime,
          Repeat.none => null,
        },
      );

  static (bool, bool) _state(Store s) {
    final d = s.daily[today()];
    return ((d?.su ?? 0) >= s.calc().su, d != null && (d.foods.isNotEmpty || d.kcal > 0));
  }

  /// Tüm hatırlatıcıları baştan kurar (ayar değişince ve her gün ilk açılışta).
  static Future<void> apply(Store s) async {
    if (!supported || s.profile == null) return;
    await init();
    if (!_ready) return;
    try {
      await _p.cancelAll();
      final st = _state(s);
      for (final n in planReminders(s.reminders, DateTime.now(), waterDone: st.$1, mealLogged: st.$2)) {
        await _schedule(n);
      }
      _appliedDay = today();
      _todayState = st;
      await RestTimer.rearm(); // cancelAll süren dinlenmenin alarmını da sildi
    } catch (e) {
      debugPrint('Hatırlatıcılar kurulamadı: $e');
    }
  }

  /// Bildirimlerin çalıştığını görmek için hemen bir deneme bildirimi gösterir.
  static Future<bool> test() async {
    if (!supported || !await requestPermission()) return false;
    final m = _suMsg[DateTime.now().second % _suMsg.length];
    await _p.show(id: 1, title: m.$1, body: m.$2, notificationDetails: _waterDetails, payload: 'su');
    return true;
  }

  /// Gün değiştiyse yeniden kurar (uygulama öne gelince çağrılır).
  static Future<void> ensureFresh(Store s) async {
    if (_appliedDay != today() && s.reminders.any) await apply(s);
  }

  /// Su hedefi tutturulunca / yemek girilince bugünün kalan su ve öğün
  /// hatırlatmalarını susturur; geri alınırsa yeniden kurar.
  static Future<void> refreshToday(Store s) async {
    if (!supported || !_ready || s.profile == null) return;
    final r = s.reminders;
    if (!r.su && !r.ogun) return;
    final st = _state(s);
    if (st == _todayState) return;
    _todayState = st;
    final now = DateTime.now(), day = DateTime(now.year, now.month, now.day);
    try {
      if (r.su) {
        for (final h in waterHours(r)) {
          await _p.cancel(id: waterId(day, h));
        }
        for (final n in planWaterToday(r, now, done: st.$1)) {
          await _schedule(n);
        }
      }
      if (r.ogun) {
        await _p.cancel(id: mealId(day));
        final m = planMealToday(r, now, logged: st.$2);
        if (m != null) await _schedule(m);
      }
    } catch (e) {
      debugPrint('Bugünün hatırlatmaları güncellenemedi: $e');
    }
  }
}

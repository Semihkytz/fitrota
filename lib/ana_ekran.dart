import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notify.dart';
import 'store.dart';
import 'util.dart';

// Ana ekran widget'ı ve uygulama dışından (bildirim düğmesi, widget düğmesi) su ekleme.

const _widgetClass = 'com.semihkaytaz.fittakip.FitRotaWidget';
const _mainPort = 'fitrota_main';

/// Sıradaki antrenman metni. [real] false ise o gün hiç kayıt yokmuş gibi hesaplanır
/// (widget, uygulama o gün hiç açılmadıysa bunu gösterir).
String nextWorkoutLabel(Store s, DateTime n, {bool real = true}) {
  final pr = s.currentProgram;
  if (real) {
    if (s.active != null) return 'Antrenman devam ediyor 💪';
    if (s.workouts.any((w) => w.d == iso(n))) return 'Bugünkü antrenman tamam ✓';
    if (pr.wd == null && s.weekCount() >= s.profile!.gun) return 'Bu haftanın antrenmanları tamam ✓';
  }
  final i = s.nextIndex(n);
  if (pr.wd == null) return 'Sıradaki: ${pr.kisa.isEmpty ? '' : '${pr.kisa} '}${pr.gun[i].ad}';
  return pr.wd!.contains(n.weekday) ? 'Bugün: ${pr.gun[i].ad}' : 'Bugün dinlenme · Sıradaki: ${s.dayLabel(pr, i)}';
}

/// Widget'a yazılan değerler (hepsi metin). Uygulama o gün açılmadıysa widget
/// `w_base` ve `w_next_<gün>` değerlerini kullanır (1 = Pazartesi … 7 = Pazar).
Map<String, String> widgetData(Store s, [DateTime? now]) {
  final n = now ?? DateTime.now();
  if (s.profile == null) return {'w_ok': '0'};
  final t = iso(n), c = s.calc();
  return {
    'w_ok': '1',
    'w_date': t,
    'w_kcal': '${s.daily[t]?.totalKcal ?? 0}',
    'w_goal': '${s.kcalGoal(t)}',
    'w_base': '${c.kcal}',
    'w_amac': c.amac,
    'w_su': '${s.daily[t]?.su ?? 0}',
    'w_su_goal': '${c.su}',
    'w_next': nextWorkoutLabel(s, n),
    for (var k = 1; k <= 7; k++)
      'w_next_${DateTime(n.year, n.month, n.day + k).weekday}': nextWorkoutLabel(s, DateTime(n.year, n.month, n.day + k), real: false),
  };
}

class HomeScreenWidget {
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static Timer? _debounce;
  static Map<String, String>? _last;

  /// Widget'ı hemen günceller (değişen bir şey yoksa dokunmaz).
  static Future<void> push(Store s) async {
    if (!supported) return;
    final d = widgetData(s);
    if (mapEquals(d, _last)) return;
    try {
      for (final e in d.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: _widgetClass);
      _last = d;
    } catch (e) {
      debugPrint('Widget güncellenemedi: $e');
    }
  }

  /// Yazarken her tuşta değil, kısa bir bekleyişten sonra günceller.
  static void pushSoon(Store s) {
    if (!supported) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () => push(s));
  }

  /// Uygulama açıkken dışarıdan gelen su eklemelerini karşılar (main isolate).
  static void listen(Store s) {
    if (!supported) return;
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(_mainPort);
    IsolateNameServer.registerPortWithName(port.sendPort, _mainPort);
    port.listen((m) {
      if (m is! List || m.isEmpty) return;
      if (m[0] == 'su') {
        _addWater(s);
        if (m.length > 1 && m[1] is SendPort) (m[1] as SendPort).send(true);
      }
    });
    HomeWidget.registerInteractivityCallback(widgetTapped);
  }
}

void _addWater(Store s) {
  if (s.profile == null) return;
  s.update(() => s.todayDaily.su++);
  Notifier.waterLogged(s.todayDaily.su, s.calc().su);
  HomeScreenWidget.push(s);
}

Future<bool> _sendToMain(String msg) async {
  final port = IsolateNameServer.lookupPortByName(_mainPort);
  if (port == null) return false;
  final reply = ReceivePort();
  try {
    port.send([msg, reply.sendPort]);
    await reply.first.timeout(const Duration(seconds: 2));
    return true;
  } catch (_) {
    IsolateNameServer.removePortNameMapping(_mainPort); // uygulama kapanmış, eski kayıt
    return false;
  } finally {
    reply.close();
  }
}

Future<void> _queue = Future.value();

/// Bildirimdeki "+1 bardak" ya da widget'taki su düğmesi. Uygulama açıksa ona iletilir;
/// kapalıysa kayıt burada (arka planda) yapılır.
@pragma('vm:entry-point')
Future<void> addWaterFromOutside() => _queue = _queue.then((_) async {
      try {
        DartPluginRegistrant.ensureInitialized();
        if (await _sendToMain('su')) return;
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload(); // uygulamanın son kaydını oku
        final s = await Store.load();
        if (s.profile == null) return;
        s.update(() => s.todayDaily.su++);
        await s.flush(); // bu isolate birazdan kapanır
        await HomeScreenWidget.push(s);
        await Notifier.init(background: true);
        await Notifier.refreshToday(s); // hedef tamamsa bugünün kalan su hatırlatmaları susar
        await Notifier.waterLogged(s.todayDaily.su, s.calc().su);
      } catch (e) {
        debugPrint('Su eklenemedi: $e');
      }
    });

/// Widget'taki düğmeler (arka planda çalışır).
@pragma('vm:entry-point')
Future<void> widgetTapped(Uri? uri) async {
  if (uri?.host == 'su') await addWaterFromOutside();
}

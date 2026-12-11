import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'notify.dart';
import 'store.dart';
import 'util.dart';
import 'widgets.dart';

/// Setler arası dinlenme sayacını izler. Süre dolunca uygulama açıksa titretir ve yazar;
/// arka plandaysa ya da ekran kapalıysa bildirimi Android'deki RestService gösterir.
class RestTimer {
  static const _ch = MethodChannel('fitrota/dinlenme');
  static Store? _s;
  static Timer? _timer;
  static int _end = 0;
  static bool _hidden = false;
  static AppLifecycleListener? _life;

  /// Süre dolduğunda uygulama öndeyse çağrılır.
  static VoidCallback? onDone;

  static void attach(Store s) {
    _s = s;
    s.addListener(_sync);
    _life = AppLifecycleListener(
      onHide: () => _hidden = true,
      onShow: () {
        _hidden = false;
        if (_end == 0) {
          Notifier.cancelRest();
        } else if (_end <= DateTime.now().millisecondsSinceEpoch) {
          _expire(); // süre arka planda doldu
        }
      },
    );
  }

  @visibleForTesting
  static void detach() {
    _s?.removeListener(_sync);
    _life?.dispose();
    _timer?.cancel();
    _s = null;
    _life = null;
    _end = 0;
    _hidden = false;
  }

  static void _sync() {
    final end = _s!.restEnd;
    if (end == _end) return;
    _end = end;
    _timer?.cancel();
    final left = end - DateTime.now().millisecondsSinceEpoch;
    if (end == 0 || left <= 0) {
      _native('dur');
      Notifier.cancelRest();
      return;
    }
    _timer = Timer(Duration(milliseconds: left), _done);
    _native('basla', end);
    rearm();
  }

  /// Yedek alarmı kurar. Diğer hatırlatıcılar baştan kurulurken silindiği için oradan da çağrılır.
  static Future<void> rearm() async {
    if (_end > DateTime.now().millisecondsSinceEpoch) await Notifier.scheduleRest(_end);
  }

  static void _done() {
    if (_s == null) return;
    final inFront = !_hidden;
    _expire();
    if (inFront) {
      HapticFeedback.heavyImpact();
      onDone?.call();
    }
  }

  static void _expire() {
    final end = _end;
    _timer?.cancel();
    _end = 0;
    _s?.setRestEnd(0);
    Notifier.cancelRest();
    _hidden ? _native('bitti', end) : _native('dur');
  }

  static Future<void> _native(String method, [Object? arg]) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _ch.invokeMethod(method, arg);
    } catch (_) {/* kanal yok (test) */}
  }
}

/// Dinlenme sürerken her sekmede görünen şerit.
class RestBar extends StatefulWidget {
  const RestBar({super.key});
  @override
  State<RestBar> createState() => _RestBarState();
}

class _RestBarState extends State<RestBar> {
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (s.active == null || s.restEnd <= now) {
      _t?.cancel();
      _t = null;
      return const SizedBox.shrink();
    }
    _t ??= Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
    final left = ((s.restEnd - now) / 1000).ceil();
    const white = TextStyle(color: Colors.white, fontWeight: FontWeight.w700);
    return Material(
      color: restColor,
      child: InkWell(
        onTap: s.tab == 1 ? null : () => s.setTab(1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(children: [
            const Icon(Icons.timer, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Dinlenme: ${mmss(left)}',
                  style: white.copyWith(fontSize: 16, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
            TextButton(onPressed: () => s.setRestEnd(s.restEnd + 30000), child: const Text('+30 sn', style: white)),
            TextButton(onPressed: () => s.setRestEnd(0), child: const Text('Geç', style: white)),
          ]),
        ),
      ),
    );
  }
}

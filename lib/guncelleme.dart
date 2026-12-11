import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';
import 'widgets.dart';
import 'yenilikler.dart';

const _appId = 'com.semihkaytaz.fittakip';

/// Yalnızca denemek için: `--dart-define=FITROTA_SAHTE_GUNCELLEME=true`. Normal derlemede etkisi yoktur.
const _fake = bool.fromEnvironment('FITROTA_SAHTE_GUNCELLEME');

/// Mağazada bekleyen yeni sürüm. [id]: Android'de sürüm kodu, iOS'ta sürüm numarası.
class UpdateInfo {
  final String id;
  final String? url; // iOS: App Store sayfası
  const UpdateInfo(this.id, {this.url});
}

/// Mağazada yeni sürüm var mı diye bakar ve mağaza sayfasını açar.
/// Android'de Google Play'in kendi güncelleme hizmeti (MainActivity.kt), iOS'ta App Store araması kullanılır.
class Updater {
  static const channel = MethodChannel('fitrota/guncelleme');
  static DateTime? _last;

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  static bool get supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || _ios);
  static String get storeName => _ios ? 'App Store' : 'Play Store';

  /// Yeni sürüm (yoksa null). Denetlenemezse [UpdateException] atar
  /// (ör. uygulama mağazadan kurulmamış ya da internet yok).
  static Future<UpdateInfo?> check({http.Client? client}) async {
    if (!supported) throw UpdateException();
    if (_fake) return const UpdateInfo('999');
    try {
      if (!_ios) {
        final code = await channel.invokeMethod<int>('denetle') ?? -1;
        if (code < 0) throw UpdateException();
        return code == 0 ? null : UpdateInfo('$code');
      }
      final c = client ?? http.Client();
      try {
        final r = await c
            .get(Uri.https('itunes.apple.com', '/lookup', {'bundleId': _appId, 'country': 'tr'}))
            .timeout(const Duration(seconds: 10));
        final list = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['results'] as List;
        if (list.isEmpty) return null;
        final v = '${list.first['version']}';
        return compareVersions(v, appVersion) > 0 ? UpdateInfo(v, url: '${list.first['trackViewUrl']}') : null;
      } finally {
        if (client == null) c.close();
      }
    } catch (_) {
      throw UpdateException();
    }
  }

  /// Sessiz denetim: açılışta ve öne gelince, en çok 6 saatte bir.
  static Future<void> refresh(Store s) async {
    final now = DateTime.now();
    if (!supported || (_last != null && now.difference(_last!).inHours < 6)) return;
    _last = now;
    try {
      s.setUpdate(await check());
    } on UpdateException {
      _last = null; // bir sonraki açılışta yeniden dene
    }
  }

  @visibleForTesting
  static void reset() => _last = null;

  /// Mağazadaki FitRota sayfasını açar.
  static Future<bool> openStore([UpdateInfo? u]) async {
    final links = _ios
        ? [if (u?.url != null) Uri.parse(u!.url!)]
        : [Uri.parse('market://details?id=$_appId'), Uri.https('play.google.com', '/store/apps/details', {'id': _appId})];
    for (final l in links) {
      try {
        if (await launchUrl(l, mode: LaunchMode.externalApplication)) return true;
      } catch (_) {/* sıradaki bağlantıyı dene */}
    }
    return false;
  }
}

class UpdateException implements Exception {}

Future<void> _open(BuildContext context, UpdateInfo? u) async {
  if (!await Updater.openStore(u) && context.mounted) toast(context, '${Updater.storeName} açılamadı');
}

/// "Yeni güncelleme geldi" penceresi.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo u) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.system_update),
        title: const Text('Yeni güncelleme geldi'),
        content: Text('FitRota\'nın yeni sürümü ${Updater.storeName}\'da hazır. Güncelleyince kayıtların olduğu gibi kalır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Daha sonra')),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              _open(context, u);
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    );

/// Özet'in en üstünde, güncelleme beklerken görünen kart.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key});

  @override
  Widget build(BuildContext context) {
    final u = StoreScope.of(context).pendingUpdate;
    if (u == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: cs.primaryContainer,
      child: ListTile(
        leading: Icon(Icons.system_update, color: cs.onPrimaryContainer),
        title: Text('Yeni güncelleme geldi', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onPrimaryContainer)),
        subtitle: Text('${Updater.storeName}\'dan güncelle', style: TextStyle(color: cs.onPrimaryContainer)),
        trailing: FilledButton(onPressed: () => _open(context, u), child: const Text('Güncelle')),
      ),
    );
  }
}

/// Profil'deki "Güncellemeleri denetle" düğmesi.
Future<void> checkNow(BuildContext context) async {
  final s = StoreScope.of(context);
  try {
    final u = await Updater.check();
    s.setUpdate(u);
    if (!context.mounted) return;
    u == null ? toast(context, 'FitRota güncel (sürüm $appVersion)') : showUpdateDialog(context, u);
  } on UpdateException {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Güncelleme denetlenemedi.'),
        duration: const Duration(seconds: 6),
        persist: false,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: Updater.storeName, onPressed: () => _open(context, null)),
      ));
  }
}

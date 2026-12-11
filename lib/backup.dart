import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'store.dart';
import 'util.dart';
import 'widgets.dart';

/// Yedeği .json dosyası olarak paylaşım menüsüne gönderir (Drive, WhatsApp, e-posta…).
Future<void> shareBackup(BuildContext context) async {
  final s = StoreScope.of(context);
  final name = 'fitrota-yedek-${today()}.json';
  final bytes = Uint8List.fromList(utf8.encode(s.exportJson()));
  try {
    XFile file;
    if (kIsWeb) {
      file = XFile.fromData(bytes, name: name, mimeType: 'application/json');
    } else {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      file = XFile(f.path, name: name, mimeType: 'application/json');
    }
    final r = await SharePlus.instance.share(ShareParams(
      files: [file],
      subject: 'FitRota yedeği (${fd(today())})',
      text: 'FitRota yedeği. Geri yüklemek için: Profil > Dosyadan geri yükle.',
    ));
    // Bazı Android sürümleri sonucu bildirmez ("unavailable"); vazgeçilmediyse alınmış say.
    if (r.status != ShareResultStatus.dismissed) {
      s.markBackup();
      if (context.mounted) toast(context, 'Yedek hazırlandı. Drive gibi güvenli bir yere kaydettiğinden emin ol.');
    }
  } catch (e) {
    if (context.mounted) toast(context, 'Yedek paylaşılamadı: $e');
  }
}

/// Seçilen yedek dosyasını yükler. Başarılıysa true.
Future<bool> restoreBackup(BuildContext context) async {
  final s = StoreScope.of(context);
  final PlatformFile? f;
  try {
    f = await FilePicker.pickFile(dialogTitle: 'FitRota yedeğini seç');
  } catch (e) {
    if (context.mounted) toast(context, 'Dosya seçilemedi: $e');
    return false;
  }
  if (f == null || !context.mounted) return false;
  String raw;
  try {
    raw = utf8.decode(await f.readAsBytes());
  } catch (_) {
    if (context.mounted) toast(context, 'Dosya okunamadı. FitRota yedeği (.json) seçtiğinden emin ol.');
    return false;
  }
  if (!context.mounted) return false;
  if (!await confirm(context, 'Telefondaki mevcut kayıtlar "${f.name}" dosyasındakilerle değiştirilecek. Devam edilsin mi?', ok: 'Geri yükle')) {
    return false;
  }
  final ok = s.importJson(raw);
  if (context.mounted) toast(context, ok ? 'Yedek geri yüklendi${s.skippedRecords > 0 ? '; ${s.skippedRecords} bozuk kayıt atlandı' : ''}' : 'Bu dosya geçerli bir FitRota yedeği değil');
  return ok;
}

/// Okunamayan verinin saklanan kopyasını paylaşır (kurtarma için).
Future<void> shareDamagedCopy(BuildContext context) async {
  final s = StoreScope.of(context);
  final raw = s.damagedCopy;
  if (raw == null) return;
  final name = 'fitrota-kurtarma-${today()}.json';
  try {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsString(raw, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, name: name, mimeType: 'application/json')], subject: 'FitRota kurtarma dosyası'));
  } catch (e) {
    if (context.mounted) toast(context, 'Dosya paylaşılamadı: $e');
  }
}

/// Açılışta kayıtlarda sorun bulunduysa ne olduğunu anlatır.
Future<void> showLoadIssue(BuildContext context, LoadIssue i) {
  final what = i.lost
      ? 'Kayıtların okunamadı ve dönülecek otomatik bir kopya yoktu. Elinde bir yedek dosyası varsa "Yedekten geri yükle" ile devam edebilirsin.'
      : i.restoredFrom != null
          ? 'Kayıtların okunamadığı için ${fd(i.restoredFrom!)} tarihli otomatik kopya yüklendi. O günden sonra girdiklerin eksik olabilir.'
          : '${i.skipped} kayıt bozuk olduğu için atlandı. Diğer kayıtların yerinde.';
  return showDialog(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.healing_outlined),
      title: const Text('Kayıtlarında bir sorun vardı'),
      content: SingleChildScrollView(
        child: Text('$what\n\nOkunamayan verinin kopyasını silmedim; Profil > Veriler bölümünden paylaşabilirsin.'),
      ),
      actions: [
        TextButton(onPressed: () => shareDamagedCopy(context), child: const Text('Kopyayı paylaş')),
        FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Tamam')),
      ],
    ),
  );
}

/// Özet ekranındaki yedek hatırlatma kartı.
class BackupReminderCard extends StatelessWidget {
  const BackupReminderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    if (!s.backupDue) return const SizedBox.shrink();
    final last = s.lastBackup;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: warnColor.withValues(alpha: .15),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.cloud_upload_outlined, color: readable(context, warnColor)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(last == null ? 'Henüz yedek almadın' : 'Son yedek ${daysBetween(last, today())} gün önce',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 6),
          const Muted('Kayıtların bu telefonda duruyor. Android\'in otomatik yedeği her telefonda açık olmayabilir; kendi yedeğin en güvenlisi.'),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: s.snoozeBackup, child: const Text('Sonra')),
            FilledButton.icon(onPressed: () => shareBackup(context), icon: const Icon(Icons.ios_share), label: const Text('Şimdi yedekle')),
          ]),
        ]),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../widgets.dart';

/// Barkod okutur; okunan numarayla geri döner.
class BarkodScreen extends StatefulWidget {
  const BarkodScreen({super.key});
  @override
  State<BarkodScreen> createState() => _BarkodScreenState();
}

class _BarkodScreenState extends State<BarkodScreen> {
  static bool get _camera => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  final _manual = TextEditingController();
  MobileScannerController? _ctrl;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (_camera) {
      _ctrl = MobileScannerController(
        formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _finish(String code) {
    if (_done) return;
    final c = code.replaceAll(RegExp(r'\D'), '');
    if (c.length < 8 || c.length > 14) return toast(context, 'Barkod 8-14 haneli olmalı');
    _done = true;
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barkod okut'),
        actions: [
          if (_ctrl != null)
            IconButton(tooltip: 'Fener', icon: const Icon(Icons.flashlight_on_outlined), onPressed: () async {
                  try {
                    await _ctrl!.toggleTorch();
                  } catch (_) {/* fener yok ya da kamera henüz açılmadı */}
                }),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: _ctrl == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Muted('Kamera ile okutma telefon uygulamasında çalışır. Barkod numarasını aşağıya yazabilirsin.', size: 15),
                  ),
                )
              : Stack(fit: StackFit.expand, children: [
                  MobileScanner(
                    controller: _ctrl,
                    onDetect: (cap) {
                      final v = cap.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
                      if (v != null) _finish(v);
                    },
                    errorBuilder: (c, e) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Muted(
                          e.errorCode == MobileScannerErrorCode.permissionDenied
                              ? 'Kamera izni verilmedi. Telefon ayarlarından FitRota için kamerayı açabilir ya da barkodu aşağıya yazabilirsin.'
                              : 'Kamera açılamadı. Barkodu aşağıya yazabilirsin.',
                          size: 15,
                        ),
                      ),
                    ),
                  ),
                  // Hedef çerçevesi
                  Center(
                    child: Container(
                      width: 280,
                      height: 150,
                      decoration: BoxDecoration(border: Border.all(color: accent, width: 3), borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.all(Radius.circular(99))),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          child: Text('Barkodu çerçevenin içine getir', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ]),
        ),
        Material(
          color: cs.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _manual,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'ya da barkod numarasını yaz', isDense: true, border: OutlineInputBorder()),
                    onSubmitted: _finish,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: () => _finish(_manual.text), child: const Text('Ara')),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

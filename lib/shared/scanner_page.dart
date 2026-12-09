import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'theme.dart';

/// Escáner de códigos de barras / QR.
///
/// * Modo simple (`onCode == null`): al leer un código se cierra y lo devuelve.
/// * Modo continuo (`onCode != null`): se queda abierto y llama a [onCode] por
///   cada lectura; devuelve (ok, mensaje) para mostrar el resultado en pantalla.
///   Ideal para vender o registrar varios productos seguidos.
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key, this.title = 'Escanear producto', this.onCode, this.summary, this.doneLabel = 'Listo'});

  final String title;
  final (bool ok, String message) Function(String code)? onCode;
  final String Function()? summary;
  final String doneLabel;

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final controller = MobileScannerController(detectionSpeed: DetectionSpeed.normal, detectionTimeoutMs: 1400);
  final manual = TextEditingController();
  bool handled = false;
  bool? lastOk;
  String lastMessage = '';

  bool get cameraSupported => kIsWeb || const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}.contains(defaultTargetPlatform);

  void _process(String raw) {
    final code = raw.trim();
    if (code.isEmpty) return;
    HapticFeedback.mediumImpact();
    if (widget.onCode == null) {
      if (handled) return;
      handled = true;
      Navigator.of(context).pop(code);
      return;
    }
    final result = widget.onCode!(code);
    setState(() {
      lastOk = result.$1;
      lastMessage = result.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final continuous = widget.onCode != null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 18)),
        actions: [
          if (cameraSupported) ...[
            IconButton(tooltip: 'Linterna', onPressed: controller.toggleTorch, icon: const Icon(Icons.flash_on)),
            IconButton(tooltip: 'Cambiar cámara', onPressed: controller.switchCamera, icon: const Icon(Icons.cameraswitch)),
          ],
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Stack(fit: StackFit.expand, children: [
            if (cameraSupported)
              MobileScanner(
                controller: controller,
                onDetect: (capture) {
                  if (capture.barcodes.isEmpty) return;
                  final value = capture.barcodes.first.rawValue;
                  if (value != null) _process(value);
                },
              )
            else
              const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('La cámara no está disponible en esta plataforma.\nEscribe el código abajo o usa un lector USB.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)))),
            if (cameraSupported)
              Center(
                child: Container(
                  width: 290,
                  height: 190,
                  decoration: BoxDecoration(border: Border.all(color: lastOk == null ? Colors.white : (lastOk! ? Colors.greenAccent : Colors.redAccent), width: 3), borderRadius: BorderRadius.circular(22)),
                ),
              ),
            if (cameraSupported)
              const Positioned(top: 18, left: 24, right: 24, child: Text('Centra el código de barras o QR dentro del marco', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))),
          ]),
        ),
        Container(
          color: const Color(0xff141414),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (lastMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: (lastOk! ? brandGreen : brandRed).withValues(alpha: .25), borderRadius: BorderRadius.circular(14)),
                  child: Text(lastMessage, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: manual,
                    style: const TextStyle(color: Colors.white),
                    keyboardType: TextInputType.number,
                    onSubmitted: (v) {
                      _process(v);
                      manual.clear();
                    },
                    decoration: const InputDecoration(hintText: 'O escribe / lee el código aquí', hintStyle: TextStyle(color: Colors.white38), prefixIcon: Icon(Icons.keyboard, color: Colors.white54), fillColor: Color(0xff262626)),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: () {
                    _process(manual.text);
                    manual.clear();
                  },
                  icon: const Icon(Icons.check),
                ),
              ]),
              if (continuous) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: brandGreen),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.done_all),
                    label: Text(widget.summary == null ? widget.doneLabel : '${widget.doneLabel} · ${widget.summary!()}'),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    manual.dispose();
    super.dispose();
  }
}

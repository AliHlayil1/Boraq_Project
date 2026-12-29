import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';

/// Builds what reads tickets and reports their code; the demo app and tests
/// replace the camera.
final ticketScannerProvider =
    Provider<Widget Function(ValueChanged<String> onCode)>(
      (ref) =>
          (onCode) => _CameraScanner(onCode: onCode),
    );

class _CameraScanner extends StatefulWidget {
  const _CameraScanner({required this.onCode});

  final ValueChanged<String> onCode;

  @override
  State<_CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<_CameraScanner> {
  var _attempt = 0;

  void _onDetect(BarcodeCapture capture) {
    for (final code in capture.barcodes) {
      // Other barcodes in view, such as on luggage, are not tickets.
      if (code.format != BarcodeFormat.qrCode) continue;
      if (code.rawValue case final value?) return widget.onCode(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      // A new key opens the camera again.
      key: ValueKey(_attempt),
      onDetect: _onDetect,
      errorBuilder: (_, error) => ColoredBox(
        color: BoraqColors.surface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(BoraqSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: BoraqSpacing.md,
              children: [
                const Icon(
                  Icons.no_photography_outlined,
                  size: 40,
                  color: BoraqColors.onSurfaceVariant,
                ),
                Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'لا يمكن مسح التذاكر دون الكاميرا. اسمح بها من إعدادات '
                            'التطبيق في الهاتف ثم أعد المحاولة.'
                      : 'تعذّر تشغيل الكاميرا.',
                  textAlign: TextAlign.center,
                  style: BoraqText.titleMd.on(BoraqColors.onSurface),
                ),
                FilledButton(
                  onPressed: () => setState(() => _attempt++),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

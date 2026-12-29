import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// A QR code holding [data], with the quiet margin scanners need.
class BoraqQrCode extends StatelessWidget {
  const BoraqQrCode({
    super.key,
    required this.data,
    required this.semanticLabel,
    this.size = 176,
  });

  final String data;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _QrPainter(data)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data)
    : _image = QrImage(
        QrCode(
          payload: QrPayload.fromString(data),
          errorCorrectLevel: QrErrorCorrectLevel.medium,
        ),
      );

  static const _margin = 4;

  final String data;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    // Scanners need full contrast, so the theme's colours are not used.
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final count = _image.moduleCount;
    final module = size.width / (count + 2 * _margin);
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        if (!_image.isDark(row, column)) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (column + _margin) * module,
            (row + _margin) * module,
            module,
            module,
          ),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}

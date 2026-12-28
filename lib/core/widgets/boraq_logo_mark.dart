import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// The Boraq bus mark on its teal tile.
class BoraqLogoMark extends StatelessWidget {
  const BoraqLogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: BoraqColors.accent,
        borderRadius: BoraqRadius.control,
      ),
      child: CustomPaint(
        size: Size.square(size * 0.6),
        painter: const _BusPainter(),
      ),
    );
  }
}

class _BusPainter extends CustomPainter {
  const _BusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = BoraqColors.onAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final body = RRect.fromLTRBAndCorners(
      4,
      5,
      20,
      18,
      topLeft: const Radius.circular(3.5),
      topRight: const Radius.circular(3.5),
      bottomLeft: const Radius.circular(2.5),
      bottomRight: const Radius.circular(2.5),
    );
    final fill = Paint()..color = BoraqColors.onAccent;
    canvas
      ..drawRRect(body, stroke)
      ..drawLine(const Offset(4, 11.5), const Offset(20, 11.5), stroke)
      ..drawCircle(const Offset(7.5, 15), 1.25, fill)
      ..drawCircle(const Offset(16.5, 15), 1.25, fill);
    stroke.strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(7, 18), const Offset(7, 20), stroke)
      ..drawLine(const Offset(17, 18), const Offset(17, 20), stroke);
  }

  @override
  bool shouldRepaint(_BusPainter oldDelegate) => false;
}

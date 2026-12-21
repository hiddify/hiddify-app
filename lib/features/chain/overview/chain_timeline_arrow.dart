import 'package:material_ui/material_ui.dart';

class ChainTimelineArrow extends StatelessWidget {
  final bool showArrow;

  const ChainTimelineArrow({super.key, this.showArrow = true});

  /// Where `ChainTimeline` puts the arrow: its distance from the start edge, and its width.
  static const double start = 8.5 + 8; // 8 = ChainTimelineHeader.inset
  static const double width = 12;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CustomPaint(
        painter: _ChainTimeLineArrowPainter(showArrow: showArrow, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

class _ChainTimeLineArrowPainter extends CustomPainter {
  final bool showArrow;
  final Color color;

  _ChainTimeLineArrowPainter({required this.showArrow, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 2.0;

    final double bottomPadding = showArrow ? 6.0 : 0.0;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final bottomY = size.height - bottomPadding;
    final centerX = size.width / 2;

    canvas.drawLine(Offset(centerX, 0), Offset(centerX, bottomY), paint);

    if (showArrow) {
      paint.strokeJoin = StrokeJoin.round;
      final path = Path();
      path.moveTo(0, bottomY - 8);
      path.lineTo(centerX, bottomY);
      path.lineTo(size.width, bottomY - 8);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChainTimeLineArrowPainter oldDelegate) {
    return oldDelegate.showArrow != showArrow;
  }
}

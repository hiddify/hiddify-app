import 'dart:math';

import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:material_ui/material_ui.dart';

/// The leak test's emblem: a shield that a radar sweeps while the test runs, and that fills with
/// the verdict's color and glyph once it is done.
class LeakShield extends StatefulWidget {
  const LeakShield({super.key, required this.verdict, required this.color, this.size = 112, this.animate = true});

  /// [LeakVerdict.pending] sweeps.
  final LeakVerdict verdict;
  final Color color;
  final double size;

  /// False with reduce animations: the sweep stands still.
  final bool animate;

  @override
  State<LeakShield> createState() => _LeakShieldState();
}

class _LeakShieldState extends State<LeakShield> with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  bool get _sweeping => widget.verdict == LeakVerdict.pending && widget.animate;

  @override
  void initState() {
    super.initState();
    if (_sweeping) _sweep.repeat();
  }

  @override
  void didUpdateWidget(LeakShield old) {
    super.didUpdateWidget(old);
    if (_sweeping && !_sweep.isAnimating) {
      _sweep.repeat();
    } else if (!_sweeping && _sweep.isAnimating) {
      _sweep.stop();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pending = widget.verdict == LeakVerdict.pending;
    final glyph = switch (widget.verdict) {
      LeakVerdict.safe => Icons.check_rounded,
      LeakVerdict.leak => Icons.priority_high_rounded,
      LeakVerdict.unsure => Icons.question_mark_rounded,
      LeakVerdict.unknown => Icons.refresh_rounded,
      LeakVerdict.pending => null,
    };
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: widget.color),
        duration: const Duration(milliseconds: 450),
        builder: (context, color, _) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ShieldPainter(color: color ?? widget.color, sweep: _sweep, pending: pending),
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: glyph == null
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : Padding(
                      key: ValueKey(glyph),
                      padding: EdgeInsets.only(bottom: widget.size * .06),
                      child: Icon(glyph, size: widget.size * .4, color: color),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter({required this.color, required this.sweep, required this.pending}) : super(repaint: sweep);

  final Color color;
  final Animation<double> sweep;
  final bool pending;

  static Path shield(Rect r) {
    double x(double f) => r.left + r.width * f;
    double y(double f) => r.top + r.height * f;
    return Path()
      ..moveTo(x(.5), y(.03))
      ..cubicTo(x(.64), y(.13), x(.78), y(.16), x(.92), y(.17))
      ..lineTo(x(.92), y(.48))
      ..cubicTo(x(.92), y(.74), x(.73), y(.9), x(.5), y(.98))
      ..cubicTo(x(.27), y(.9), x(.08), y(.74), x(.08), y(.48))
      ..lineTo(x(.08), y(.17))
      ..cubicTo(x(.22), y(.16), x(.36), y(.13), x(.5), y(.03))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final t = sweep.value;

    // rings that spread from the shield while the test listens
    if (pending) {
      for (var i = 0; i < 2; i++) {
        final p = (t + i / 2) % 1;
        canvas.drawCircle(
          rect.center,
          size.width * (.34 + .16 * p),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color.withValues(alpha: .28 * (1 - p)),
        );
      }
    }

    final body = shield(rect.deflate(size.width * .14));
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: pending ? .10 : .26),
            color.withValues(alpha: pending ? .04 : .12),
          ],
        ).createShader(rect),
    );

    if (pending) {
      canvas.save();
      canvas.clipPath(body);
      // the radar's beam, a fading wedge that turns round the shield's middle
      final center = Offset(rect.center.dx, rect.top + size.height * .5);
      canvas.drawCircle(
        center,
        size.width,
        Paint()
          ..shader = SweepGradient(
            colors: [color.withValues(alpha: 0), color.withValues(alpha: 0), color.withValues(alpha: .45)],
            stops: const [0, .7, 1],
            transform: GradientRotation(t * 2 * pi),
          ).createShader(Rect.fromCircle(center: center, radius: size.width / 2)),
      );
      // the scope's rings
      for (final f in [.12, .24]) {
        canvas.drawCircle(
          center,
          size.width * f,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = color.withValues(alpha: .25),
        );
      }
      canvas.drawCircle(center, 3, Paint()..color = color);
      canvas.restore();
    }

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: pending ? .7 : .9),
    );
  }

  @override
  bool shouldRepaint(_ShieldPainter old) => old.color != color || old.pending != pending;
}

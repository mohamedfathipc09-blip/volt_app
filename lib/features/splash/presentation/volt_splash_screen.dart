import 'package:flutter/material.dart';

/// شاشة بداية متحركة للوجو Volt
class VoltSplashScreen extends StatefulWidget {
  final void Function(BuildContext context) onFinished;
  const VoltSplashScreen({super.key, required this.onFinished});

  @override
  State<VoltSplashScreen> createState() => _VoltSplashScreenState();
}

class _VoltSplashScreenState extends State<VoltSplashScreen>
    with TickerProviderStateMixin {
  static const _bg = Color(0xFF070D1F);
  static const _cyan = Color(0xFF22E6D0);
  static const _word = 'VOLT';

  late final AnimationController _intro;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward().whenComplete(() async {
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) widget.onFinished(context);
      });
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  double _t(double begin, double end, [Curve curve = Curves.linear]) {
    final v = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_intro, _pulse]),
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CustomPaint(
                    painter: _VoltLogoPainter(
                      box: _t(0.0, 0.25, Curves.easeOutBack),
                      border: _t(0.10, 0.45, Curves.easeInOut),
                      boltStroke: _t(0.30, 0.55, Curves.easeInOut),
                      boltFill: _t(0.50, 0.65),
                      flash: _t(0.50, 0.62) * (1 - _t(0.62, 0.78)),
                      pulse: _t(0.70, 0.71) * _pulse.value,
                      color: _cyan,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_word.length, (i) {
                      final start = 0.60 + i * 0.06;
                      final p = _t(start, start + 0.18, Curves.easeOutCubic);
                      return Opacity(
                        opacity: p,
                        child: Transform.translate(
                          offset: Offset(0, 18 * (1 - p)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              _word[i],
                              style: TextStyle(
                                fontSize: 46,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    // ✅ تم التعديل
                                    color: _cyan.withValues(alpha: 0.55 * p),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: _t(0.82, 1.0, Curves.easeOut),
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - _t(0.82, 1.0))),
                    child: const Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        'المساعد الهندسي الكهربائي الذكي',
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFF8FB3C9),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VoltLogoPainter extends CustomPainter {
  final double box;
  final double border;
  final double boltStroke;
  final double boltFill;
  final double flash;
  final double pulse;
  final Color color;

  _VoltLogoPainter({
    required this.box,
    required this.border,
    required this.boltStroke,
    required this.boltFill,
    required this.flash,
    required this.pulse,
    required this.color,
  });

  Path _boltPath(Size s) {
    const pts = [
      Offset(0.58, 0.04),
      Offset(0.22, 0.56),
      Offset(0.46, 0.56),
      Offset(0.40, 0.96),
      Offset(0.78, 0.42),
      Offset(0.54, 0.42),
    ];
    const k = 0.62;
    final dx = s.width * (1 - k) / 2;
    final dy = s.height * (1 - k) / 2;
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = Offset(dx + pts[i].dx * s.width * k, dy + pts[i].dy * s.height * k);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  Path _trim(Path src, double t) {
    final out = Path();
    for (final m in src.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * t), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (box <= 0) return;
    final c = size.center(Offset.zero);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(0.6 + 0.4 * box);
    canvas.translate(-c.dx, -c.dy);

    final op = box.clamp(0.0, 1.0);
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * 0.28),
    );

    final glowAmount = 0.18 + 0.22 * pulse + 0.35 * flash;
    canvas.drawRRect(
      rrect,
      Paint()
        // ✅ تم التعديل
        ..color = color.withValues(alpha: glowAmount * op)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

    canvas.drawRRect(
      rrect,
      // ✅ تم التعديل
      Paint()..color = const Color(0xFF0D2440).withValues(alpha: op),
    );

    canvas.drawPath(
      _trim(Path()..addRRect(rrect), border),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    final bolt = _boltPath(size);

    if (boltStroke > 0) {
      canvas.drawPath(
        _trim(bolt, boltStroke),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }

    if (boltFill > 0) {
      canvas.drawPath(
        bolt,
        Paint()
          // ✅ تم التعديل
          ..color = color.withValues(alpha: (0.5 + 0.4 * flash + 0.3 * pulse) * boltFill)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawPath(
        bolt,
        Paint()
          // ✅ تم التعديل
          ..color = Color.lerp(color, Colors.white, 0.6 * flash)!
              .withValues(alpha: boltFill),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VoltLogoPainter old) =>
      old.box != box ||
      old.border != border ||
      old.boltStroke != boltStroke ||
      old.boltFill != boltFill ||
      old.flash != flash ||
      old.pulse != pulse;
}
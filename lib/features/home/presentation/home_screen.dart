import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/router/app_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tools = <_ReferenceCardItem>[
      _ReferenceCardItem(
        titleAr: 'توزيع الأحمال',
        titleEn: 'Load Distribution',
        illustrationType: _ToolIllustrationType.houseLoad,
        gradientColors: const [Color(0xFF0A2346), Color(0xFF081B38)],
        glowColor: const Color(0xFF00E5FF),
        route: '/load-distribution',
      ),
      _ReferenceCardItem(
        titleAr: 'الحاسبة الكهربائية',
        titleEn: 'Electrical Calculator',
        illustrationType: _ToolIllustrationType.calculator,
        gradientColors: const [Color(0xFF0B224E), Color(0xFF08193B)],
        glowColor: const Color(0xFF00D9FF),
        route: '/general-calc',
      ),
      _ReferenceCardItem(
        titleAr: 'محركات الكهرباء',
        titleEn: 'Electric Motors',
        illustrationType: _ToolIllustrationType.motor,
        gradientColors: const [Color(0xFF072B4F), Color(0xFF071D3A)],
        glowColor: const Color(0xFF00D9FF),
        route: '/motors',
      ),
      _ReferenceCardItem(
        titleAr: 'اختيار مقاطع الكابلات',
        titleEn: 'Cable Sizing',
        illustrationType: _ToolIllustrationType.cables,
        gradientColors: const [Color(0xFF131D4E), Color(0xFF0B1437)],
        glowColor: const Color(0xFF3B82F6),
        route: '/cable-sizing',
      ),
      _ReferenceCardItem(
        titleAr: 'الحماية الكهربائية',
        titleEn: 'Electrical Protection',
        illustrationType: _ToolIllustrationType.shield,
        gradientColors: const [Color(0xFF0A2351), Color(0xFF071739)],
        glowColor: const Color(0xFF087CFF),
        route: '/protection',
      ),
      _ReferenceCardItem(
        titleAr: 'المحولات الكهربائية',
        titleEn: 'Power Transformers',
        illustrationType: _ToolIllustrationType.transformer,
        gradientColors: const [Color(0xFF08264E), Color(0xFF061836)],
        glowColor: const Color(0xFF00D9FF),
        route: '/transformers',
      ),
      _ReferenceCardItem(
        titleAr: 'مكتبة القوانين',
        titleEn: 'Formulas Library',
        illustrationType: _ToolIllustrationType.book,
        gradientColors: const [Color(0xFF151E54), Color(0xFF0B133B)],
        glowColor: const Color(0xFF60A5FA),
        route: '/library',
      ),
      _ReferenceCardItem(
        titleAr: ' التحكم الصناعيPLC',
        titleEn: 'PLC & Control',
        illustrationType: _ToolIllustrationType.plcCabinet,
        gradientColors: const [Color(0xFF0A2452), Color(0xFF081838)],
        glowColor: const Color(0xFF38BDF8),
        route: '/plc-control',
      ),
      _ReferenceCardItem(
        titleAr: 'حاسبة هبوط الجهد',
        titleEn: 'Voltage Drop',
        illustrationType: _ToolIllustrationType.voltageDrop,
        gradientColors: const [Color(0xFF0C234B), Color(0xFF081735)],
        glowColor: const Color(0xFFFFB300),
        route: '/voltage-drop',
      ),
      _ReferenceCardItem(
        titleAr: 'تحسين معامل القدرة',
        titleEn: 'Power Factor',
        illustrationType: _ToolIllustrationType.powerFactor,
        gradientColors: const [Color(0xFF0E2250), Color(0xFF081737)],
        glowColor: const Color(0xFF00E5FF),
        route: '/power-factor',
      ),
      _ReferenceCardItem(
        titleAr: 'منظومة التأريض',
        titleEn: 'Earthing System',
        illustrationType: _ToolIllustrationType.earthing,
        gradientColors: const [Color(0xFF092748), Color(0xFF071832)],
        glowColor: const Color(0xFF00E676),
        route: '/earthing',
      ),
      _ReferenceCardItem(
        titleAr: 'تشخيص الأعطال ',
        titleEn: 'Troubleshooting',
        illustrationType: _ToolIllustrationType.troubleshooting,
        gradientColors: const [Color(0xFF12214F), Color(0xFF091536)],
        glowColor: const Color(0xFF38BDF8),
        route: '/troubleshooting',
      ),
    ];

    // ✅ تم حذف Directionality ليتم التحكم في الاتجاه من app.dart (RTL/LTR)
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF050B1D) : AppColors.lightBackground,
        gradient: isDark
            ? const RadialGradient(
                center: Alignment(0.0, -0.75),
                radius: 1.2,
                colors: [
                  Color(0xFF0C1E4A),
                  Color(0xFF060E24),
                  Color(0xFF040816),
                ],
              )
            : null,
      ),
      child: Stack(
        children: [
          if (isDark)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: CustomPaint(
                painter: _CircuitLinesHeaderPainter(),
              ),
            ),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                    child: _buildReferenceHeader(context, ref, isAr, isDark),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.crossAxisExtent;
                      final cols = w >= 920 ? 3 : (w < 340 ? 1 : 2);
                      return SliverGrid(
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 100,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = tools[index];
                            return _ReferenceToolCard(
                              item: item,
                              isAr: isAr,
                              isDark: isDark,
                              onTap: () => context.go(item.route),
                            );
                          },
                          childCount: tools.length,
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    child: _buildReferenceBottomStatusBanner(
                      context,
                      isAr,
                      isDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceHeader(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    bool isDark,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);

    return Row(
      children: [
        InkWell(
          onTap: () => voltRootScaffoldKey.currentState?.openDrawer(),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 2.6,
                  decoration: BoxDecoration(
                    color: AppColors.electricCyan,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 22,
                  height: 2.6,
                  decoration: BoxDecoration(
                    color: AppColors.electricCyan,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 16,
                  height: 2.6,
                  decoration: BoxDecoration(
                    color: AppColors.electricCyan,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 36,
          height: 44,
          child: CustomPaint(
            painter: _GlowingLightningBoltPainter(),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VOLT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                  height: 1.0,
                  color: isDark ? Colors.white : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Smart Electrical Engineering',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? const Color(0xFFBAC8E0)
                      : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () => notifier.toggleLanguage(),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF08142C) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF193B73) : AppColors.lightBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 16,
                  color: AppColors.electricCyan,
                ),
                const SizedBox(width: 5),
                Text(
                  isAr ? 'EN' : 'AR',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () => notifier.toggleTheme(),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF08142C) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color:
                    isDark ? const Color(0xFF193B73) : AppColors.lightBorder,
                width: 1.2,
              ),
            ),
            child: Icon(
              isDark ? Icons.wb_sunny_rounded : Icons.dark_mode_rounded,
              size: 18,
              color: const Color(0xFFFFD54F),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReferenceBottomStatusBanner(
    BuildContext context,
    bool isAr,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFF081B3E),
                  Color(0xFF0B1F48),
                  Color(0xFF0A193B),
                ],
              )
            : AppColors.lightCardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF15478C) : AppColors.lightBorder,
          width: 1.3,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CustomPaint(
              painter: _RisingBarsIconPainter(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Volt AI',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color:
                            isDark ? const Color.fromARGB(255, 255, 255, 255) : AppColors.textPrimaryLight,
                      ),
                    ),
                    ],
                ),
                const SizedBox(height: 3),
                Text(
                  isAr
                      ? 'مساعدك الذكي في الهندسة الكهربائية   '
                      : 'Your smart assistant in electrical engineering',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFFA9B9D3)
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => context.go('/volt-ai'),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF00E5FF),
                    Color(0xFF2979FF),
                    Color(0xFF651FFF),
                  ],
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAr ? 'ابدأ المحادثة' : 'Start Chat',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.chat_bubble_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _ToolIllustrationType {
  houseLoad,
  calculator,
  motor,
  cables,
  shield,
  transformer,
  book,
  plcCabinet,
  voltageDrop,
  powerFactor,
  earthing,
  troubleshooting,
}

class _ReferenceCardItem {
  final String titleAr;
  final String titleEn;
  final _ToolIllustrationType illustrationType;
  final IconData? customIcon;
  final String? imageAssetPath;
  final List<Color> gradientColors;
  final Color glowColor;
  final String route;

  const _ReferenceCardItem({
    required this.titleAr,
    required this.titleEn,
    required this.illustrationType,
    this.customIcon,
    this.imageAssetPath,
    required this.gradientColors,
    required this.glowColor,
    required this.route,
  });
}

class _ReferenceToolCard extends StatefulWidget {
  final _ReferenceCardItem item;
  final bool isAr;
  final bool isDark;
  final VoidCallback onTap;

  const _ReferenceToolCard({
    required this.item,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_ReferenceToolCard> createState() => _ReferenceToolCardState();
}

class _ReferenceToolCardState extends State<_ReferenceToolCard> {
  bool _pressed = false;

  Widget _buildLeadingVisual() {
    if (widget.item.imageAssetPath != null &&
        widget.item.imageAssetPath!.isNotEmpty) {
      return Image.asset(
        widget.item.imageAssetPath!,
        width: 54,
        height: 54,
        fit: BoxFit.contain,
      );
    }

    if (widget.item.customIcon != null) {
      return Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: widget.item.glowColor.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.item.glowColor.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        child: Icon(
          widget.item.customIcon,
          size: 28,
          color: widget.item.glowColor,
        ),
      );
    }

    return SizedBox(
      width: 56,
      height: 66,
      child: CustomPaint(
        painter: _Tool3DIllustrationPainter(
          widget.item.illustrationType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isAr ? widget.item.titleAr : widget.item.titleEn;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 130),
        child: Container(
          decoration: BoxDecoration(
            gradient: widget.isDark
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.item.gradientColors,
                  )
                : AppColors.lightCardGradient,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _pressed
                  ? AppColors.electricCyan
                  : (widget.isDark
                      ? const Color(0xFF164A96)
                      : AppColors.lightBorder),
              width: _pressed ? 1.6 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.isDark
                    ? widget.item.glowColor.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              if (widget.isDark)
                Positioned(
                  left: -10,
                  top: 8,
                  bottom: 8,
                  width: 82,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              widget.item.glowColor.withValues(alpha: 0.22),
                          blurRadius: 26,
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  children: [
                    _buildLeadingVisual(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            title,
                            textAlign: TextAlign.right,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              color: widget.isDark
                                  ? Colors.white
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.isDark
                                    ? const Color(0xFF0A2458)
                                    : AppColors.lightCardElevated,
                                border: Border.all(
                                  color: const Color(0xFF2864B8),
                                  width: 1.1,
                                ),
                              ),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: widget.isDark
                                    ? Colors.white
                                    : AppColors.electricBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowingLightningBoltPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.62, size.height * 0.04)
      ..lineTo(size.width * 0.14, size.height * 0.54)
      ..lineTo(size.width * 0.48, size.height * 0.54)
      ..lineTo(size.width * 0.32, size.height * 0.96)
      ..lineTo(size.width * 0.88, size.height * 0.42)
      ..lineTo(size.width * 0.54, size.height * 0.42)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF80F8FF),
            Color(0xFF00D9FF),
            Color(0xFF087CFF),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Tool3DIllustrationPainter extends CustomPainter {
  final _ToolIllustrationType type;

  _Tool3DIllustrationPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);

    switch (type) {
      case _ToolIllustrationType.calculator:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-0.18);
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 40, height: 52),
          const Radius.circular(9),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
            ).createShader(rect.outerRect),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-14, -20, 28, 11),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFF06283D),
        );
        final btnPaint = Paint()..color = const Color(0xFF00F5D4);
        for (var r = 0; r < 3; r++) {
          for (var col = 0; col < 3; col++) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(-14.0 + col * 10.0, -4.0 + r * 8.5, 7.5, 5.5),
                const Radius.circular(2),
              ),
              btnPaint,
            );
          }
        }
        canvas.restore();
        break;

      case _ToolIllustrationType.houseLoad:
        final roof = Path()
          ..moveTo(c.dx, 6)
          ..lineTo(c.dx - 24, 28)
          ..lineTo(c.dx + 24, 28)
          ..close();
        canvas.drawPath(roof, Paint()..color = const Color(0xFFF59E0B));
        final walls = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx, 42), width: 38, height: 28),
          const Radius.circular(4),
        );
        canvas.drawRRect(walls, Paint()..color = const Color(0xFFD97706));
        final bolt = Path()
          ..moveTo(c.dx + 6, 20)
          ..lineTo(c.dx - 4, 38)
          ..lineTo(c.dx + 4, 38)
          ..lineTo(c.dx - 2, 54)
          ..lineTo(c.dx + 14, 34)
          ..lineTo(c.dx + 5, 34)
          ..close();
        canvas.drawPath(bolt, Paint()..color = const Color(0xFF00F5D4));
        break;

      case _ToolIllustrationType.cables:
        final colors = [
          const Color(0xFFF59E0B),
          const Color(0xFF38BDF8),
          const Color(0xFFEF4444),
        ];
        for (var i = 0; i < 3; i++) {
          canvas.save();
          canvas.translate(c.dx + (i - 1) * 11, c.dy + 5);
          canvas.rotate(-0.42 + i * 0.21);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-5, -4, 10, 24),
              const Radius.circular(3),
            ),
            Paint()..color = const Color(0xFF1E293B),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-4, -14, 8, 12),
              const Radius.circular(2),
            ),
            Paint()..color = colors[i],
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-2.5, -22, 5, 9),
              const Radius.circular(2),
            ),
            Paint()..color = const Color(0xFFD97706),
          );
          canvas.restore();
        }
        break;

      case _ToolIllustrationType.motor:
        final body = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx, c.dy + 2), width: 40, height: 30),
          const Radius.circular(7),
        );
        canvas.drawRRect(
          body,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF00E5FF), Color(0xFF0284C7)],
            ).createShader(body.outerRect),
        );
        final finPaint = Paint()
          ..color = const Color(0xFF082F49)
          ..strokeWidth = 2.0;
        for (var i = -8; i <= 8; i += 4) {
          canvas.drawLine(
            Offset(c.dx - 14, c.dy + 2 + i),
            Offset(c.dx + 14, c.dy + 2 + i),
            finPaint,
          );
        }
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset(c.dx - 23, c.dy + 2), width: 8, height: 7),
          Paint()..color = const Color(0xFF94A3B8),
        );
        break;

      case _ToolIllustrationType.transformer:
        final tank = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx, c.dy + 6), width: 42, height: 32),
          const Radius.circular(5),
        );
        canvas.drawRRect(
          tank,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF94A3B8), Color(0xFF475569)],
            ).createShader(tank.outerRect),
        );
        for (var i = -12; i <= 12; i += 6) {
          canvas.drawLine(
            Offset(c.dx + i, c.dy - 5),
            Offset(c.dx + i, c.dy + 18),
            Paint()
              ..color = const Color(0xFF1E293B)
              ..strokeWidth = 2.2,
          );
          if (i >= -6 && i <= 6) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(c.dx + i * 1.5, c.dy - 14),
                    width: 5,
                    height: 10),
                const Radius.circular(2),
              ),
              Paint()..color = const Color(0xFF38BDF8),
            );
          }
        }
        break;

      case _ToolIllustrationType.shield:
        final shield = Path()
          ..moveTo(c.dx, 6)
          ..lineTo(c.dx + 20, 15)
          ..quadraticBezierTo(c.dx + 20, 44, c.dx, 58)
          ..quadraticBezierTo(c.dx - 20, 44, c.dx - 20, 15)
          ..close();
        canvas.drawPath(
          shield,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF00E5FF), Color(0xFF1D4ED8)],
            ).createShader(Offset.zero & size),
        );
        final bolt = Path()
          ..moveTo(c.dx + 3, 17)
          ..lineTo(c.dx - 7, 34)
          ..lineTo(c.dx + 1, 34)
          ..lineTo(c.dx - 3, 48)
          ..lineTo(c.dx + 9, 30)
          ..lineTo(c.dx + 1, 30)
          ..close();
        canvas.drawPath(bolt, Paint()..color = const Color(0xFFFACC15));
        break;

      case _ToolIllustrationType.plcCabinet:
        for (var m = 0; m < 2; m++) {
          final modRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(c.dx - 9 + m * 18, c.dy + 2),
              width: 16,
              height: 44,
            ),
            const Radius.circular(4),
          );
          canvas.drawRRect(modRect, Paint()..color = const Color(0xFF334155));
          canvas.drawRRect(
            modRect,
            Paint()
              ..color = const Color(0xFF64748B)
              ..style = PaintingStyle.stroke,
          );
          for (var led = 0; led < 4; led++) {
            canvas.drawCircle(
              Offset(c.dx - 9 + m * 18, c.dy - 12 + led * 7),
              2.0,
              Paint()
                ..color = led.isEven
                    ? const Color(0xFF00E676)
                    : const Color(0xFF00E5FF),
            );
          }
        }
        break;

      case _ToolIllustrationType.voltageDrop:
        canvas.drawCircle(
          c,
          22,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
            ).createShader(Rect.fromCircle(center: c, radius: 22)),
        );
        canvas.drawCircle(
          c,
          22,
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final dropArrow = Path()
          ..moveTo(c.dx - 13, c.dy - 8)
          ..lineTo(c.dx - 3, c.dy + 1)
          ..lineTo(c.dx + 3, c.dy - 3)
          ..lineTo(c.dx + 12, c.dy + 9);
        canvas.drawPath(
          dropArrow,
          Paint()
            ..color = const Color(0xFFFFB300)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(c.dx + 12, c.dy + 9),
          3.2,
          Paint()..color = const Color(0xFFFFB300),
        );
        break;

      case _ToolIllustrationType.powerFactor:
        for (var i = 0; i < 2; i++) {
          final x = c.dx - 10 + i * 20;
          final capRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(x, c.dy + 5), width: 15, height: 34),
            const Radius.circular(4),
          );
          canvas.drawRRect(
            capRect,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF00E5FF), Color(0xFF0284C7)],
              ).createShader(capRect.outerRect),
          );
          canvas.drawCircle(
            Offset(x - 3, c.dy - 14),
            2.2,
            Paint()..color = const Color(0xFFFACC15),
          );
          canvas.drawCircle(
            Offset(x + 3, c.dy - 14),
            2.2,
            Paint()..color = const Color(0xFFFACC15),
          );
        }
        break;

      case _ToolIllustrationType.earthing:
        canvas.drawCircle(
          c,
          22,
          Paint()
            ..color = const Color(0xFF00E676).withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          c,
          21,
          Paint()
            ..color = const Color(0xFF00E676)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final earthPaint = Paint()
          ..color = const Color(0xFF00E676)
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            Offset(c.dx, c.dy - 13), Offset(c.dx, c.dy + 1), earthPaint);
        canvas.drawLine(
            Offset(c.dx - 13, c.dy + 1), Offset(c.dx + 13, c.dy + 1), earthPaint);
                canvas.drawLine(
            Offset(c.dx - 4, c.dy + 11), Offset(c.dx + 4, c.dy + 11), earthPaint);
            
                break;

      case _ToolIllustrationType.troubleshooting:
        final meterBody = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 34, height: 46),
          const Radius.circular(7),
        );
        canvas.drawRRect(
          meterBody,
          Paint()..color = const Color(0xFFF59E0B),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(c.dx, c.dy - 11), width: 24, height: 12),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF0F172A),
        );
        canvas.drawCircle(
          Offset(c.dx, c.dy + 7),
          8.5,
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawLine(
          Offset(c.dx, c.dy + 7),
          Offset(c.dx + 5, c.dy + 2),
          Paint()
            ..color = const Color(0xFF00E5FF)
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
        break;

      case _ToolIllustrationType.book:
      default:
        final leftPage = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx - 11, c.dy + 2), width: 20, height: 34),
          const Radius.circular(4),
        );
        final rightPage = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(c.dx + 11, c.dy + 2), width: 20, height: 34),
          const Radius.circular(4),
        );
        canvas.drawRRect(leftPage, Paint()..color = const Color(0xFFE0F2FE));
        canvas.drawRRect(rightPage, Paint()..color = const Color(0xFFBAE6FD));
        final linePaint = Paint()
          ..color = const Color(0xFF0284C7)
          ..strokeWidth = 1.8;
        for (var l = -8; l <= 8; l += 5) {
          canvas.drawLine(
              Offset(c.dx - 17, c.dy + l), Offset(c.dx - 5, c.dy + l), linePaint);
          canvas.drawLine(
              Offset(c.dx + 5, c.dy + l), Offset(c.dx + 17, c.dy + l), linePaint);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RisingBarsIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final barPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFF087CFF), Color(0xFF00E5FF)],
      ).createShader(Offset.zero & size);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, size.height * 0.58, 6, size.height * 0.34),
        const Radius.circular(2),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(13, size.height * 0.40, 6, size.height * 0.52),
        const Radius.circular(2),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(23, size.height * 0.22, 6, size.height * 0.70),
        const Radius.circular(2),
      ),
      barPaint,
    );

    final arrow = Path()
      ..moveTo(3, size.height * 0.48)
      ..lineTo(15, size.height * 0.28)
      ..lineTo(27, size.height * 0.10);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = const Color(0xFF00F0FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CircuitLinesHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF00D9FF).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final path1 = Path()
      ..moveTo(size.width * 0.55, 0)
      ..lineTo(size.width * 0.45, 70)
      ..lineTo(size.width * 0.50, 95)
      ..lineTo(size.width * 0.38, 160);
    final path2 = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.62, 65)
      ..lineTo(size.width * 0.68, 90)
      ..lineTo(size.width * 0.56, 155);

    canvas.drawPath(path1, p);
    canvas.drawPath(path2, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
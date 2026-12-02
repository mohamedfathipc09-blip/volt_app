import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ لفتح تطبيق البريد
import '../../features/auth_profile/presentation/profile_settings_screen.dart';
import '../../features/cable_sizing/presentation/cable_sizing_screen.dart';
import '../../features/earthing/presentation/earthing_screen.dart';
import '../../features/general_calculations/presentation/general_calc_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/load_distribution/presentation/load_distribution_screen.dart';
import '../../features/motors/presentation/motors_screen.dart';
import '../../features/plc_control/presentation/plc_control_screen.dart';
import '../../features/power_factor/presentation/power_factor_screen.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/protection/presentation/protection_screen.dart';
import '../../features/reference_library/presentation/reference_library_screen.dart';
import '../../features/transformers/presentation/transformers_screen.dart';
import '../../features/troubleshooting/presentation/elevator_faults_page.dart';
import '../../features/troubleshooting/presentation/troubleshooting_screen.dart';
import '../../features/unit_converter/presentation/unit_converter_screen.dart';
import '../../features/volt_ai/presentation/volt_ai_screen.dart';
import '../../features/voltage_drop/presentation/voltage_drop_screen.dart';
import '../constants/app_colors.dart';
import '../localization/app_localizations.dart';

final GlobalKey<ScaffoldState> voltRootScaffoldKey = GlobalKey<ScaffoldState>();

final appRouterProvider = Provider<GoRouter>((ref) {
    return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return VoltMainShell(navigationShell: navigationShell);
        },
        branches: [
          // 0: الرئيسية (Home)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(path: 'general-calc', builder: (context, state) => const GeneralCalcScreen()),
                  GoRoute(path: 'load-distribution', builder: (context, state) => const LoadDistributionScreen()),
                  GoRoute(path: 'cable-sizing', builder: (context, state) => const CableSizingScreen()),
                  GoRoute(path: 'voltage-drop', builder: (context, state) => const VoltageDropScreen()),
                  GoRoute(path: 'protection', builder: (context, state) => const ProtectionScreen()),
                  GoRoute(path: 'motors', builder: (context, state) => const MotorsScreen()),
                  GoRoute(path: 'transformers', builder: (context, state) => const TransformersScreen()),
                  GoRoute(path: 'power-factor', builder: (context, state) => const PowerFactorScreen()),
                  GoRoute(path: 'earthing', builder: (context, state) => const EarthingScreen()),
                  GoRoute(path: 'plc-control', builder: (context, state) => const PlcControlScreen()),
                  GoRoute(path: 'troubleshooting', builder: (context, state) => const TroubleshootingScreen()),
                  GoRoute(path: 'elevator-faults', builder: (context, state) => const ElevatorFaultsPage()),
                  GoRoute(path: 'unit-converter', builder: (context, state) => const UnitConverterScreen()),
                  // ✅ مسار سياسة الخصوصية
                  GoRoute(path: 'privacy', builder: (context, state) => const PlaceholderScreen(title: 'Privacy Policy')),
                ],
              ),
            ],
          ),
          // 1: المشاريع (Projects)
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/projects', builder: (context, state) => const ProjectsScreen()),
            ],
          ),
          // 2: المساعد الذكي (Volt AI)
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/volt-ai', builder: (context, state) => const VoltAiScreen()),
            ],
          ),
          // 3: المكتبة (Library)
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/library', builder: (context, state) => const ReferenceLibraryScreen()),
            ],
          ),
          // 4: الحسابات والإعدادات (Profile / Settings)
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (context, state) => const ProfileSettingsScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

class VoltMainShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const VoltMainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ✅ إضافة Directionality هنا لفرض الاتجاه على كل الشاشات
    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        key: voltRootScaffoldKey,
        drawer: _VoltNavigationDrawer(
          isAr: isAr,
          isDark: isDark,
          navigationShell: navigationShell,
        ),
        body: navigationShell,
        bottomNavigationBar: _VoltReferenceBottomNavBar(
          currentIndex: navigationShell.currentIndex,
          isAr: isAr,
          isDark: isDark,
          onTap: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}

/// شريط التنقل السفلي المطابق للصورة المرجعية مع القمة المثلثة المضيئة
class _VoltReferenceBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final bool isAr;
  final bool isDark;
  final ValueChanged<int> onTap;

  const _VoltReferenceBottomNavBar({
    required this.currentIndex,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: SizedBox(
        height: 82,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PeakedBottomBarPainter(isDark: isDark),
              ),
            ),
            SafeArea(
              top: false,
              child: SizedBox(
                height: 74,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildTabItem(index: 0, icon: Icons.home_filled, label: isAr ? 'الرئيسية' : 'Home'),
                    _buildTabItem(index: 1, icon: Icons.folder_open_rounded, label: isAr ? 'المشاريع' : 'Projects'),
                    _buildCenterAiChipTab(),
                    _buildTabItem(index: 3, icon: Icons.menu_book_rounded, label: isAr ? 'المكتبة' : 'Library'),
                    _buildTabItem(index: 4, icon: Icons.settings_rounded, label: isAr ? 'الإعدادات' : 'Settings'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({required int index, required IconData icon, required String label}) {
    final isSelected = currentIndex == index;
    final activeColor = const Color(0xFF00E5FF);
    final inactiveColor = isDark ? const Color(0xFFD0DCF0) : AppColors.textSecondaryLight;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 26, color: isSelected ? activeColor : inactiveColor),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ دالة الأيقونة المركزية (AI) معدلة لتتناسب مع الوضع الفاتح والداكن
  Widget _buildCenterAiChipTab() {
    final isSelected = currentIndex == 2;

    // تحديد الألوان بناءً على الوضع
    final boxColor = isDark ? const Color(0xFF071A3E) : const Color.fromARGB(255, 255, 255, 255);
    final borderColor = const Color(0xFF00E5FF); 
    final textColor = isDark ? const Color(0xFF00F0FF) : const Color.fromARGB(255, 2, 115, 167);
    final labelColor = isDark ? const Color.fromARGB(255, 255, 255, 255) : const Color.fromARGB(255, 45, 45, 45);

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(2),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 44,
              decoration: BoxDecoration(
                color: boxColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: isSelected ? 2.0 : 1.5),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withValues(alpha: isDark ? 0.45 : 0.25),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                'AI',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Volt AI',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeakedBottomBarPainter extends CustomPainter {
  final bool isDark;
  _PeakedBottomBarPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final midX = size.width / 2;
    final topY = 12.0;
    final peakY = 0.0;

    final bgPath = Path()
      ..moveTo(0, topY)
      ..lineTo(midX - 54, topY)
      ..lineTo(midX, peakY)
      ..lineTo(midX + 54, topY)
      ..lineTo(size.width, topY)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(bgPath, Paint()..color = isDark ? const Color(0xFF060E22) : Colors.white);

    final borderPath = Path()
      ..moveTo(0, topY)
      ..lineTo(midX - 54, topY)
      ..lineTo(midX, peakY)
      ..lineTo(midX + 54, topY)
      ..lineTo(size.width, topY);

    canvas.drawPath(borderPath, Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.45)..style = PaintingStyle.stroke..strokeWidth = 3.5..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawPath(borderPath, Paint()..color = const Color(0xFF00D9FF)..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VoltNavigationDrawer extends ConsumerWidget {
  final bool isAr;
  final bool isDark;
  final StatefulNavigationShell navigationShell;

  const _VoltNavigationDrawer({required this.isAr, required this.isDark, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // الهيدر
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: isDark ? AppColors.heroAiBannerGradient : AppColors.electricButtonGradient,
                border: const Border(bottom: BorderSide(color: AppColors.borderNavy)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.electricCyan.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.electricCyan),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: AppColors.electricCyan, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('VOLT', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                        Text(AppStrings.tr(isAr, 'الهندسة الكهربائية الذكية', 'Smart Electrical Engineering'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // القائمة الجانبية
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _drawerItem(context, icon: Icons.settings_rounded, title: AppStrings.tr(isAr, 'الإعدادات العامة', 'General Settings'), route: '/profile'),
                  _drawerItem(context, icon: Icons.privacy_tip_rounded, title: AppStrings.tr(isAr, 'سياسة الخصوصية', 'Privacy Policy'), route: '/privacy'),
                  
                  const Divider(height: 24),

                  // الوضع الداكن
                  SwitchListTile(
                    secondary: Icon(settings.themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: AppColors.electricCyan),
                    title: Text(AppStrings.tr(isAr, 'الوضع الداكن', 'Dark Theme Mode')),
                    value: settings.themeMode == ThemeMode.dark,
                    onChanged: (_) => notifier.toggleTheme(),
                  ),

                  // ✅ القسم السفلي: الإيميل + توقيع المطور
                  const SizedBox(height: 20),
                  const Divider(),
                  
                  // البريد الإلكتروني
                  ListTile(
                    leading: const Icon(Icons.email_rounded, color: AppColors.electricCyan),
                    title: const Text('mohamedfathi0902@gmail.com', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: Text(AppStrings.tr(isAr, '    ', 'Contact us via email')),
                    onTap: () async {
                      final Uri emailLaunchUri = Uri(
                        scheme: 'mailto',
                        path: 'mohamedfathi0902@gmail.com', // ✅ تم تصحيح البريد هنا
                        queryParameters: {'subject': 'Inquiry about VOLT App'},
                      );
                      if (await canLaunchUrl(emailLaunchUri)) {
                        await launchUrl(emailLaunchUri);
                      } else {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(AppStrings.tr(isAr, 'لا يوجد تطبيق بريد مثبت', 'No email app installed'))),
                          );
                        }
                      }
                    },
                  ),

                  // ✅ توقيع المطور بتصميم احترافي (باللغة الإنجليزية)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        gradient: isDark 
                            ? const LinearGradient(colors: [Color(0xFF0C1E4A), Color(0xFF060E24)])
                            : const LinearGradient(colors: [Colors.blueAccent, Colors.blue]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.electricCyan.withValues(alpha: 0.3), width: 1),
                      ),
                      child: Column(
                        children: const [
                          Icon(Icons.code_rounded, color: Colors.white, size: 24),
                          SizedBox(height: 8),
                          Text(
                            'Developed by',
                            style: TextStyle(fontSize: 10, color: Colors.white70, letterSpacing: 1.2),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'mohamed fathi',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(BuildContext context, {required IconData icon, required String title, required String route}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.electricCyan, size: 22),
      title: Text(title, style: const TextStyle(fontSize: 13.5)),
      trailing: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18),
      onTap: () {
        Navigator.of(context).pop();
        context.go(route);
      },
    );
  }
}

// ✅ شاشة مؤقتة للصفحة الثابتة
class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title - Coming Soon', style: const TextStyle(fontSize: 18))),
    );
  }
}
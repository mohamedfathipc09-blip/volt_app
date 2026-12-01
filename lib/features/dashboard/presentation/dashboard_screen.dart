import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/safety_warnings.dart';
import '../../../core/localization/app_localizations.dart';

class EngineeringModuleItem {
  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final IconData icon;
  final String route;
  final Color accentColor;

  const EngineeringModuleItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.icon,
    required this.route,
    this.accentColor = AppColors.electricCyan,
  });
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const List<EngineeringModuleItem> modules = [
    EngineeringModuleItem(
      id: 'electrical_calc',
      titleAr: 'الحاسبة الكهربائية الشاملة',
      titleEn: 'Electrical Calculator',
      subtitleAr: 'V, I, R, P, Q, S, Z, PF (1Φ / 3Φ / DC)',
      subtitleEn: 'V, I, R, P, Q, S, Z, PF (1Φ / 3Φ / DC)',
      icon: Icons.calculate_outlined,
      route: '/module/electrical_calc',
    ),
    EngineeringModuleItem(
      id: 'load_calc',
      titleAr: 'حساب الأحمال الكهربائية',
      titleEn: 'Load Calculator',
      subtitleAr: 'الحمل المتصل، أقصى طلب، واستهلاك kWh',
      subtitleEn: 'Connected Load, Max Demand & kWh',
      icon: Icons.bolt_outlined,
      route: '/module/load_calc',
    ),
    EngineeringModuleItem(
      id: 'cable_sizing',
      titleAr: 'حساب مقاطع الكابلات',
      titleEn: 'Cable Sizing',
      subtitleAr: 'نحاس/ألومنيوم، XLPE/PVC، معاملات التصحيح',
      subtitleEn: 'Cu/Al, XLPE/PVC & Derating Factors',
      icon: Icons.cable_outlined,
      route: '/module/cable_sizing',
    ),
    EngineeringModuleItem(
      id: 'voltage_drop',
      titleAr: 'حساب هبوط الجهد',
      titleEn: 'Voltage Drop',
      subtitleAr: 'فحص نسبة الهبوط ومطابقة الكود (DC/AC)',
      subtitleEn: 'Drop % & Code Compliance (DC/AC)',
      icon: Icons.trending_down_outlined,
      route: '/module/voltage_drop',
    ),
    EngineeringModuleItem(
      id: 'motor_calc',
      titleAr: 'حسابات المحركات',
      titleEn: 'Motor Calculator',
      subtitleAr: 'FLC، العزم، الانزلاق، DOL، Y/Δ، VFD',
      subtitleEn: 'FLC, Torque, Slip, DOL, Y/Δ, VFD',
      icon: Icons.settings_input_component_outlined,
      route: '/module/motor_calc',
    ),
    EngineeringModuleItem(
      id: 'power_factor',
      titleAr: 'تحسين معامل القدرة',
      titleEn: 'Power Factor Correction',
      subtitleAr: 'حساب سعة بنك المكثفات (kVAR)',
      subtitleEn: 'Capacitor Bank Sizing (kVAR)',
      icon: Icons.speed_outlined,
      route: '/module/power_factor',
    ),
    EngineeringModuleItem(
      id: 'protection',
      titleAr: 'الحمايات والقواطع',
      titleEn: 'Circuit Breaker & Protection',
      subtitleAr: 'MCB, MCCB, ACB, RCD وتنسيق الحمايات',
      subtitleEn: 'MCB, MCCB, ACB, RCD & Selectivity',
      icon: Icons.shield_outlined,
      route: '/module/protection',
    ),
    EngineeringModuleItem(
      id: 'distribution',
      titleAr: 'توزيع الأحمال واللوحات',
      titleEn: 'Electrical Distribution',
      subtitleAr: 'MDB / SMDB / DB وموازنة الفازات R-Y-B',
      subtitleEn: 'MDB / SMDB / DB & R-Y-B Balancing',
      icon: Icons.account_tree_outlined,
      route: '/module/distribution',
    ),
    EngineeringModuleItem(
      id: 'transformer',
      titleAr: 'حسابات المحولات',
      titleEn: 'Transformer Calculator',
      subtitleAr: 'kVA، تيار القصر، المعاوقة %Z، ونسبة التحميل',
      subtitleEn: 'kVA, Short Circuit, %Z & Loading',
      icon: Icons.transform_outlined,
      route: '/module/transformer',
    ),
    EngineeringModuleItem(
      id: 'earthing',
      titleAr: 'التأريض والحماية',
      titleEn: 'Grounding & Earthing',
      subtitleAr: 'مقاومة الأرضي، موصل التأريض، أنظمة TN/TT/IT',
      subtitleEn: 'Earth Resistance, CPC & TN/TT/IT',
      icon: Icons.electrical_services_outlined,
      route: '/module/earthing',
    ),
    EngineeringModuleItem(
      id: 'plc_control',
      titleAr: 'التحكم الصناعي PLC',
      titleEn: 'PLC & Industrial Control',
      subtitleAr: 'Ladder Logic، الحساسات، الكونتاكتور، VFD',
      subtitleEn: 'Ladder Logic, Sensors, Contactors, VFD',
      icon: Icons.memory_outlined,
      route: '/module/plc_control',
    ),
    EngineeringModuleItem(
      id: 'troubleshooting',
      titleAr: 'تحليل الأعطال والمرجع',
      titleEn: 'Troubleshooting & Formulas',
      subtitleAr: 'تشخيص الأعطال، القوانين، والرسومات',
      subtitleEn: 'Fault Diagnosis, Formulas & Diagrams',
      icon: Icons.troubleshoot_outlined,
      route: '/module/troubleshooting',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 900
        ? 4
        : screenWidth > 600
            ? 3
            : 2;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.electricCyan.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.electricCyan, width: 1.2),
              ),
              child: const Icon(Icons.electric_bolt, color: AppColors.electricCyan, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VOLT',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 18,
                  ),
                ),
                Text(
                  AppStrings.tr(isAr, 'المساعد الهندسي الكهربائي الذكي', 'Smart Electrical Engineering'),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // اختيار المعيار الهندسي (IEC / NEC / BS)
          PopupMenuButton<String>(
            initialValue: settings.activeStandard,
            onSelected: (std) => ref.read(appSettingsProvider.notifier).setStandard(std),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'IEC 60364', child: Text('IEC 60364 (International)')),
              PopupMenuItem(value: 'NEC NFPA 70', child: Text('NEC NFPA 70 (US)')),
              PopupMenuItem(value: 'BS 7671', child: Text('BS 7671 (UK)')),
            ],
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.electricBlue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.electricCyan.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_outlined, size: 15, color: AppColors.electricCyan),
                  const SizedBox(width: 4),
                  Text(
                    settings.activeStandard,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          // زر تبديل اللغة AR / EN
          IconButton(
            tooltip: isAr ? 'English' : 'العربية',
            onPressed: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
            icon: Text(
              isAr ? 'EN' : 'ع',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          // زر الوضع الليلي / النهاري
          IconButton(
            onPressed: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
            icon: Icon(
              settings.themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // شريط التنبيه الهندسي والمعياري
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.electricBlue.withValues(alpha: 0.25),
                    AppColors.deepNavy,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderNavy),
              ),
              child: Row(
                children: [
                  const Icon(Icons.engineering_outlined, color: AppColors.electricCyan, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isAr
                          ? SafetyWarnings.generalDisclaimerAr
                          : SafetyWarnings.generalDisclaimerEn,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // شبكة الأقسام الهندسية الـ 12
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                // التعديل هنا: تقليل النسبة لزيادة الطول ومنع الـ Overflow
                childAspectRatio: 0.9, 
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final mod = modules[index];
                  return _ModuleCard(module: mod, isAr: isAr);
                },
                childCount: modules.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final EngineeringModuleItem module;
  final bool isAr;

  const _ModuleCard({required this.module, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero, // تعديل: إزالة المارجن الافتراضي
      child: InkWell(
        onTap: () => context.push(module.route, extra: module),
        child: Padding(
          padding: const EdgeInsets.all(12), // تعديل: تقليل البادينج
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // صف الأيقونة والسهم
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8), // تعديل: تقليل الحجم
                    decoration: BoxDecoration(
                      color: module.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(module.icon, color: module.accentColor, size: 22), // تعديل: تصغير الأيقونة
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textSecondaryDark),
                ],
              ),
              const SizedBox(height: 12), // تعديل: مسافة ثابتة بدل Spacer
              
              // مساحة النصوص (استخدام Expanded لمنع التمدد الزائد)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      isAr ? module.titleAr : module.titleEn,
                      maxLines: 2, // السماح بسطرين للعنوان
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13, // تصغير الخط قليلاً
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr ? module.subtitleAr : module.subtitleEn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5, // تصغير خط الوصف
                        color: AppColors.textSecondaryDark,
                        height: 1.2,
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
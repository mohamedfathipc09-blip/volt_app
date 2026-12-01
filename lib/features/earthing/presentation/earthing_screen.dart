import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/earthing_calc_engine.dart';

class EarthingScreen extends ConsumerStatefulWidget {
  const EarthingScreen({super.key});

  @override
  ConsumerState<EarthingScreen> createState() => _EarthingScreenState();
}

class _EarthingScreenState extends ConsumerState<EarthingScreen> {
  final _rhoCtrl = TextEditingController(text: '100');
  final _rodLenCtrl = TextEditingController(text: '2.4');
  final _rodDiaCtrl = TextEditingController(text: '16');
  final _rodsCountCtrl = TextEditingController(text: '3');
  final _phaseMm2Ctrl = TextEditingController(text: '35');
  final _ifKaCtrl = TextEditingController(text: '8');

  @override
  void dispose() {
    _rhoCtrl.dispose();
    _rodLenCtrl.dispose();
    _rodDiaCtrl.dispose();
    _rodsCountCtrl.dispose();
    _phaseMm2Ctrl.dispose();
    _ifKaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    final out = EarthingCalcEngine.calculate(
      EarthingCalcInput(
        soilResistivityOhmM: double.tryParse(_rhoCtrl.text.trim()) ?? 100.0,
        rodLengthM: double.tryParse(_rodLenCtrl.text.trim()) ?? 2.4,
        rodDiameterMm: double.tryParse(_rodDiaCtrl.text.trim()) ?? 16.0,
        rodsCount: int.tryParse(_rodsCountCtrl.text.trim()) ?? 3,
        phaseConductorMm2: double.tryParse(_phaseMm2Ctrl.text.trim()) ?? 35.0,
        earthFaultCurrentKa: double.tryParse(_ifKaCtrl.text.trim()) ?? 8.0,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(isAr, 'حسابات التأريض وأنظمة الأرضي', 'Grounding & Earthing Systems'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _field(_rhoCtrl, AppStrings.tr(isAr, 'مقاومية التربة ρ (Ω·m)', 'Soil Resistivity (Ω·m)')),
                  _field(_rodLenCtrl, AppStrings.tr(isAr, 'طول القضيب L (m)', 'Rod Length (m)')),
                  _field(_rodDiaCtrl, AppStrings.tr(isAr, 'قطر القضيب d (mm)', 'Rod Diameter (mm)')),
                  _field(_rodsCountCtrl, AppStrings.tr(isAr, 'عدد القضبان N', 'Number of Rods')),
                  _field(_phaseMm2Ctrl, AppStrings.tr(isAr, 'مقطع الفازة (mm²)', 'Phase Size (mm²)')),
                  _field(_ifKaCtrl, AppStrings.tr(isAr, 'تيار العطل الأرضي (kA)', 'Fault Current (kA)')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(isAr, 'نتائج حساب التأريض وموصل الوقاية PE:', 'Earthing Calculation Results:'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                  ),
                  const Divider(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _box(AppStrings.tr(isAr, 'مقاومة الأرضي الكلية (Re)', 'Total Earth Resistance'),
                          '${out.totalEarthResistanceOhm.toStringAsFixed(2)} Ω'),
                      _box(AppStrings.tr(isAr, 'مقاومة القضيب الواحد', 'Single Rod Resistance'),
                          '${out.singleRodResistanceOhm.toStringAsFixed(2)} Ω'),
                      _box(AppStrings.tr(isAr, 'مقطع موصل التأريض (PE)', 'Recommended PE Size'),
                          '${out.recommendedPeTableMm2} mm² Cu'),
                      _box(AppStrings.tr(isAr, 'أقل مقطع حراري (Adiabatic)', 'Min Adiabatic PE'),
                          '${out.minPeAdiabaticMm2.toStringAsFixed(1)} mm²'),
                      _box(AppStrings.tr(isAr, 'أقصى جهد لمس آمن', 'Max Touch Voltage'),
                          '${out.maxPermissibleTouchVoltageV.toStringAsFixed(0)} V'),
                      _box(AppStrings.tr(isAr, 'أقصى جهد خطوة آمن', 'Max Step Voltage'),
                          '${out.maxPermissibleStepVoltageV.toStringAsFixed(0)} V'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.tr(isAr, 'دليل أنظمة التأريض القياسية (IEC 60364-1):', 'Standard Earthing Systems (TN / TT / IT):'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.electricCyan),
          ),
          const SizedBox(height: 8),
          ...EarthingSystemInfo.systems.map((sys) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  isAr ? sys.titleAr : sys.titleEn,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${isAr ? sys.descriptionAr : sys.descriptionEn}\n'
                    '• ${AppStrings.tr(isAr, "الاستخدام:", "Usage:")} ${isAr ? sys.usageAr : sys.usageEn}',
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 76) / 2,
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _box(String label, String val) {
    return Container(
      width: (MediaQuery.of(context).size.width - 76) / 2,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceNavy,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderNavy),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark)),
          const SizedBox(height: 4),
          Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.electricCyan)),
        ],
      ),
    );
  }
}
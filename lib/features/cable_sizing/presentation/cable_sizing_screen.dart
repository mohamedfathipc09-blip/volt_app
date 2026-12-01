import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/cable_sizing_engine.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';
import '../../../engineering_engine/calculators/voltage_drop_calc.dart';

class CableSizingScreen extends ConsumerStatefulWidget {
  const CableSizingScreen({super.key});

  @override
  ConsumerState<CableSizingScreen> createState() => _CableSizingScreenState();
}

class _CableSizingScreenState extends ConsumerState<CableSizingScreen> {
  final CircuitSystemType _systemType = CircuitSystemType.threePhaseAc;
  ConductorMaterial _material = ConductorMaterial.copper;
  CableInsulation _insulation = CableInsulation.xlpe90C;
  CableCoreConfig _coreConfig = CableCoreConfig.multiCore;
  InstallationMethod _installMethod = InstallationMethod.cableTrayE;
  bool _isArmored = true;
  double _ambientTempC = 45.0;
  int _groupingCount = 2;
  final double _maxDropPercent = 3.0;

  final _currentCtrl = TextEditingController(text: '100');
  final _voltageCtrl = TextEditingController(text: '400');
  final _lengthCtrl = TextEditingController(text: '80');
  final _pfCtrl = TextEditingController(text: '0.85');
  final _iscKaCtrl = TextEditingController(text: '10');

  @override
  void dispose() {
    _currentCtrl.dispose();
    _voltageCtrl.dispose();
    _lengthCtrl.dispose();
    _pfCtrl.dispose();
    _iscKaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;

    final res = CableSizingEngine.sizeCable(
      CableSizingInput(
        systemType: _systemType,
        loadCurrentA: double.tryParse(_currentCtrl.text.trim()) ?? 100.0,
        voltageV: double.tryParse(_voltageCtrl.text.trim()) ?? 400.0,
        cableLengthM: double.tryParse(_lengthCtrl.text.trim()) ?? 80.0,
        material: _material,
        insulation: _insulation,
        coreConfig: _coreConfig,
        isArmored: _isArmored,
        installMethod: _installMethod,
        ambientTempC: _ambientTempC,
        groupedCircuitsCount: _groupingCount,
        powerFactor: double.tryParse(_pfCtrl.text.trim()) ?? 0.85,
        maxVoltageDropPercent: _maxDropPercent,
        prospectiveIscKa: double.tryParse(_iscKaCtrl.text.trim()) ?? 10.0,
      ),
      standardCode: settings.activeStandard,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب واختيار مقاطع الكابلات',
            'Cable Sizing Calculator',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. مدخلات التصميم
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'بيانات الحمل وطريقة التمديد:',
                      'Load, Installation & Ambient Parameters:',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ✅ استخدام LayoutBuilder لضبط عرض الحقول
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(width: itemWidth, child: _field(_currentCtrl, AppStrings.tr(isAr, 'تيار الحمل Ib (A)', 'Load Current (A)'))),
                          SizedBox(width: itemWidth, child: _field(_lengthCtrl, AppStrings.tr(isAr, 'طول الكابل (m)', 'Cable Length (m)'))),
                          SizedBox(width: itemWidth, child: _field(_voltageCtrl, AppStrings.tr(isAr, 'الجهد (V)', 'System Voltage (V)'))),
                          SizedBox(width: itemWidth, child: _field(_pfCtrl, AppStrings.tr(isAr, 'معامل القدرة PF', 'Power Factor'))),
                          SizedBox(width: itemWidth, child: _field(_iscKaCtrl, AppStrings.tr(isAr, 'تيار القصر Isc (kA)', 'Short Circuit (kA)'))),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<ConductorMaterial>(
                              initialValue: _material,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'مادة الموصل', 'Material'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: [
                                DropdownMenuItem(value: ConductorMaterial.copper, child: Text(AppStrings.tr(isAr, 'نحاس (Cu)', 'Copper (Cu)'))),
                                DropdownMenuItem(value: ConductorMaterial.aluminum, child: Text(AppStrings.tr(isAr, 'ألومنيوم (Al)', 'Aluminum (Al)'))),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _material = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<CableInsulation>(
                              initialValue: _insulation,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'نوع العزل', 'Insulation'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: const [
                                DropdownMenuItem(value: CableInsulation.xlpe90C, child: Text('XLPE (90°C)')),
                                DropdownMenuItem(value: CableInsulation.pvc70C, child: Text('PVC (70°C)')),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _insulation = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<CableCoreConfig>(
                              initialValue: _coreConfig,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'تكوين القلوب', 'Cores'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: [
                                DropdownMenuItem(value: CableCoreConfig.multiCore, child: Text(AppStrings.tr(isAr, 'متعدد القلوب', 'Multi-Core'))),
                                DropdownMenuItem(value: CableCoreConfig.singleCore, child: Text(AppStrings.tr(isAr, 'أحادي القلب', 'Single-Core'))),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _coreConfig = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<InstallationMethod>(
                              initialValue: _installMethod,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'طريقة التركيب', 'Installation'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: [
                                DropdownMenuItem(value: InstallationMethod.cableTrayE, child: Text(AppStrings.tr(isAr, 'حامل كابلات (E)', 'Cable Tray (E)'))),
                                DropdownMenuItem(value: InstallationMethod.clippedDirectC, child: Text(AppStrings.tr(isAr, 'مثبت مباشرة (C)', 'Clipped (C)'))),
                                DropdownMenuItem(value: InstallationMethod.conduitInWallB1, child: Text(AppStrings.tr(isAr, 'داخل مواسير (B1)', 'Conduit (B1)'))),
                                DropdownMenuItem(value: InstallationMethod.undergroundDuctD1, child: Text(AppStrings.tr(isAr, 'مدفون بالأرض (D1)', 'Underground (D1)'))),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _installMethod = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<double>(
                              initialValue: _ambientTempC,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'درجة الحرارة', 'Ambient Temp'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: const [30.0, 35.0, 40.0, 45.0, 50.0, 55.0]
                                  .map((t) => DropdownMenuItem(value: t, child: Text('${t.toInt()} °C')))
                                  .toList(),
                              onChanged: (v) { if (v != null) setState(() => _ambientTempC = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<int>(
                              initialValue: _groupingCount,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'الكابلات المتجاورة', 'Grouped'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: const [1, 2, 3, 4, 6, 9]
                                  .map((g) => DropdownMenuItem(value: g, child: Text('$g Circuits')))
                                  .toList(),
                              onChanged: (v) { if (v != null) setState(() => _groupingCount = v); },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<bool>(
                              initialValue: _isArmored,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'التسليح', 'Armoring'),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: [
                                DropdownMenuItem(value: true, child: Text(AppStrings.tr(isAr, 'مسلح', 'Armored'))),
                                DropdownMenuItem(value: false, child: Text(AppStrings.tr(isAr, 'غير مسلح', 'Unarmored'))),
                              ],
                              onChanged: (v) { if (v != null) setState(() => _isArmored = v); },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. النتائج
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.electricCyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.electricCyan, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Text(
                          AppStrings.tr(isAr, 'مقطع الكابل الموصى به:', 'Recommended Cable Size:'),
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${res.recommendedSizeMm2} mm²  (${_material == ConductorMaterial.copper ? "Cu" : "Al"} / ${_insulation == CableInsulation.xlpe90C ? "XLPE" : "PVC"})',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.electricCyan),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAr ? res.selectionGoverningReasonAr : res.selectionGoverningReasonEn,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: AppColors.statusSafe, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'السعة الفعلية (Iz)', 'Derated (Iz)'), '${res.deratedAmpacityIz.toStringAsFixed(1)} A')),
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'السعة الجدولية (Iz0)', 'Tabulated (Iz0)'), '${res.baseAmpacityIz0.toStringAsFixed(1)} A')),
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'معامل التصحيح', 'Derating Factor'), '${(res.totalDeratingFactor * 100).toStringAsFixed(1)} %')),
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'هبوط الجهد', 'Voltage Drop'), '${res.voltageDropDetails.dropVolts.toStringAsFixed(2)} V (${res.voltageDropDetails.dropPercent.toStringAsFixed(2)}%)')),
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'المفاقيد الحرارية', 'Power Loss'), '${res.voltageDropDetails.powerLossKw.toStringAsFixed(2)} kW')),
                          SizedBox(width: itemWidth, child: _metricBox(AppStrings.tr(isAr, 'أقل مقطع للقصر', 'Min SC Size'), '${res.minSizeByShortCircuitMm2} mm²')),
                        ],
                      );
                    },
                  ),
                  const Divider(height: 24),
                  Text(
                    AppStrings.tr(isAr, 'خطوات التحقق:', 'Verification Steps:'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                  ),
                  const SizedBox(height: 8),
                  ...res.report.steps.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• ${isAr ? s.titleAr : s.titleEn}: ${s.resultWithUnit}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _metricBox(String label, String val) {
    return Container(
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
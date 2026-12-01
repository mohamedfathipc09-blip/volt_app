import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/protection_coord_engine.dart';

class ProtectionScreen extends ConsumerStatefulWidget {
  const ProtectionScreen({super.key});

  @override
  ConsumerState<ProtectionScreen> createState() => _ProtectionScreenState();
}

class _ProtectionScreenState extends ConsumerState<ProtectionScreen> {
  final _ibCtrl = TextEditingController(text: '52');
  final _izCtrl = TextEditingController(text: '75');
  final _iscKaCtrl = TextEditingController(text: '14');
  final _upstreamInCtrl = TextEditingController(text: '125');

  LoadApplicationCurve _curve = LoadApplicationCurve.inductiveCurveC;
  int _rcdMa = 30;
  bool _isMotorCircuit = false;

  @override
  void dispose() {
    _ibCtrl.dispose();
    _izCtrl.dispose();
    _iscKaCtrl.dispose();
    _upstreamInCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;

    final out = ProtectionCoordEngine.evaluate(
      ProtectionInput(
        designCurrentIb: double.tryParse(_ibCtrl.text.trim()) ?? 52.0,
        cableDeratedAmpacityIz: double.tryParse(_izCtrl.text.trim()) ?? 75.0,
        prospectiveShortCircuitKa:
            double.tryParse(_iscKaCtrl.text.trim()) ?? 14.0,
        loadCurveType: _curve,
        rcdSensitivityMa: _rcdMa,
        upstreamBreakerRatingA:
            double.tryParse(_upstreamInCtrl.text.trim()),
        isMotorCircuit: _isMotorCircuit,
      ),
      standardCode: settings.activeStandard,
    );

    final statusColor =
        out.isCableProtected ? AppColors.statusSafe : AppColors.statusDanger;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب الحمايات وتنسيق القواطع',
            'Protection & Coordination',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. المدخلات
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'معطيات الدائرة والكابل وتيار القصر:',
                      'Circuit, Cable & Short-Circuit Inputs:',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth =
                          (constraints.maxWidth - (10 * (crossAxisCount - 1))) /
                              crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _ibCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'تيار الحمل Ib (A)', 'Design Current Ib (A)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _izCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'سعة الكابل Iz (A)', 'Cable Ampacity Iz (A)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _iscKaCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'تيار القصر Isc (kA)', 'Short Circuit Isc (kA)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _upstreamInCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'القاطع الرئيسي (A)', 'Upstream Breaker (A)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<LoadApplicationCurve>(
                              initialValue: _curve,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'طبيعة الحمل', 'Load Curve')),
                              items: [
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.resistiveCurveB,
                                  child: Text(AppStrings.tr(isAr, 'Curve B (أومية)', 'Curve B (Resistive)')),
                                ),
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.inductiveCurveC,
                                  child: Text(AppStrings.tr(isAr, 'Curve C (حثية)', 'Curve C (Inductive)')),
                                ),
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.highInrushCurveD,
                                  child: Text(AppStrings.tr(isAr, 'Curve D (محركات)', 'Curve D (High Inrush)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _curve = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<int>(
                              initialValue: _rcdMa,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'حساسية RCD', 'RCD Sensitivity')),
                              items: [
                                DropdownMenuItem(value: 30, child: Text(AppStrings.tr(isAr, '30 mA (أشخاص)', '30 mA (Personnel)'))),
                                DropdownMenuItem(value: 100, child: Text(AppStrings.tr(isAr, '100 mA (معدات)', '100 mA (Equipment)'))),
                                DropdownMenuItem(value: 300, child: Text(AppStrings.tr(isAr, '300 mA (حريق)', '300 mA (Fire)'))),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _rcdMa = v);
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  // ✅ خيار المحرك
                  SwitchListTile(
                    title: Text(AppStrings.tr(isAr, 'هذه الدائرة محرك كهربائي', 'This is a Motor Circuit')),
                    value: _isMotorCircuit,
                    onChanged: (v) => setState(() => _isMotorCircuit = v),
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: statusColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          out.isCableProtected
                              ? Icons.verified_user_outlined
                              : Icons.gpp_bad_outlined,
                          color: statusColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            out.isCableProtected
                                ? AppStrings.tr(
                                    isAr,
                                    'محقق للأمان (Ib ≤ In ≤ Iz): القاطع (${out.nominalRatingInAmps} A) يحمي الكابل.',
                                    'Compliant (Ib ≤ In ≤ Iz): Breaker (${out.nominalRatingInAmps} A) protects the cable.',
                                  )
                                : AppStrings.tr(
                                    isAr,
                                    'خطر! القاطع (${out.nominalRatingInAmps} A) أكبر من سعة الكابل Iz! كبّر الكابل.',
                                    'DANGER! Breaker (${out.nominalRatingInAmps} A) exceeds cable Iz! Upsize cable.',
                                  ),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth =
                          (constraints.maxWidth - (10 * (crossAxisCount - 1))) /
                              crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _box(itemWidth, AppStrings.tr(isAr, 'القاطع (In)', 'Rated (In)'), '${out.nominalRatingInAmps} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'فئة القاطع', 'Device Family'), out.recommendedDeviceFamily),
                          _box(itemWidth, AppStrings.tr(isAr, 'سعة القطع (Icu)', 'Breaking (Icu)'), '${out.recommendedBreakingCapacityKa} kA'),
                          _box(itemWidth, AppStrings.tr(isAr, 'منحنى الفصل', 'Trip Curve'), out.tripCurveCode),
                          _box(itemWidth, AppStrings.tr(isAr, 'نطاق الفصل (Im)', 'Magnetic (Im)'), '${out.magneticTripMinAmps.toInt()} – ${out.magneticTripMaxAmps.toInt()} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'ضبط الأوفرلود', 'Overload Setting'), '${out.thermalOverloadMinAmps.toStringAsFixed(1)} – ${out.thermalOverloadMaxAmps.toStringAsFixed(1)} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'حماية التسرب', 'Earth Leakage'), '${out.nominalRatingInAmps} A / ${out.recommendedRcdMa} mA'),
                          _box(itemWidth, AppStrings.tr(isAr, 'الانتقائية', 'Selectivity'), out.isSelectivityAchieved ? AppStrings.tr(isAr, 'محققة', 'Pass') : AppStrings.tr(isAr, 'تحذير!', 'Warning!')),
                        ],
                      );
                    },
                  ),
                  
                  // 3. التحذيرات
                  if (out.report.warningsAr.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    ...out.report.warningsAr.asMap().entries.map((e) {
                      final msg = isAr ? out.report.warningsAr[e.key] : out.report.warningsEn[e.key];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.statusWarning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.statusWarning),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.statusWarning, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(msg, style: const TextStyle(fontSize: 12))),
                          ],
                        ),
                      );
                    }),
                  ],
                  
                  // 4. خطوات الحل
                  if (out.report.steps.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.tr(isAr, 'خطوات الحل الهندسي:', 'Solution Steps:'),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                    ),
                    const Divider(),
                    ...out.report.steps.map((s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isAr ? s.titleAr : s.titleEn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('${s.formulaUsed} → ${s.resultWithUnit}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryDark)),
                        ],
                      ),
                    )),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(double width, String label, String val) {
    return Container(
      width: width,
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
          Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.electricCyan)),
        ],
      ),
    );
  }
}
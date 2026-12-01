import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/motor_calc_engine.dart';

class MotorCalculatorScreen extends ConsumerStatefulWidget {
  const MotorCalculatorScreen({super.key});

  @override
  ConsumerState<MotorCalculatorScreen> createState() =>
      _MotorCalculatorScreenState();
}

class _MotorCalculatorScreenState extends ConsumerState<MotorCalculatorScreen> {
  MotorPhaseType _phaseType = MotorPhaseType.threePhase;
  final MotorMachineType _machineType = MotorMachineType.induction;
  MotorStarterType _starterType = MotorStarterType.starDelta;
  bool _isPowerInHp = false;
  int _poles = 4;

  final _powerCtrl = TextEditingController(text: '30');
  final _voltageCtrl = TextEditingController(text: '400');
  final _effCtrl = TextEditingController(text: '93.5');
  final _pfCtrl = TextEditingController(text: '0.86');
  final _freqCtrl = TextEditingController(text: '50');
  final _rpmCtrl = TextEditingController(text: '1470');

  @override
  void dispose() {
    _powerCtrl.dispose();
    _voltageCtrl.dispose();
    _effCtrl.dispose();
    _pfCtrl.dispose();
    _freqCtrl.dispose();
    _rpmCtrl.dispose();
    super.dispose();
  }

  void _applyMotorPreset(StandardMotorPreset p) {
    setState(() {
      _isPowerInHp = false;
      _powerCtrl.text = p.powerKw.toString();
      _effCtrl.text = (p.defaultEfficiency * 100).toStringAsFixed(1);
      _pfCtrl.text = p.defaultPf.toStringAsFixed(2);
      _rpmCtrl.text = p.defaultRpm.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;

    final out = MotorCalcEngine.calculate(
      MotorCalcInput(
        phaseType: _phaseType,
        machineType: _machineType,
        starterType: _starterType,
        powerValue: double.tryParse(_powerCtrl.text.trim()) ?? 30.0,
        isPowerInHp: _isPowerInHp,
        voltageV: double.tryParse(_voltageCtrl.text.trim()) ?? 400.0,
        efficiencyPercent: double.tryParse(_effCtrl.text.trim()) ?? 93.0,
        powerFactor: double.tryParse(_pfCtrl.text.trim()) ?? 0.86,
        frequencyHz: double.tryParse(_freqCtrl.text.trim()) ?? 50.0,
        polesCount: _poles,
        actualRotorRpm: double.tryParse(_rpmCtrl.text.trim()) ?? 1470.0,
      ),
      standardCode: settings.activeStandard,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حسابات المحركات الكهربائية',
            'Motor Calculator',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. قاعدة بيانات المحركات القياسية
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'محركات قياسية (IEC Standard Motors):',
                      'Standard IEC Motors Presets:',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: StandardMotorPreset.iecMotors.map((p) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 6, right: 2),
                          child: ActionChip(
                            label: Text('${p.powerKw} kW'),
                            onPressed: () => _applyMotorPreset(p),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. مدخلات المحرك
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // القدرة ووحدة القياس
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _powerCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(isAr, 'قدرة المحرك', 'Motor Power'),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('kW')),
                          ButtonSegment(value: true, label: Text('HP')),
                        ],
                        selected: {_isPowerInHp},
                        onSelectionChanged: (s) => setState(() => _isPowerInHp = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // الشبكة المتجاوبة للحقول
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // تحديد عدد الأعمدة بناءً على عرض الشاشة
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<MotorStarterType>(
                              initialValue: _starterType,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'طريقة البدء', 'Starter')),
                              items: const [
                                DropdownMenuItem(value: MotorStarterType.dol, child: Text('DOL')),
                                DropdownMenuItem(value: MotorStarterType.starDelta, child: Text('Star-Delta')),
                                DropdownMenuItem(value: MotorStarterType.softStarter, child: Text('Soft Starter')),
                                DropdownMenuItem(value: MotorStarterType.vfd, child: Text('VFD')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _starterType = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<MotorPhaseType>(
                              initialValue: _phaseType,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'الأطوار', 'Phases')),
                              items: [
                                DropdownMenuItem(
                                  value: MotorPhaseType.threePhase,
                                  child: Text(AppStrings.tr(isAr, 'ثلاثي 3Φ', '3-Phase')),
                                ),
                                DropdownMenuItem(
                                  value: MotorPhaseType.singlePhase,
                                  child: Text(AppStrings.tr(isAr, 'أحادي 1Φ', '1-Phase')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _phaseType = v;
                                    _voltageCtrl.text = v == MotorPhaseType.threePhase ? '400' : '230';
                                  });
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: DropdownButtonFormField<int>(
                              initialValue: _poles,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'الأقطاب', 'Poles')),
                              items: const [2, 4, 6, 8]
                                  .map((p) => DropdownMenuItem(value: p, child: Text('$p Poles')))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _poles = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _voltageCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'الجهد (V)', 'Voltage (V)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _effCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'الكفاءة η (%)', 'Efficiency (%)')),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _pfCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: 'PF (cos φ)'),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: TextField(
                              controller: _rpmCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'السرعة RPM', 'Rotor RPM')),
                              onChanged: (_) => setState(() {}),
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

          // 3. النتائج الهندسية
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(isAr, 'النتائج الهندسية ومهمات التشغيل:', 'Motor & Starter Sizing Results:'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const Divider(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _box(itemWidth, AppStrings.tr(isAr, 'تيار الحمل FLC', 'Full Load Current'),
                              '${out.fullLoadCurrentA.toStringAsFixed(1)} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'تيار البدء', 'Starting Current'),
                              '${out.startingCurrentA.toStringAsFixed(0)} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'القدرة (kW / HP)', 'Power (kW / HP)'),
                              '${out.shaftPowerKw.toStringAsFixed(1)} kW / ${out.shaftPowerHp.toStringAsFixed(1)} HP'),
                          _box(itemWidth, AppStrings.tr(isAr, 'العزم المقنن', 'Rated Torque'),
                              '${out.ratedTorqueNm.toStringAsFixed(1)} N·m'),
                          _box(itemWidth, AppStrings.tr(isAr, 'السرعة والانزلاق', 'Speed & Slip'),
                              '${out.synchronousSpeedRpm.toInt()} RPM (${out.slipPercent.toStringAsFixed(1)}%)'),
                          _box(itemWidth, AppStrings.tr(isAr, 'القاطع المقترح', 'Recommended Breaker'),
                              '${out.recommendedBreakerA} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'الكونتاكتور الرئيسي', 'Main Contactor'),
                              '≥ ${out.mainContactorMinA.toStringAsFixed(0)} A'),
                          _box(itemWidth, AppStrings.tr(isAr, 'ضبط الأوفرلود', 'Overload Relay'),
                              '${out.overloadRelaySettingA.toStringAsFixed(1)} A'),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. التحذيرات وخطوات الحل
          if (out.report.warningsAr.isNotEmpty)
            Card(
              color: AppColors.statusWarning.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: out.report.warningsAr.map((w) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.statusWarning, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(w, style: const TextStyle(fontSize: 12, color: AppColors.statusWarning))),
                    ],
                  )).toList(),
                ),
              ),
            ),
          if (out.report.steps.isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr(isAr, 'خطوات الحل الهندسي:', 'Engineering Solution Steps:'),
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
                ),
              ),
            ),
          ],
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
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/power_factor_engine.dart';

class PowerFactorScreen extends ConsumerStatefulWidget {
  const PowerFactorScreen({super.key});

  @override
  ConsumerState<PowerFactorScreen> createState() => _PowerFactorScreenState();
}

class _PowerFactorScreenState extends ConsumerState<PowerFactorScreen> {
  final _pKwCtrl = TextEditingController(text: '250');
  final _pf1Ctrl = TextEditingController(text: '0.74');
  final _pf2Ctrl = TextEditingController(text: '0.95');
  final _vCtrl = TextEditingController(text: '400');

  @override
  void dispose() {
    _pKwCtrl.dispose();
    _pf1Ctrl.dispose();
    _pf2Ctrl.dispose();
    _vCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    final out = PowerFactorEngine.calculate(
      PowerFactorInput(
        activePowerKw: double.tryParse(_pKwCtrl.text.trim()) ?? 250.0,
        existingPf: double.tryParse(_pf1Ctrl.text.trim()) ?? 0.74,
        targetPf: double.tryParse(_pf2Ctrl.text.trim()) ?? 0.95,
        voltageV: double.tryParse(_vCtrl.text.trim()) ?? 400.0,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب تحسين معامل القدرة (Capacitor Bank)',
            'Power Factor Correction Calculator',
          ),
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
                  _field(_pKwCtrl, AppStrings.tr(isAr, 'القدرة الفعالة P (kW)', 'Active Power (kW)')),
                  _field(_vCtrl, AppStrings.tr(isAr, 'جهد الشبكة (V)', 'System Voltage (V)')),
                  _field(_pf1Ctrl, AppStrings.tr(isAr, 'معامل القدرة الحالي PF1', 'Existing PF1')),
                  _field(_pf2Ctrl, AppStrings.tr(isAr, 'معامل القدرة المستهدف PF2', 'Target PF2')),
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.electricCyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.electricCyan),
                    ),
                    child: Column(
                      children: [
                        Text(AppStrings.tr(
                            isAr, 'سعة بنك المكثفات المطلوبة للتعويض:', 'Required Capacitor Bank Rating:')),
                        const SizedBox(height: 6),
                        Text(
                          '${out.requiredCapacitorKvar.toStringAsFixed(1)} kVAR  ➔  (Standard: ${out.recommendedBankStandardKvar} kVAR)',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _box(AppStrings.tr(isAr, 'التيار قبل التحسين', 'Current Before'),
                          '${out.currentBeforeA.toStringAsFixed(1)} A'),
                      _box(AppStrings.tr(isAr, 'التيار بعد التحسين', 'Current After'),
                          '${out.currentAfterA.toStringAsFixed(1)} A'),
                      _box(AppStrings.tr(isAr, 'نسبة خفض التيار', 'Current Reduction'),
                          '-${out.currentReductionPercent.toStringAsFixed(1)} %'),
                      _box(AppStrings.tr(isAr, 'القدرة الظاهرية قبل/بعد', 'kVA Before / After'),
                          '${out.kvaBefore.toInt()} ➔ ${out.kvaAfter.toInt()} kVA'),
                      _box(AppStrings.tr(isAr, 'السعة المكافئة (µF)', 'Equivalent Capacitance'),
                          '${out.capacitanceMicroFarads.toStringAsFixed(0)} µF'),
                      _box(AppStrings.tr(isAr, 'عدد مراحل المنظم المقترح', 'Recommended Steps'),
                          '${out.recommendedStepsCount} Steps'),
                    ],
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
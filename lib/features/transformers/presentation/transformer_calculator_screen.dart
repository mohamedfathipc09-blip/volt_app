import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/transformer_calc_engine.dart';

class TransformerCalculatorScreen extends ConsumerStatefulWidget {
  const TransformerCalculatorScreen({super.key});

  @override
  ConsumerState<TransformerCalculatorScreen> createState() =>
      _TransformerCalculatorScreenState();
}

class _TransformerCalculatorScreenState
    extends ConsumerState<TransformerCalculatorScreen> {
  bool _isThreePhase = true;
  double _selectedKva = 1000.0;

  final _v1Ctrl = TextEditingController(text: '11000');
  final _v2Ctrl = TextEditingController(text: '400');
  final _zPctCtrl = TextEditingController(text: '5.0');
  final _loadKwCtrl = TextEditingController(text: '650');
  final _pfCtrl = TextEditingController(text: '0.85');

  @override
  void dispose() {
    _v1Ctrl.dispose();
    _v2Ctrl.dispose();
    _zPctCtrl.dispose();
    _loadKwCtrl.dispose();
    _pfCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    final out = TransformerCalcEngine.calculate(
      TransformerCalcInput(
        isThreePhase: _isThreePhase,
        ratedKva: _selectedKva,
        primaryVoltageV: double.tryParse(_v1Ctrl.text.trim()) ?? 11000.0,
        secondaryVoltageV: double.tryParse(_v2Ctrl.text.trim()) ?? 400.0,
        impedancePercentZ: double.tryParse(_zPctCtrl.text.trim()) ?? 5.0,
        actualLoadKw: double.tryParse(_loadKwCtrl.text.trim()) ?? 650.0,
        loadPowerFactor: double.tryParse(_pfCtrl.text.trim()) ?? 0.85,
      ),
    );

    final isSafeLoad = out.loadingPercent <= 80.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(isAr, 'حاسبة المحولات الكهربائية', 'Transformer Calculator'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. بطاقة المدخلات
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(AppStrings.tr(isAr, 'ثلاثي الطور 3Φ', '3-Phase')),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(AppStrings.tr(isAr, 'أحادي الطور 1Φ', '1-Phase')),
                      ),
                    ],
                    selected: {_isThreePhase},
                    onSelectionChanged: (s) => setState(() => _isThreePhase = s.first),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<double>(
                    initialValue: _selectedKva,
                    decoration: InputDecoration(
                      labelText: AppStrings.tr(
                          isAr, 'القدرة القياسية للمحول (kVA)', 'Standard Rating (kVA)'),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: TransformerCalcEngine.standardRatingsKva
                        .map((k) => DropdownMenuItem(value: k, child: Text('${k.toInt()} kVA')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedKva = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  // ✅ استخدام LayoutBuilder لضبط عرض الحقول تلقائياً
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(width: itemWidth, child: _field(_v1Ctrl, AppStrings.tr(isAr, 'جهد الابتدائي V1 (V)', 'Primary V1 (V)'))),
                          SizedBox(width: itemWidth, child: _field(_v2Ctrl, AppStrings.tr(isAr, 'جهد الثانوي V2 (V)', 'Secondary V2 (V)'))),
                          SizedBox(width: itemWidth, child: _field(_zPctCtrl, AppStrings.tr(isAr, 'معاوقة المحول %Z', 'Impedance %Z'))),
                          SizedBox(width: itemWidth, child: _field(_loadKwCtrl, AppStrings.tr(isAr, 'الحمل الفعلي (kW)', 'Actual Load (kW)'))),
                          SizedBox(width: itemWidth, child: _field(_pfCtrl, AppStrings.tr(isAr, 'معامل القدرة PF', 'Power Factor'))),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. بطاقة النتائج
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(isAr, 'نتائج حسابات المحول وتيار القصر:', 'Transformer Calculation Results:'),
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
                          SizedBox(width: itemWidth, child: _box(AppStrings.tr(isAr, 'تيار الملف الابتدائي (I1)', 'Primary Current (I1)'), '${out.primaryCurrentA.toStringAsFixed(2)} A')),
                          SizedBox(width: itemWidth, child: _box(AppStrings.tr(isAr, 'تيار الملف الثانوي (I2)', 'Secondary Current (I2)'), '${out.secondaryCurrentA.toStringAsFixed(1)} A')),
                          SizedBox(width: itemWidth, child: _box(AppStrings.tr(isAr, 'تيار القصر بالثانوي (Isc)', 'Short-Circuit Current'), '${out.secondaryShortCircuitKa.toStringAsFixed(2)} kA')),
                          SizedBox(width: itemWidth, child: _box(AppStrings.tr(isAr, 'نسبة التحويل (V1/V2)', 'Voltage/Turns Ratio'), '${out.voltageRatio.toStringAsFixed(2)} : 1')),
                          SizedBox(width: itemWidth, child: _box(
                            AppStrings.tr(isAr, 'نسبة التحميل الفعلي', 'Transformer Loading %'),
                            '${out.loadingPercent.toStringAsFixed(1)} %',
                            color: isSafeLoad ? AppColors.statusSafe : AppColors.statusDanger,
                          )),
                          SizedBox(width: itemWidth, child: _box(AppStrings.tr(isAr, 'تنظيم الجهد (%VR)', 'Voltage Regulation'), '${out.voltageRegulationPercent.toStringAsFixed(2)} %')),
                        ],
                      );
                    },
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
        // ✅ ضبط التنسيق لمنع التداخل
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _box(String label, String val, {Color color = AppColors.electricCyan}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceNavy,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderNavy),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark)),
          const SizedBox(height: 6),
          Text(val, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        ],
      ),
    );
  }
}
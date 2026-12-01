import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';

class GeneralCalcScreen extends ConsumerStatefulWidget {
  const GeneralCalcScreen({super.key});

  @override
  ConsumerState<GeneralCalcScreen> createState() => _GeneralCalcScreenState();
}

class _GeneralCalcScreenState extends ConsumerState<GeneralCalcScreen> {
  bool _isThreePhase = true;
  bool _isMechanicalOutput = true; // ✅ الخيار الجديد

  final _voltageCtrl = TextEditingController(text: '400');
  final _powerKwCtrl = TextEditingController(text: '30');
  final _pfCtrl = TextEditingController(text: '0.85');
  final _effCtrl = TextEditingController(text: '0.92');
  final _hoursCtrl = TextEditingController(text: '8');
  final _tariffCtrl = TextEditingController(text: '0.18');

  @override
  void dispose() {
    _voltageCtrl.dispose();
    _powerKwCtrl.dispose();
    _pfCtrl.dispose();
    _effCtrl.dispose();
    _hoursCtrl.dispose();
    _tariffCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. قراءة المدخلات مع حماية من القسمة على صفر
    final v = (double.tryParse(_voltageCtrl.text) ?? 400.0).clamp(1.0, 100000.0);
    final pKw = (double.tryParse(_powerKwCtrl.text) ?? 30.0).clamp(0.001, 1000000.0);
    final pf = (double.tryParse(_pfCtrl.text) ?? 0.85).clamp(0.01, 1.0);
    final eff = (double.tryParse(_effCtrl.text) ?? 0.92).clamp(0.01, 1.0);
    final hours = (double.tryParse(_hoursCtrl.text) ?? 8.0).clamp(0.0, 24.0);
    final tariff = (double.tryParse(_tariffCtrl.text) ?? 0.18).clamp(0.0, 100.0);

    // 2. ✅ الحساب الصحيح للقدرة الكهربائية الداخلة
    final double inputPowerKw = _isMechanicalOutput ? (pKw / eff) : pKw;

    // 3. حساب التيار بناءً على القدرة الكهربائية الداخلة
    final phaseFactor = _isThreePhase ? math.sqrt(3) : 1.0;
    final currentA = (inputPowerKw * 1000.0) / (phaseFactor * v * pf);

    // 4. حساب باقي القيم
    final apparentKva = inputPowerKw / pf;
    final phiRad = math.acos(pf);
    final reactiveKvar = apparentKva * math.sin(phiRad);
    
    // المعاوقة = جهد الطور / تيار الطور
    final phaseVoltage = _isThreePhase ? (v / math.sqrt(3)) : v;
    final impedanceOhm = currentA > 0 ? phaseVoltage / currentA : 0.0;

    final dailyKwh = inputPowerKw * hours;
    final monthlyKwh = dailyKwh * 30.0;
    final monthlyCost = monthlyKwh * tariff;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'الحاسبة الكهربائية الشاملة (IEC)',
            'Comprehensive Electrical Calculator',
          ),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkBackgroundGradient : null,
          color: isDark ? null : AppColors.lightBackground,
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // بطاقة الإدخال
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr(
                        isAr,
                        'نظام التغذية ومعطيات الحمل',
                        'Supply System & Load Parameters',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.electricCyan,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            selected: _isThreePhase,
                            label: Text(AppStrings.tr(isAr, 'ثلاثي الطور', '3-Phase')),
                            onSelected: (_) => setState(() {
                              _isThreePhase = true;
                              _voltageCtrl.text = '400';
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            selected: !_isThreePhase,
                            label: Text(AppStrings.tr(isAr, 'أحادي الطور', '1-Phase')),
                            onSelected: (_) => setState(() {
                              _isThreePhase = false;
                              _voltageCtrl.text = '230';
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // ✅ خيار نوع القدرة
                    SwitchListTile(
                      title: Text(AppStrings.tr(isAr, 'القدرة المدخلة هي خرج ميكانيكي', 'Input is Mechanical Output')),
                      subtitle: Text(AppStrings.tr(isAr, 'سيتم قسمتها على الكفاءة لحساب التيار', 'Divided by efficiency to calculate current')),
                      value: _isMechanicalOutput,
                      onChanged: (v) => setState(() => _isMechanicalOutput = v),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const Divider(),
                    
                    // شبكة الحقول المتجاوبة
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                        final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            SizedBox(width: itemWidth, child: _buildNumField(_voltageCtrl, AppStrings.tr(isAr, 'الجهد (V)', 'Voltage (V)'))),
                            SizedBox(width: itemWidth, child: _buildNumField(_powerKwCtrl, AppStrings.tr(isAr, 'القدرة (kW)', 'Power (kW)'))),
                            SizedBox(width: itemWidth, child: _buildNumField(_pfCtrl, AppStrings.tr(isAr, 'معامل القدرة (PF)', 'PF (cos φ)'))),
                            SizedBox(width: itemWidth, child: _buildNumField(_effCtrl, AppStrings.tr(isAr, 'الكفاءة (η)', 'Efficiency (η)'))),
                            SizedBox(width: itemWidth, child: _buildNumField(_hoursCtrl, AppStrings.tr(isAr, 'ساعات/يوم', 'Hours/Day'))),
                            SizedBox(width: itemWidth, child: _buildNumField(_tariffCtrl, AppStrings.tr(isAr, 'تعرفة kWh', 'Tariff/kWh'))),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // بطاقة النتائج
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr(
                        isAr,
                        'النتائج الهندسية المحسوبة',
                        'Calculated Engineering Results',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.electricCyan,
                      ),
                    ),
                    const Divider(height: 22),
                    _resultRow(AppStrings.tr(isAr, 'التيار الكلي (I)', 'Line Current (I)'), '${currentA.toStringAsFixed(2)} A', highlight: true),
                    _resultRow(AppStrings.tr(isAr, 'القدرة الظاهرية (S)', 'Apparent Power (S)'), '${apparentKva.toStringAsFixed(2)} kVA'),
                    _resultRow(AppStrings.tr(isAr, 'القدرة غير الفعالة (Q)', 'Reactive Power (Q)'), '${reactiveKvar.toStringAsFixed(2)} kVAR'),
                    _resultRow(AppStrings.tr(isAr, 'المعاوقة (Z)', 'Impedance (Z)'), '${impedanceOhm.toStringAsFixed(2)} Ω'),
                    _resultRow(AppStrings.tr(isAr, 'الاستهلاك الشهري', 'Monthly Energy'), '${monthlyKwh.toStringAsFixed(1)} kWh'),
                    _resultRow(AppStrings.tr(isAr, 'التكلفة الشهرية', 'Monthly Cost'), monthlyCost.toStringAsFixed(2)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _resultRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: const TextStyle(fontSize: 13.5))),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: highlight ? 16 : 14,
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.electricCyan : null,
            ),
          ),
        ],
      ),
    );
  }
}
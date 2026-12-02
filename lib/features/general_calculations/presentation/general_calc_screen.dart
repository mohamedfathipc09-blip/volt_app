import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/engineering_result_widgets.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';
import '../../../engineering_engine/models/calculation_result.dart';

class GeneralCalcScreen extends ConsumerStatefulWidget {
  const GeneralCalcScreen({super.key});

  @override
  ConsumerState<GeneralCalcScreen> createState() => _GeneralCalcScreenState();
}

class _GeneralCalcScreenState extends ConsumerState<GeneralCalcScreen> {
  CircuitSystemType _systemType = CircuitSystemType.threePhaseAc;
  bool _isMechanicalOutput = true;
  String _currencyCode = 'SAR';

  static const List<String> _currencies = ['SAR', 'EGP', 'USD', 'AED', 'EUR'];

  final _voltageCtrl = TextEditingController();
  final _powerKwCtrl = TextEditingController();
  final _pfCtrl = TextEditingController();
  final _effCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _tariffCtrl = TextEditingController();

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

  String? _validatePositive(
    String text,
    bool isAr,
    String fieldAr,
    String fieldEn,
  ) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val <= 0) {
      return AppStrings.tr(
        isAr,
        'أدخل قيمة موجبة صحيحة لـ $fieldAr',
        'Enter a valid positive $fieldEn',
      );
    }
    return null;
  }

  String? _validateUnitRange(
    String text,
    bool isAr,
    String fieldAr,
    String fieldEn,
  ) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val <= 0 || val > 1.0) {
      return AppStrings.tr(
        isAr,
        '$fieldAr يجب أن يكون بين 0.01 و 1.0',
        '$fieldEn must be in (0, 1.0]',
      );
    }
    return null;
  }

  String? _validateHours(String text, bool isAr) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val < 0 || val > 24.0) {
      return AppStrings.tr(
        isAr,
        'ساعات التشغيل اليومية بين 0 و 24',
        'Daily hours must be between 0 and 24',
      );
    }
    return null;
  }

  String? _validateNonNegative(
    String text,
    bool isAr,
    String fieldAr,
    String fieldEn,
  ) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val < 0) {
      return AppStrings.tr(
        isAr,
        '$fieldAr لا يمكن أن يكون سالباً',
        '$fieldEn cannot be negative',
      );
    }
    return null;
  }

  CalculationResult? _tryCalculate() {
    final v = double.tryParse(_voltageCtrl.text.trim());
    final pKw = double.tryParse(_powerKwCtrl.text.trim());
    final isDc = _systemType == CircuitSystemType.dc;
    final pf = isDc ? 1.0 : double.tryParse(_pfCtrl.text.trim());
    final eff = _isMechanicalOutput
        ? double.tryParse(_effCtrl.text.trim())
        : 1.0;

    if (v == null || pKw == null || pf == null || eff == null) {
      return null;
    }

    final hoursText = _hoursCtrl.text.trim();
    double? monthlyHours;
    if (hoursText.isNotEmpty) {
      final dailyHours = double.tryParse(hoursText);
      if (dailyHours == null) return null;
      monthlyHours = dailyHours * 30.0;
    }

    final tariffText = _tariffCtrl.text.trim();
    double? tariff;
    if (tariffText.isNotEmpty) {
      tariff = double.tryParse(tariffText);
      if (tariff == null) return null;
    }

    return GeneralElectricalCalc.solve(
      ElectricalCalcInput(
        systemType: _systemType,
        voltageV: v,
        activePowerKw: pKw,
        powerFactor: pf,
        efficiency: eff,
        isMechanicalOutput: _isMechanicalOutput,
        operatingHours: monthlyHours,
        tariffPerKwh: tariff,
        currencyCode: _currencyCode,
      ),
    );
  }

  double? _metricVal(CalculationResult res, String symbol) {
    for (final m in res.metrics) {
      if (m.symbol == symbol) return m.value;
    }
    return null;
  }

  String _buildCopyText(CalculationResult res, bool isAr) {
    final lines = <String>[
      AppStrings.tr(
        isAr,
        'تقرير الحاسبة الكهربائية الشاملة',
        'Comprehensive Electrical Calculator Report',
      ),
      for (final m in res.metrics)
        '${isAr ? m.labelAr : m.labelEn} (${m.symbol}): ${m.value.toStringAsFixed(2)} ${m.unit}'.trim(),
    ];
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDc = _systemType == CircuitSystemType.dc;
    final res = _tryCalculate();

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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth > 620 ? 3 : 2;
            final fieldWidth =
                (constraints.maxWidth - 64 - (10 * (cols - 1))) / cols;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. بطاقة الإدخال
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
                        SegmentedButton<CircuitSystemType>(
                          segments: [
                            ButtonSegment(
                              value: CircuitSystemType.threePhaseAc,
                              label: Text(AppStrings.tr(isAr, '3Φ AC', '3-Phase AC')),
                            ),
                            ButtonSegment(
                              value: CircuitSystemType.singlePhaseAc,
                              label: Text(AppStrings.tr(isAr, '1Φ AC', '1-Phase AC')),
                            ),
                            ButtonSegment(
                              value: CircuitSystemType.dc,
                              label: Text(AppStrings.tr(isAr, 'مستمر DC', 'DC')),
                            ),
                          ],
                          selected: {_systemType},
                          onSelectionChanged: (s) {
                            setState(() => _systemType = s.first);
                          },
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          title: Text(
                            AppStrings.tr(
                              isAr,
                              'القدرة المدخلة هي خرج ميكانيكي',
                              'Input is Mechanical Output',
                            ),
                            style: const TextStyle(fontSize: 13.5),
                          ),
                          subtitle: Text(
                            AppStrings.tr(
                              isAr,
                              'تُقسم على الكفاءة (η) لحساب القدرة الكهربائية الداخلة',
                              'Divided by efficiency (η) to compute electrical input power',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                          value: _isMechanicalOutput,
                          onChanged: (v) =>
                              setState(() => _isMechanicalOutput = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        const Divider(),
                        Wrap(
                          spacing: 10,
                          runSpacing: 12,
                          children: [
                            _field(
                              width: fieldWidth,
                              controller: _voltageCtrl,
                              label: AppStrings.tr(isAr, 'الجهد (V)', 'Voltage (V)'),
                              hint: isDc
                                  ? '24 / 48'
                                  : (_systemType == CircuitSystemType.threePhaseAc
                                      ? '400'
                                      : '230'),
                              errorText: _validatePositive(
                                _voltageCtrl.text,
                                isAr,
                                'الجهد',
                                'voltage',
                              ),
                            ),
                            _field(
                              width: fieldWidth,
                              controller: _powerKwCtrl,
                              label: AppStrings.tr(isAr, 'القدرة (kW)', 'Power (kW)'),
                              hint: '30',
                              errorText: _validatePositive(
                                _powerKwCtrl.text,
                                isAr,
                                'القدرة',
                                'power',
                              ),
                            ),
                            if (!isDc)
                              _field(
                                width: fieldWidth,
                                controller: _pfCtrl,
                                label: AppStrings.tr(
                                  isAr,
                                  'معامل القدرة (PF)',
                                  'PF (cos φ)',
                                ),
                                hint: '0.85',
                                errorText: _validateUnitRange(
                                  _pfCtrl.text,
                                  isAr,
                                  'معامل القدرة',
                                  'Power factor',
                                ),
                              ),
                            if (_isMechanicalOutput)
                              _field(
                                width: fieldWidth,
                                controller: _effCtrl,
                                label: AppStrings.tr(
                                  isAr,
                                  'الكفاءة (η)',
                                  'Efficiency (η)',
                                ),
                                hint: '0.92',
                                errorText: _validateUnitRange(
                                  _effCtrl.text,
                                  isAr,
                                  'الكفاءة',
                                  'Efficiency',
                                ),
                              ),
                            _field(
                              width: fieldWidth,
                              controller: _hoursCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'ساعات/يوم (اختياري)',
                                'Hours/Day (Opt.)',
                              ),
                              hint: '8',
                              errorText: _validateHours(_hoursCtrl.text, isAr),
                            ),
                            _field(
                              width: fieldWidth,
                              controller: _tariffCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'تعرفة kWh (اختياري)',
                                'Tariff/kWh (Opt.)',
                              ),
                              hint: '0.18',
                              errorText: _validateNonNegative(
                                _tariffCtrl.text,
                                isAr,
                                'التعرفة',
                                'Tariff',
                              ),
                            ),
                            SizedBox(
                              width: fieldWidth,
                              child: DropdownButtonFormField<String>(
                                initialValue: _currencyCode,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: AppStrings.tr(
                                    isAr,
                                    'العملة',
                                    'Currency',
                                  ),
                                ),
                                items: _currencies
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _currencyCode = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2. النتائج
                if (res == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: AppColors.electricCyan,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              AppStrings.tr(
                                isAr,
                                'أدخل الجهد والقدرة${isDc ? '' : ' ومعامل القدرة'}${_isMechanicalOutput ? ' والكفاءة' : ''} لحساب التيار والقدرات والاستهلاك.',
                                'Enter voltage, power${isDc ? '' : ', power factor'}${_isMechanicalOutput ? ', and efficiency' : ''} to calculate results.',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (!res.isSuccess)
                  PrimaryResultHeroCard(
                    title: AppStrings.tr(isAr, 'خطأ في المدخلات', 'Input Error'),
                    valueText: AppStrings.tr(
                      isAr,
                      res.warningsAr.isNotEmpty
                          ? res.warningsAr.first
                          : 'قيم غير صالحة',
                      res.warningsEn.isNotEmpty
                          ? res.warningsEn.first
                          : 'Invalid values',
                    ),
                    status: ResultStatus.critical,
                    icon: Icons.error_outline_rounded,
                  )
                else ...[
                  PrimaryResultHeroCard(
                    title: AppStrings.tr(
                      isAr,
                      'التيار الكلي المحسوب (Line Current)',
                      'Calculated Line Current (I)',
                    ),
                    valueText: (_metricVal(res, 'I') ?? 0).toStringAsFixed(2),
                    unit: 'A',
                    subtitle: AppStrings.tr(
                      isAr,
                      'القدرة الكهربائية الداخلة: ${(_metricVal(res, 'P (kW)') ?? 0).toStringAsFixed(2)} kW',
                      'Electrical Input Power: ${(_metricVal(res, 'P (kW)') ?? 0).toStringAsFixed(2)} kW',
                    ),
                    status: ResultStatus.safe,
                    icon: Icons.bolt_rounded,
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.0,
                    children: [
                      if (!isDc && _metricVal(res, 'S') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'القدرة الظاهرية (S)',
                            'Apparent Power (S)',
                          ),
                          valueText: _metricVal(res, 'S')!.toStringAsFixed(2),
                          unit: 'kVA',
                        ),
                      if (!isDc && _metricVal(res, 'Q') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'القدرة غير الفعالة (Q)',
                            'Reactive Power (Q)',
                          ),
                          valueText: _metricVal(res, 'Q')!.toStringAsFixed(2),
                          unit: 'kVAR',
                        ),
                      if (_metricVal(res, 'Z') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'المعاوقة المكافئة (Z)',
                            'Impedance (Z)',
                          ),
                          valueText: _metricVal(res, 'Z')!.toStringAsFixed(2),
                          unit: 'Ω',
                        )
                      else if (_metricVal(res, 'R') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'المقاومة (R)',
                            'Resistance (R)',
                          ),
                          valueText: _metricVal(res, 'R')!.toStringAsFixed(2),
                          unit: 'Ω',
                        ),
                      if (_hoursCtrl.text.trim().isNotEmpty &&
                          _metricVal(res, 'E') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'الاستهلاك الشهري (30 يوم)',
                            'Monthly Energy (30d)',
                          ),
                          valueText: _metricVal(res, 'E')!.toStringAsFixed(1),
                          unit: 'kWh',
                        ),
                      if (_hoursCtrl.text.trim().isNotEmpty &&
                          _metricVal(res, 'Cost') != null)
                        ResultMetricCard(
                          label: AppStrings.tr(
                            isAr,
                            'التكلفة الشهرية',
                            'Monthly Cost',
                          ),
                          valueText:
                              _metricVal(res, 'Cost')!.toStringAsFixed(2),
                          unit: _currencyCode,
                          status: ResultStatus.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ResultActionBar(
                    copyText: _buildCopyText(res, isAr),
                    isAr: isAr,
                  ),
                  const SizedBox(height: 12),
                  CalculationStepsExpansion(
                    steps: res.steps,
                    isAr: isAr,
                    standardRef: res.standardRef,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _field({
    required double width,
    required TextEditingController controller,
    required String label,
    required String hint,
    String? errorText,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
        ),
      ),
    );
  }
}
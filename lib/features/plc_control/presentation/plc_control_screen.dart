import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/engineering_result_widgets.dart';

class PlcControlScreen extends ConsumerStatefulWidget {
  const PlcControlScreen({super.key});

  @override
  ConsumerState<PlcControlScreen> createState() => _PlcControlScreenState();
}

class _PlcControlScreenState extends ConsumerState<PlcControlScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 1. حالة محاكي Ladder Logic التفاعلي
  String _selectedCircuit = 'STAR_DELTA';
  bool _eStopClosed = true;
  bool _overloadClosed = true;
  final bool _stopClosed = true;
  bool _startFwdPressed = false;
  bool _startRevPressed = false;
  bool _coilMainLatched = false;
  bool _coilRevLatched = false;
  bool _starTimerDone = false;

  // 2. حالة حاسبة Analog Scaling (بدون قيم افتراضية في الحقول)
  String _signalType = '4_20_MA';
  final _rawMaxCtrl = TextEditingController();
  final _engMinCtrl = TextEditingController();
  final _engMaxCtrl = TextEditingController();
  final _currentSignalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _rawMaxCtrl.dispose();
    _engMinCtrl.dispose();
    _engMaxCtrl.dispose();
    _currentSignalCtrl.dispose();
    super.dispose();
  }

  void _evaluateLadderLogic() {
    final safetyChainOk = _eStopClosed && _overloadClosed && _stopClosed;
    if (!safetyChainOk) {
      _coilMainLatched = false;
      _coilRevLatched = false;
      _starTimerDone = false;
      return;
    }

    if (_selectedCircuit == 'FWD_REV') {
      if (_startFwdPressed && !_coilRevLatched) {
        _coilMainLatched = true;
      }
      if (_startRevPressed && !_coilMainLatched) {
        _coilRevLatched = true;
      }
    } else {
      if (_startFwdPressed) {
        _coilMainLatched = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'التحكم الصناعي PLC ومحركات VFD',
            'PLC Automation, Ladder & VFD Control',
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.electricCyan,
          labelColor: AppColors.electricCyan,
          tabs: [
            Tab(
              icon: const Icon(Icons.account_tree_outlined),
              text: AppStrings.tr(isAr, 'محاكي Ladder', 'Ladder Logic'),
            ),
            Tab(
              icon: const Icon(Icons.sensors_outlined),
              text: AppStrings.tr(isAr, 'حاسبة Analog & I/O', 'Analog & Sensors'),
            ),
            Tab(
              icon: const Icon(Icons.tune_outlined),
              text: AppStrings.tr(isAr, 'إعدادات VFD & Soft', 'VFD & Starters'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLadderSimulatorTab(isAr),
          _buildAnalogAndSensorsTab(isAr),
          _buildVfdParametersTab(isAr),
        ],
      ),
    );
  }

  // ===========================================================================
  // التبويب 1: محاكي Ladder Logic
  // ===========================================================================
  Widget _buildLadderSimulatorTab(bool isAr) {
    _evaluateLadderLogic();
    final bool isRunning = _coilMainLatched || _coilRevLatched;
    final bool starActive =
        _selectedCircuit == 'STAR_DELTA' && _coilMainLatched && !_starTimerDone;
    final bool deltaActive =
        _selectedCircuit == 'STAR_DELTA' && _coilMainLatched && _starTimerDone;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'اختر دائرة التحكم الصناعي للمحاكاة الحية:',
                    'Select Control Circuit for Live Ladder Simulation:',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.electricCyan,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'DOL',
                      label: Text(
                        AppStrings.tr(isAr, 'تشغيل مباشر DOL', 'DOL Start'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: 'STAR_DELTA',
                      label: Text(
                        AppStrings.tr(isAr, 'ستار - دلتا Y/Δ', 'Star-Delta'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: 'FWD_REV',
                      label: Text(
                        AppStrings.tr(isAr, 'عكس حركة F/R', 'Fwd / Rev'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {_selectedCircuit},
                  onSelectionChanged: (s) {
                    setState(() {
                      _selectedCircuit = s.first;
                      _coilMainLatched = false;
                      _coilRevLatched = false;
                      _starTimerDone = false;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'لوحة التحكم بالمدخلات الرقمية (Digital Inputs):',
                    'Digital Inputs Operator Panel:',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      selected: _eStopClosed,
                      selectedColor: AppColors.statusSafe.withValues(alpha: 0.25),
                      backgroundColor: AppColors.statusDanger.withValues(alpha: 0.3),
                      label: Text(
                        _eStopClosed ? 'I0.0 E-Stop (NC)' : 'I0.0 E-Stop (PRESSED!)',
                      ),
                      onSelected: (v) => setState(() => _eStopClosed = v),
                    ),
                    FilterChip(
                      selected: _overloadClosed,
                      selectedColor: AppColors.statusSafe.withValues(alpha: 0.25),
                      backgroundColor: AppColors.statusDanger.withValues(alpha: 0.3),
                      label: Text(
                        _overloadClosed ? 'I0.1 Overload (OK)' : 'I0.1 Overload (TRIPPED!)',
                      ),
                      onSelected: (v) => setState(() => _overloadClosed = v),
                    ),
                    ActionChip(
                      backgroundColor: AppColors.statusDanger.withValues(alpha: 0.22),
                      avatar: const Icon(
                        Icons.stop_circle_outlined,
                        color: AppColors.statusDanger,
                        size: 18,
                      ),
                      label: Text(AppStrings.tr(isAr, 'إيقاف (STOP)', 'I0.2 STOP')),
                      onPressed: () {
                        setState(() {
                          _coilMainLatched = false;
                          _coilRevLatched = false;
                          _starTimerDone = false;
                        });
                      },
                    ),
                    ActionChip(
                      backgroundColor: AppColors.statusSafe.withValues(alpha: 0.22),
                      avatar: const Icon(
                        Icons.play_arrow,
                        color: AppColors.statusSafe,
                        size: 18,
                      ),
                      label: Text(AppStrings.tr(isAr, 'تشغيل (START)', 'I0.3 START')),
                      onPressed: () {
                        setState(() {
                          _startFwdPressed = true;
                          _evaluateLadderLogic();
                          _startFwdPressed = false;
                        });
                      },
                    ),
                    if (_selectedCircuit == 'FWD_REV')
                      ActionChip(
                        backgroundColor: AppColors.electricBlue.withValues(alpha: 0.35),
                        avatar: const Icon(
                          Icons.replay,
                          color: AppColors.electricCyan,
                          size: 18,
                        ),
                        label: Text(AppStrings.tr(isAr, 'عكس الحركة (REV)', 'I0.4 REV')),
                        onPressed: () {
                          setState(() {
                            _startRevPressed = true;
                            _evaluateLadderLogic();
                            _startRevPressed = false;
                          });
                        },
                      ),
                    if (_selectedCircuit == 'STAR_DELTA' && _coilMainLatched)
                      ActionChip(
                        backgroundColor: AppColors.statusWarning.withValues(alpha: 0.25),
                        avatar: const Icon(
                          Icons.timer_outlined,
                          color: AppColors.statusWarning,
                          size: 18,
                        ),
                        label: Text(
                          _starTimerDone
                              ? AppStrings.tr(isAr, 'التايمر T1: دلتا (Δ)', 'Timer T1: Delta (Δ)')
                              : AppStrings.tr(
                                  isAr,
                                  'انقر لإنهاء زمن التايمر (Y ➔ Δ)',
                                  'Trigger Timer (Y ➔ Δ)',
                                ),
                        ),
                        onPressed: () =>
                            setState(() => _starTimerDone = !_starTimerDone),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.tr(
                          isAr,
                          'مخطط السلم المنطقي الحي (LTR):',
                          'Live PLC Ladder Logic Rungs (LTR):',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.electricCyan,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isRunning
                                ? AppColors.statusSafe
                                : const Color(0xFF94A3B8))
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isRunning ? 'PLC RUN' : 'PLC STANDBY',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isRunning
                              ? AppColors.statusSafe
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                _buildLadderRung(
                  isAr: isAr,
                  rungTitle: 'Network 1: Main / Forward Contactor',
                  elements: [
                    _LadderNode('I0.0\nE-Stop', '/|/', _eStopClosed),
                    _LadderNode('I0.1\nO/L', '/|/', _overloadClosed),
                    _LadderNode('I0.2\nStop', '/|/', _stopClosed),
                    _LadderNode('I0.3 / Q0.0\nStart+Seal', '| |', _coilMainLatched),
                    if (_selectedCircuit == 'FWD_REV')
                      _LadderNode('Q0.1\nInterlock', '/|/', !_coilRevLatched),
                    _LadderNode('Q0.0\nKM_Main', '( )', _coilMainLatched, isCoil: true),
                  ],
                ),
                if (_selectedCircuit == 'STAR_DELTA') ...[
                  const SizedBox(height: 12),
                  _buildLadderRung(
                    isAr: isAr,
                    rungTitle: 'Network 2: Star Contactor (KM_Star)',
                    elements: [
                      _LadderNode('Q0.0\nKM_Main', '| |', _coilMainLatched),
                      _LadderNode('T1.DN\nTimer', '/|/', !_starTimerDone),
                      _LadderNode('Q0.2\nDelta_Int', '/|/', !deltaActive),
                      _LadderNode('Q0.1\nKM_Star (Y)', '( )', starActive, isCoil: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildLadderRung(
                    isAr: isAr,
                    rungTitle: 'Network 3: Delta Contactor (KM_Delta)',
                    elements: [
                      _LadderNode('Q0.0\nKM_Main', '| |', _coilMainLatched),
                      _LadderNode('T1.DN\nTimer', '| |', _starTimerDone),
                      _LadderNode('Q0.1\nStar_Int', '/|/', !starActive),
                      _LadderNode('Q0.2\nKM_Delta (Δ)', '( )', deltaActive, isCoil: true),
                    ],
                  ),
                ],
                if (_selectedCircuit == 'FWD_REV') ...[
                  const SizedBox(height: 12),
                  _buildLadderRung(
                    isAr: isAr,
                    rungTitle: 'Network 2: Reverse Contactor (KM_Rev)',
                    elements: [
                      _LadderNode('I0.0\nE-Stop', '/|/', _eStopClosed),
                      _LadderNode('I0.1\nO/L', '/|/', _overloadClosed),
                      _LadderNode('I0.4 / Q0.1\nRev+Seal', '| |', _coilRevLatched),
                      _LadderNode('Q0.0\nFwd_Int', '/|/', !_coilMainLatched),
                      _LadderNode('Q0.1\nKM_Rev', '( )', _coilRevLatched, isCoil: true),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLadderRung({
    required bool isAr,
    required String rungTitle,
    required List<_LadderNode> elements,
  }) {
    const idleBorderColor = Color(0xFF64748B);
    const idleTextColor = Color(0xFFE2E8F0);
    const idleSubTextColor = Color(0xFFCBD5E1);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.carbonBlack,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    rungTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF94A3B8),
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.tr(isAr, 'اسحب أفقياً ⇄', 'Scroll ⇄'),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // سكة التغذية اليسرى (Power Rail)
                  Container(
                    width: 4,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.electricCyan,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  ...elements.map((el) {
                    final activeColor = const Color(0xFF00E676);
                    final lineColor = el.isEnergized ? activeColor : idleBorderColor;
                    final textColor = el.isEnergized ? activeColor : idleTextColor;

                    return Row(
                      children: [
                        Container(width: 14, height: 2.5, color: lineColor),
                        Container(
                          constraints: const BoxConstraints(minWidth: 74),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: el.isEnergized
                                ? activeColor.withValues(alpha: 0.16)
                                : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(el.isCoil ? 20 : 7),
                            border: Border.all(color: lineColor, width: 1.6),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                el.symbol,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                el.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: el.isEnergized
                                      ? const Color(0xFFF0FDF4)
                                      : idleSubTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                  Container(width: 14, height: 2.5, color: idleBorderColor),
                  Container(
                    width: 4,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFF64748B),
                      borderRadius: BorderRadius.circular(2),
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

  // ===========================================================================
  // التبويب 2: حاسبة Analog Scaling
  // ===========================================================================
  Widget _buildAnalogAndSensorsTab(bool isAr) {
    final sigMin = _signalType == '4_20_MA' ? 4.0 : 0.0;
    final sigMax = _signalType == '4_20_MA' ? 20.0 : 10.0;
    final unit = _signalType == '4_20_MA' ? 'mA' : 'V';

    final rawMax = double.tryParse(_rawMaxCtrl.text.trim());
    final engMin = double.tryParse(_engMinCtrl.text.trim());
    final engMax = double.tryParse(_engMaxCtrl.text.trim());
    final sigVal = double.tryParse(_currentSignalCtrl.text.trim());

    final bool hasAllInputs =
        rawMax != null && engMin != null && engMax != null && sigVal != null;
    final bool validSpan =
        rawMax != null && rawMax > 0 && engMin != null && engMax != null && engMax != engMin;

    final double normalizedRatio = hasAllInputs
        ? ((sigVal - sigMin) / (sigMax - sigMin)).clamp(0.0, 1.0)
        : 0.0;
    final int rawPlcCount =
        hasAllInputs && rawMax > 0 ? (normalizedRatio * rawMax).round() : 0;
    final double scaledEngValue = hasAllInputs
        ? engMin + normalizedRatio * (engMax - engMin)
        : 0.0;
    final bool isWireBreak =
        _signalType == '4_20_MA' && sigVal != null && sigVal < 3.8;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'حاسبة معايرة الإشارات التماثلية (Analog Scaling):',
                    'PLC Analog Signal Scaling Calculator:',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.electricCyan,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: '4_20_MA', label: Text('4 – 20 mA')),
                    ButtonSegment(value: '0_10_V', label: Text('0 – 10 V')),
                  ],
                  selected: {_signalType},
                  onSelectionChanged: (s) {
                    setState(() => _signalType = s.first);
                  },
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
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: itemWidth,
                          child: _field(
                            controller: _currentSignalCtrl,
                            label: '${AppStrings.tr(isAr, "قيمة الإشارة", "Signal")} ($unit)',
                            hint: _signalType == '4_20_MA' ? '12.0' : '5.0',
                            errorText: _validateSignal(
                              _currentSignalCtrl.text,
                              isAr,
                              sigMin,
                              sigMax,
                              unit,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _field(
                            controller: _rawMaxCtrl,
                            label: AppStrings.tr(isAr, 'أقصى تدريج PLC', 'Max PLC Raw'),
                            hint: '27648',
                            errorText: _validatePositive(
                              _rawMaxCtrl.text,
                              isAr,
                              'أقصى تدريج',
                              'max raw count',
                            ),
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _field(
                            controller: _engMinCtrl,
                            label: AppStrings.tr(isAr, 'أدنى قيمة فيزيائية', 'Eng. Low Limit'),
                            hint: '0',
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _field(
                            controller: _engMaxCtrl,
                            label: AppStrings.tr(isAr, 'أقصى قيمة فيزيائية', 'Eng. High Limit'),
                            hint: '16',
                            errorText: _validateEngSpan(
                              _engMinCtrl.text,
                              _engMaxCtrl.text,
                              isAr,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                if (isWireBreak)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.statusDanger.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.statusDanger),
                    ),
                    child: Text(
                      AppStrings.tr(
                        isAr,
                        'تحذير انقطاع سلك الحساس (Wire Break): الإشارة أقل من 4mA!',
                        'Wire Break Fault: Current is below 4.0 mA live-zero threshold!',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.statusDanger,
                      ),
                    ),
                  ),
                if (!hasAllInputs || !validSpan)
                  Text(
                    AppStrings.tr(
                      isAr,
                      'أدخل قيمة الإشارة وأقصى تدريج PLC والحد الأدنى والأقصى للقيمة الفيزيائية لحساب المعايرة.',
                      'Enter signal value, max PLC raw count, and engineering min/max limits to scale.',
                    ),
                    style: const TextStyle(fontSize: 12.5),
                  )
                else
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
                            child: _box(
                              AppStrings.tr(isAr, 'النسبة المئوية', 'Signal %'),
                              (normalizedRatio * 100).toStringAsFixed(1),
                              unit: '%',
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _box(
                              AppStrings.tr(isAr, 'قيمة المسجل الخام', 'PLC Raw Count'),
                              '$rawPlcCount',
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _box(
                              AppStrings.tr(isAr, 'القيمة الهندسية', 'Scaled Value'),
                              scaledEngValue.toStringAsFixed(2),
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'دليل توصيل الحساسات الصناعية (PNP vs NPN):',
                    'Industrial Sensor Wiring Guide (PNP vs NPN):',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.electricCyan,
                  ),
                ),
                const Divider(height: 20),
                Text(
                  AppStrings.tr(
                    isAr,
                    '• ألوان أسلاك الحساس القياسية (IEC 60947-5-2):\n'
                    '  1. البني (Brown - Pin 1): موجب التغذية (+24V DC).\n'
                    '  2. الأزرق (Blue - Pin 3): سالب التغذية (0V DC / Common).\n'
                    '  3. الأسود (Black - Pin 4): سلك إشارة الخرج (Output Signal).\n\n'
                    '• الفرق في التوصيل مع كارت الدخل الرقمي للـ PLC:\n'
                    '  - حساس PNP (Sourcing): يخرج إشارة موجبة (+24V) على السلك الأسود عند التفعيل؛ لذلك يوصل مشترك كارت الـ PLC بالسالب (0V DC).\n'
                    '  - حساس NPN (Sinking): يخرج إشارة سالبة (0V) على السلك الأسود عند التفعيل؛ لذلك يوصل مشترك كارت الـ PLC بالموجب (+24V DC).',
                    '• Standard 3-Wire Sensor Color Code (IEC 60947-5-2):\n'
                    '  1. Brown (Pin 1): +24V DC Supply.\n'
                    '  2. Blue (Pin 3): 0V DC Common.\n'
                    '  3. Black (Pin 4): Switching Output to PLC DI.\n\n'
                    '• PNP vs NPN Wiring Rule:\n'
                    '  - PNP (Sourcing): Switches +24V to the Black wire when active. Connect PLC Input Common (1M) to 0V DC.\n'
                    '  - NPN (Sinking): Switches 0V to the Black wire when active. Connect PLC Input Common (1M) to +24V DC.',
                  ),
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String? _validateSignal(
    String text,
    bool isAr,
    double min,
    double max,
    String unit,
  ) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val < 0 || val > max * 1.2) {
      return AppStrings.tr(
        isAr,
        'أدخل إشارة صحيحة ضمن نطاق $min–$max $unit',
        'Enter a valid signal around $min–$max $unit',
      );
    }
    return null;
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

  String? _validateEngSpan(String minText, String maxText, bool isAr) {
    final minVal = double.tryParse(minText.trim());
    final maxVal = double.tryParse(maxText.trim());
    if (minVal == null || maxVal == null) return null;
    if (maxVal == minVal) {
      return AppStrings.tr(
        isAr,
        'القيمة العليا يجب أن تختلف عن الدنيا',
        'High limit must differ from low limit',
      );
    }
    return null;
  }

  // ===========================================================================
  // التبويب 3: معاملات برمجة VFD
  // ===========================================================================
  Widget _buildVfdParametersTab(bool isAr) {
    final params = [
      (
        'P01 / Motor Rated Voltage & Current',
        'ضبط جهد وتيار وقدرة وتردد لوحة المحرك (Nameplate V, A, kW, Hz, RPM).',
        'Set exact motor nameplate Voltage, Full Load Current (FLC), kW, Hz, and RPM.',
      ),
      (
        'P02 / Acceleration Time (Ramp-Up)',
        'زمن التسارع من 0Hz إلى التردد المقنن (عادة 5–15 ثانية للمضخات والمراوح).',
        'Time to ramp from 0 Hz to base frequency (typically 5–15s for pumps/fans).',
      ),
      (
        'P03 / Deceleration Time (Ramp-Down)',
        'زمن التباطؤ حتى التوقف (زيادته تمنع خطأ Overvoltage على الـ DC Bus).',
        'Time to ramp down to stop (increasing prevents DC Bus Overvoltage trips).',
      ),
      (
        'P04 / Control Mode (V/f vs Sensorless Vector)',
        'نمط V/f للمراوح والطلمبات، ونمط Vector Control للأوناش والسيور ذات العزم العالي.',
        'V/f for fans/centrifugal pumps; Sensorless Vector for high starting torque loads.',
      ),
      (
        'P05 / Minimum & Maximum Frequency',
        'أقل تردد (مثلاً 15–20Hz لضمان تبريد مروحة المحرك) وأقصى تردد (50/60Hz).',
        'Min frequency (e.g. 20Hz to maintain motor cooling) and Max frequency (50/60Hz).',
      ),
      (
        'P06 / Soft Starter: Initial Voltage & Current Limit',
        'في الـ Soft Starter: جهد البدء (30%–40%) وحد تيار البدء (300%–400% من FLC).',
        'Soft Starter: Initial torque/voltage (30–40%) and Current Limit (300–400% In).',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'القائمة المرجعية لبرمجة VFD و Soft Starter:',
                    'Essential VFD & Soft Starter Commissioning Parameters:',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.electricCyan,
                  ),
                ),
                const Divider(height: 20),
                ...params.map(
                  (p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.settings_suggest_outlined,
                      color: AppColors.electricCyan,
                    ),
                    title: Text(
                      p.$1,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      isAr ? p.$2 : p.$3,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? errorText,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _box(String label, String val, {String? unit}) {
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
          Tooltip(
            message: label,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFCBD5E1)),
            ),
          ),
          const SizedBox(height: 6),
          ResultValue(
            valueText: val,
            unit: unit,
            valueStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.electricCyan,
            ),
          ),
        ],
      ),
    );
  }
}

class _LadderNode {
  final String label;
  final String symbol;
  final bool isEnergized;
  final bool isCoil;

  const _LadderNode(
    this.label,
    this.symbol,
    this.isEnergized, {
    this.isCoil = false,
  });
}
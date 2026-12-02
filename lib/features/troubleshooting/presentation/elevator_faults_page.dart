import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../data/elevator_faults_data.dart';

class ElevatorFaultsPage extends ConsumerStatefulWidget {
  const ElevatorFaultsPage({super.key});

  @override
  ConsumerState<ElevatorFaultsPage> createState() => _ElevatorFaultsPageState();
}

class _ElevatorFaultsPageState extends ConsumerState<ElevatorFaultsPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  ElevatorFaultCategory? _selectedCategory;
  String? _selectedBrand;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _categoryLabel(ElevatorFaultCategory? cat, bool isAr) {
    if (cat == null) return AppStrings.tr(isAr, 'الكل', 'All');
    switch (cat) {
      case ElevatorFaultCategory.controller:
        return AppStrings.tr(isAr, 'الكنترول', 'Controllers');
      case ElevatorFaultCategory.inverter:
        return AppStrings.tr(isAr, 'الإنفرترات', 'Inverters');
      case ElevatorFaultCategory.doors:
        return AppStrings.tr(isAr, 'الأبواب', 'Doors');
      case ElevatorFaultCategory.hydraulics:
        return AppStrings.tr(isAr, 'الهيدروليك', 'Hydraulics');
    }
  }

  Color _severityColor(FaultSeverity sev) {
    switch (sev) {
      case FaultSeverity.critical:
        return AppColors.statusDanger;
      case FaultSeverity.warning:
        return Colors.amber;
      case FaultSeverity.info:
        return AppColors.electricCyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;
    final faultsAsync = ref.watch(elevatorFaultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'أعطال المصاعد والإنفرترات',
            'Elevator & Inverter Faults',
          ),
        ),
      ),
      body: faultsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              AppStrings.tr(
                isAr,
                'تعذر تحميل قاعدة بيانات الأعطال: $err',
                'Failed to load fault database: $err',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (allFaults) {
          final q = _query.trim().toLowerCase();

          final availableBrands = allFaults
              .where((f) =>
                  _selectedCategory == null || f.category == _selectedCategory)
              .map((f) => f.brand)
              .where((b) => b.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          if (_selectedBrand != null &&
              !availableBrands.contains(_selectedBrand)) {
            _selectedBrand = null;
          }

          final filtered = allFaults.where((f) {
            if (_selectedCategory != null && f.category != _selectedCategory) {
              return false;
            }
            if (_selectedBrand != null && f.brand != _selectedBrand) {
              return false;
            }
            return f.matchesQuery(q);
          }).toList();

          return Column(
            children: [
              // تحذير السلامة المهنية LOTO
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.statusDanger.withValues(alpha: 0.14),
                  border: Border.all(
                    color: AppColors.statusDanger.withValues(alpha: 0.55),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.statusDanger,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.tr(
                          isAr,
                          'تحذير سلامة مهنية (LOTO): افصل مصدر التغذية تماماً، طبّق أقفال العزل، وتحقق من انعدام الجهد بجهاز فحص معتمد قبل البدء بأي أعمال فحص أو صيانة.',
                          'Safety Warning (LOTO): Isolate power completely, apply Lockout/Tagout, and verify zero voltage before any inspection or maintenance.',
                        ),
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              // شريط البحث
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    hintText: AppStrings.tr(
                      isAr,
                      'ابحث برمز العطل (مثل 1000, Err14, oC) أو الشركة أو الوصف...',
                      'Search by code (e.g. 1000, Err14, oC), brand, or description...',
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              // فلاتر الأقسام الرئيسية
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    null,
                    ...ElevatorFaultCategory.values,
                  ].map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        selected: selected,
                        label: Text(_categoryLabel(cat, isAr)),
                        onSelected: (_) => setState(() {
                          _selectedCategory = cat;
                          _selectedBrand = null;
                        }),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // فلاتر الشركات المصنّعة
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterChip(
                        selected: _selectedBrand == null,
                        label: Text(
                          AppStrings.tr(isAr, 'كل الشركات', 'All Brands'),
                        ),
                        onSelected: (_) => setState(() => _selectedBrand = null),
                      ),
                    ),
                    ...availableBrands.map((brand) {
                      final selected = _selectedBrand == brand;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          selected: selected,
                          label: Text(brand),
                          onSelected: (_) => setState(() {
                            _selectedBrand = selected ? null : brand;
                          }),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // عداد النتائج
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.tr(
                        isAr,
                        'النتائج: ${filtered.length} من ${allFaults.length}',
                        'Results: ${filtered.length} of ${allFaults.length}',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    if (_selectedCategory != null ||
                        _selectedBrand != null ||
                        _query.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _query = '';
                            _selectedCategory = null;
                            _selectedBrand = null;
                          });
                        },
                        child: Text(
                          AppStrings.tr(isAr, 'إعادة ضبط الفلاتر', 'Reset'),
                        ),
                      ),
                  ],
                ),
              ),

              // قائمة الأعطال
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          AppStrings.tr(
                            isAr,
                            'لا توجد أعطال مطابقة للبحث.',
                            'No matching fault codes found.',
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final fault = filtered[index];
                          final sevColor = _severityColor(fault.severity);
                          final codeLabel = fault.subCode.isNotEmpty
                              ? '${fault.code} (${fault.subCode})'
                              : fault.code;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ExpansionTile(
                              leading: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 64,
                                    maxWidth: 110,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sevColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: sevColor.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: Text(
                                    codeLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: sevColor,
                                    ),
                                  ),
                                ),
                              ),
                              title: Text(
                                fault.displayTitle(isAr),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (isAr &&
                                        fault.titleEn.isNotEmpty &&
                                        fault.titleEn != fault.titleAr)
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          fault.titleEn,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondaryDark,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            fault.model.isNotEmpty
                                                ? '${fault.brand} • ${fault.model}'
                                                : fault.brand,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.electricCyan,
                                            ),
                                          ),
                                        ),
                                        if (fault.sourceTier.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.textSecondaryDark
                                                  .withValues(alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Tier ${fault.sourceTier}',
                                              style:
                                                  const TextStyle(fontSize: 10),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              childrenPadding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              children: [
                                // 1. الوصف بالعربي
                                _sectionHeader(
                                  AppStrings.tr(
                                      isAr, 'الوصف الفني:', 'Description:'),
                                  AppColors.electricCyan,
                                ),
                                const SizedBox(height: 4),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    isAr
                                        ? fault.descriptionAr
                                        : (fault.description.isNotEmpty
                                            ? fault.description
                                            : fault.titleEn),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // 2. الأسباب المحتملة بالعربي
                                _sectionHeader(
                                  AppStrings.tr(
                                    isAr,
                                    'الأسباب المحتملة:',
                                    'Probable Causes:',
                                  ),
                                  Colors.amber,
                                ),
                                const SizedBox(height: 4),
                                ...(isAr
                                        ? fault.causesAr
                                        : (fault.causes.isNotEmpty
                                            ? fault.causes
                                            : fault.causesAr))
                                    .map(
                                  (c) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '• $c',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // 3. خطوات الفحص والتشخيص بالعربي
                                _sectionHeader(
                                  AppStrings.tr(
                                    isAr,
                                    'خطوات الفحص والتشخيص:',
                                    'Diagnostic & Inspection Steps:',
                                  ),
                                  AppColors.electricCyan,
                                ),
                                const SizedBox(height: 4),
                                ...(isAr
                                        ? fault.checksAr
                                        : (fault.checks.isNotEmpty
                                            ? fault.checks
                                            : fault.checksAr))
                                    .asMap()
                                    .entries
                                    .map(
                                  (entry) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '${entry.key + 1}) ${entry.value}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // 4. حل المشكلة والإجراء التصحيحي بالعربي
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusSafe
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.statusSafe
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.build_circle_outlined,
                                            color: AppColors.statusSafe,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            AppStrings.tr(
                                              isAr,
                                              'حل المشكلة والإجراء التصحيحي:',
                                              'Recommended Solution:',
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppColors.statusSafe,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ...fault.solutionsAr.map(
                                        (sol) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: Text(
                                            '✓ $sol',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              height: 1.45,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // 5. النص الأصلي من دليل الشركة (مرجع اختياري مطوي)
                                if (isAr && fault.hasOriginalEnDetails) ...[
                                  const SizedBox(height: 10),
                                  Theme(
                                    data: Theme.of(context).copyWith(
                                      dividerColor: Colors.transparent,
                                    ),
                                    child: ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      childrenPadding:
                                          const EdgeInsets.only(top: 4),
                                      title: const Text(
                                        'النص الأصلي من دليل الشركة (EN)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondaryDark,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      children: [
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (fault.description.isNotEmpty)
                                                Text(
                                                  fault.description,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: AppColors
                                                        .textSecondaryDark,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              if (fault.checks.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                ...fault.checks.map(
                                                  (ch) => Text(
                                                    '• $ch',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: AppColors
                                                          .textSecondaryDark,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }
}
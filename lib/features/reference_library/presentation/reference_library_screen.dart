import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/seed_data/formulas_and_standards_data.dart';
import '../../../core/localization/app_localizations.dart';
import '../../basic_calculator/presentation/basic_calculator_screen.dart';
import '../../troubleshooting/presentation/troubleshooting_screen.dart';

class ReferenceLibraryScreen extends ConsumerStatefulWidget {
  const ReferenceLibraryScreen({super.key});

  @override
  ConsumerState<ReferenceLibraryScreen> createState() =>
      _ReferenceLibraryScreenState();
}

class _ReferenceLibraryScreenState extends ConsumerState<ReferenceLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedCategoryId = 'ALL';
  String _searchQuery = '';
  final Set<String> _favoriteFormulaIds = {'f_ohm_law', 'f_three_phase_laws'};
  bool _showFavoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'مكتبة القوانين والمعايير',
            'Formulas & Standards',
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.electricCyan,
          labelColor: AppColors.electricCyan,
          tabs: [
            Tab(
              icon: const Icon(Icons.functions),
              text: AppStrings.tr(isAr, 'القوانين', 'Formulas'),
            ),
            Tab(
              icon: const Icon(Icons.verified_outlined),
              text: AppStrings.tr(isAr, 'المعايير', 'Standards'),
            ),
            Tab(
              icon: const Icon(Icons.schema_outlined),
              text: AppStrings.tr(isAr, 'أدوات مساعدة', 'Tools'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFormulasTab(isAr),
          _buildStandardsTab(isAr),
          _buildQuickToolsTab(isAr),
        ],
      ),
    );
  }

  // ===========================================================================
  // التبويب 1: مكتبة القوانين
  // ===========================================================================
  Widget _buildFormulasTab(bool isAr) {
    // ✅ التحقق من أن البيانات ليست فارغة
    if (FormulasAndStandardsData.formulas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.library_books_outlined, size: 60, color: AppColors.electricCyan),
            const SizedBox(height: 16),
            Text(
              AppStrings.tr(isAr, 'لا توجد قوانين محملة حالياً', 'No formulas loaded yet'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    final filtered = FormulasAndStandardsData.formulas.where((f) {
      if (_showFavoritesOnly && !_favoriteFormulaIds.contains(f.id)) {
        return false;
      }
      if (_selectedCategoryId != 'ALL' && f.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return f.titleAr.toLowerCase().contains(q) ||
            f.titleEn.toLowerCase().contains(q) ||
            f.equation.toLowerCase().contains(q) ||
            f.categoryAr.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      children: [
        // شريط البحث وفلتر المفضلة
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: AppStrings.tr(
                      isAr,
                      'ابحث عن قانون أو معادلة...',
                      'Search formula or equation...',
                    ),
                    prefixIcon: const Icon(Icons.search, color: AppColors.electricCyan),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _showFavoritesOnly,
                selectedColor: AppColors.statusWarning.withValues(alpha: 0.25),
                label: Row(
                  children: [
                    Icon(
                      _showFavoritesOnly ? Icons.star : Icons.star_border,
                      color: AppColors.statusWarning,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(AppStrings.tr(isAr, 'المفضلة', 'Saved')),
                  ],
                ),
                onSelected: (v) => setState(() => _showFavoritesOnly = v),
              ),
            ],
          ),
        ),

        // شريط فلاتر الفئات
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: FormulasAndStandardsData.categories.length,
            itemBuilder: (context, index) {
              final cat = FormulasAndStandardsData.categories[index];
              final isSelected = cat['id'] == _selectedCategoryId;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  selected: isSelected,
                  selectedColor: AppColors.electricCyan.withValues(alpha: 0.25),
                  label: Text(
                    isAr ? cat['ar']! : cat['en']!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onSelected: (_) => setState(() => _selectedCategoryId = cat['id']!),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),

        // قائمة القوانين
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    AppStrings.tr(isAr, 'لا توجد نتائج مطابقة', 'No matching results'),
                    style: const TextStyle(color: AppColors.textSecondaryDark),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final isFav = _favoriteFormulaIds.contains(item.id);
                    return _buildFormulaCard(item, isFav, isAr);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFormulaCard(ElectricalFormulaItem item, bool isFav, bool isAr) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: ExpansionTile(
        initiallyExpanded: item.id == 'f_ohm_law',
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.electricCyan.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.functions, color: AppColors.electricCyan),
        ),
        title: Text(
          isAr ? item.titleAr : item.titleEn,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            item.equation,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: AppColors.electricCyan,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
        ),
        trailing: IconButton(
          icon: Icon(
            isFav ? Icons.star : Icons.star_border,
            color: isFav ? AppColors.statusWarning : AppColors.textSecondaryDark,
          ),
          onPressed: () {
            setState(() {
              if (isFav) {
                _favoriteFormulaIds.remove(item.id);
              } else {
                _favoriteFormulaIds.add(item.id);
              }
            });
          },
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Divider(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.carbonBlack,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.electricCyan),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                item.equation,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.electricCyan,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              AppStrings.tr(isAr, 'شرح الرموز:', 'Symbols:'),
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
            ),
          ),
          const SizedBox(height: 6),
          ...item.symbols.map((s) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 65,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceNavy,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        s.symbol,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          color: AppColors.statusSafe,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isAr ? s.meaningAr : s.meaningEn,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    Text(
                      '[${s.unit}]',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              )),
          if (item.diagramAscii != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceNavy,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  item.diagramAscii!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: AppColors.electricCyan,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceNavy,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderNavy),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(isAr, 'مثال عملي:', 'Practical Example:'),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusWarning),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr ? item.exampleProblemAr : item.exampleProblemEn,
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
                const Divider(height: 16),
                Text(
                  AppStrings.tr(isAr, 'الحل:', 'Solution:'),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusSafe),
                ),
                const SizedBox(height: 4),
                ...(isAr ? item.solutionStepsAr : item.solutionStepsEn).map(
                  (step) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(step, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    'Ref: ${item.standardRef}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // التبويب 2: المعايير
  // ===========================================================================
  Widget _buildStandardsTab(bool isAr) {
    if (FormulasAndStandardsData.standardsList.isEmpty) {
      return Center(
        child: Text(
          AppStrings.tr(isAr, 'لا توجد معايير محملة حالياً', 'No standards loaded yet'),
          style: const TextStyle(color: AppColors.textSecondaryDark),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.electricBlue.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.electricCyan),
          ),
          child: Text(
            AppStrings.tr(
              isAr,
              'ملاحظة: تعتمد جميع الحسابات على الصيغ الرياضية الموثقة في المعايير الدولية التالية.',
              'Note: All calculations rely on verified equations from the following international standards.',
            ),
            style: const TextStyle(fontSize: 12.5, height: 1.4),
          ),
        ),
        const SizedBox(height: 12),
        ...FormulasAndStandardsData.standardsList.map((std) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.electricCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          std.organization,
                          style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.electricCyan),
                        ),
                      ),
                      Text(
                        std.codeAndEdition,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 12.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr ? std.titleAr : std.titleEn,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr ? std.scopeAr : std.scopeEn,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondaryDark, height: 1.4),
                  ),
                  const Divider(height: 20),
                  Text(
                    '${AppStrings.tr(isAr, "الأقسام المرتبطة:", "Linked Modules:")} ${isAr ? std.usedInModulesAr : std.usedInModulesEn}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.statusSafe),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ===========================================================================
  // التبويب 3: أدوات مساعدة
  // ===========================================================================
  Widget _buildQuickToolsTab(bool isAr) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.schema_outlined, color: AppColors.electricCyan, size: 34),
            title: Text(
              AppStrings.tr(isAr, 'الرسومات والمخططات الكهربائية', 'Electrical Diagrams Library'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              AppStrings.tr(isAr, 'SLD, Star-Delta, DOL, Earthing & DB Wiring', 'SLD, Star-Delta, DOL, Earthing & DB Wiring'),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TroubleshootingScreen(initialTab: 1)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.swap_horiz_outlined, color: AppColors.statusSafe, size: 34),
            title: Text(
              AppStrings.tr(isAr, 'محول الوحدات الهندسية', 'Unit & AWG Converter'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              AppStrings.tr(isAr, 'kW ↔ HP, V ↔ kV, A ↔ kA, mm² ↔ AWG', 'kW ↔ HP, V ↔ kV, A ↔ kA, mm² ↔ AWG'),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BasicCalculatorScreen(initialTab: 1)),
              );
            },
          ),
        ),
      ],
    );
  }
}
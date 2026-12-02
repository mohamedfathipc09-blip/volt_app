import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engineering_engine/models/calculation_result.dart';

enum ResultStatus { safe, warning, critical, neutral }

/// يعرض الرقم والوحدة دائماً بترتيب LTR الصحيح (مثال: 63 A / 30 mA)
class ResultValue extends StatelessWidget {
  final String valueText;
  final String? unit;
  final TextStyle? valueStyle;
  final TextStyle? unitStyle;
  final TextAlign textAlign;

  const ResultValue({
    super.key,
    required this.valueText,
    this.unit,
    this.valueStyle,
    this.unitStyle,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final defaultValStyle = valueStyle ??
        Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            );
    final defaultUnitStyle = unitStyle ??
        defaultValStyle?.copyWith(
          fontSize: (defaultValStyle.fontSize ?? 16) * 0.78,
          fontWeight: FontWeight.w600,
          color: defaultValStyle.color?.withValues(alpha: 0.85),
        );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: valueText, style: defaultValStyle),
            if (unit != null && unit!.trim().isNotEmpty) ...[
              const TextSpan(text: ' '),
              TextSpan(text: unit!.trim(), style: defaultUnitStyle),
            ],
          ],
        ),
        textAlign: textAlign,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

Color _statusColor(ResultStatus status, BuildContext context) {
  switch (status) {
    case ResultStatus.safe:
      return const Color(0xFF00E676);
    case ResultStatus.warning:
      return const Color(0xFFFFB300);
    case ResultStatus.critical:
      return const Color(0xFFFF5252);
    case ResultStatus.neutral:
      return Theme.of(context).colorScheme.primary;
  }
}

/// كارت النتيجة الرئيسية الكبير في أعلى قسم النتائج
class PrimaryResultHeroCard extends StatelessWidget {
  final String title;
  final String valueText;
  final String? unit;
  final String? subtitle;
  final ResultStatus status;
  final IconData? icon;

  const PrimaryResultHeroCard({
    super.key,
    required this.title,
    required this.valueText,
    this.unit,
    this.subtitle,
    this.status = ResultStatus.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _statusColor(status, context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  accent.withValues(alpha: 0.22),
                  const Color(0xFF0A1B3D),
                ]
              : [
                  accent.withValues(alpha: 0.14),
                  Colors.white,
                ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.65),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: accent, size: 22),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Tooltip(
                  message: title,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ResultValue(
            valueText: valueText,
            unit: unit,
            valueStyle: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
            ),
            unitStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// كارت نتيجة فرعية ملون حسب الحالة مع Tooltip للعناوين الطويلة
class ResultMetricCard extends StatelessWidget {
  final String label;
  final String valueText;
  final String? unit;
  final ResultStatus status;

  const ResultMetricCard({
    super.key,
    required this.label,
    required this.valueText,
    this.unit,
    this.status = ResultStatus.neutral,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _statusColor(status, context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark
            ? accent.withValues(alpha: 0.10)
            : accent.withValues(alpha: 0.08),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            message: label,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 6),
          ResultValue(
            valueText: valueText,
            unit: unit,
            valueStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : Colors.black,
            ),
            unitStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// عرض خطوات الحساب والمعادلات داخل ExpansionTile
class CalculationStepsExpansion extends StatelessWidget {
  final List<CalculationStep> steps;
  final bool isAr;
  final String? standardRef;

  const CalculationStepsExpansion({
    super.key,
    required this.steps,
    required this.isAr,
    this.standardRef,
  });

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      child: ExpansionTile(
        title: Text(
          isAr ? 'خطوات الحساب والمعادلات' : 'Calculation Steps & Formulas',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: standardRef != null && standardRef!.isNotEmpty
            ? Text(
                standardRef!,
                style: const TextStyle(fontSize: 11.5),
              )
            : null,
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: steps.map((step) {
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? step.titleAr : step.titleEn,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.formulaUsed,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${step.substitution}  =  ${step.resultWithUnit}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// شريط أزرار: نسخ النتائج، مشاركة PDF، حفظ في مشاريعي
class ResultActionBar extends StatelessWidget {
  final String copyText;
  final bool isAr;
  final VoidCallback? onExportPdf;
  final VoidCallback? onSaveProject;

  const ResultActionBar({
    super.key,
    required this.copyText,
    required this.isAr,
    this.onExportPdf,
    this.onSaveProject,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: copyText));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr ? 'تم نسخ النتائج إلى الحافظة' : 'Results copied',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(isAr ? 'نسخ النتائج' : 'Copy'),
        ),
        if (onExportPdf != null)
          OutlinedButton.icon(
            onPressed: onExportPdf,
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
            label: Text(isAr ? 'مشاركة PDF' : 'Share PDF'),
          ),
        if (onSaveProject != null)
          FilledButton.icon(
            onPressed: onSaveProject,
            icon: const Icon(Icons.bookmark_add_rounded, size: 18),
            label: Text(isAr ? 'حفظ في مشاريعي' : 'Save to Projects'),
          ),
      ],
    );
  }
}
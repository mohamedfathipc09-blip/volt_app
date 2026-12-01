import 'dart:math' as math;
import '../models/project_load_models.dart';

class RebalanceSuggestion {
  final String circuitId;
  final String circuitTitle;
  final PhaseAllocation fromPhase;
  final PhaseAllocation toPhase;
  final double loadKw;

  const RebalanceSuggestion({
    required this.circuitId,
    required this.circuitTitle,
    required this.fromPhase,
    required this.toPhase,
    required this.loadKw,
  });
}

class PhaseBalanceReport {
  final double loadRKw;
  final double loadYKw;
  final double loadBKw;
  final double currentRAmps;
  final double currentYAmps;
  final double currentBAmps;
  final double neutralCurrentAmps;
  final double averagePhaseCurrentAmps;
  final double unbalancePercent;
  final bool isCompliant; // متزن إذا كان <= 10% وفق الممارسات القياسية
  final List<LoadItemModel> optimizedCircuits;
  final List<RebalanceSuggestion> suggestions;
  final double optimizedUnbalancePercent;

  const PhaseBalanceReport({
    required this.loadRKw,
    required this.loadYKw,
    required this.loadBKw,
    required this.currentRAmps,
    required this.currentYAmps,
    required this.currentBAmps,
    required this.neutralCurrentAmps,
    required this.averagePhaseCurrentAmps,
    required this.unbalancePercent,
    required this.isCompliant,
    required this.optimizedCircuits,
    required this.suggestions,
    required this.optimizedUnbalancePercent,
  });
}

class PhaseBalancingEngine {
  static PhaseBalanceReport analyzeAndOptimize(
    DistributionPanelModel panel,
  ) {
    final vLn = panel.lineToNeutralVoltage > 0 ? panel.lineToNeutralVoltage : 230.0;

    // 1. حساب الأحمال والتيارات الحالية لكل فازة
    final currentStats = _calculatePhaseMetrics(panel.circuits, vLn);

    // 2. تشغيل خوارزمية الموازنة الذكية (Greedy Largest-Processing-Time Partitioning)
    // نفصل الأحمال ثلاثية الطور (لأنها متزنة بطبيعتها على R-Y-B) عن الأحمال أحادية الطور
    final threePhaseItems = <LoadItemModel>[];
    final singlePhaseItems = <LoadItemModel>[];

    for (final c in panel.circuits) {
      if (c.phase == PhaseAllocation.threePhase) {
        threePhaseItems.add(c);
      } else {
        singlePhaseItems.add(c);
      }
    }

    // ترتيب الأحمال أحادية الطور تنازلياً حسب القدرة الفعالة
    singlePhaseItems.sort((a, b) => b.diversifiedKw.compareTo(a.diversifiedKw));

    double sumR = 0.0;
    double sumY = 0.0;
    double sumB = 0.0;

    // إضافة حصة الأحمال ثلاثية الطور بالتساوي
    for (final tp in threePhaseItems) {
      final perPhase = tp.diversifiedKw / 3.0;
      sumR += perPhase;
      sumY += perPhase;
      sumB += perPhase;
    }

    final optimizedSinglePhase = <LoadItemModel>[];
    final suggestions = <RebalanceSuggestion>[];

    for (final item in singlePhaseItems) {
      // اختيار الفازة ذات الحمل الأقل حالياً
      PhaseAllocation targetPhase;
      if (sumR <= sumY && sumR <= sumB) {
        targetPhase = PhaseAllocation.R;
        sumR += item.diversifiedKw;
      } else if (sumY <= sumR && sumY <= sumB) {
        targetPhase = PhaseAllocation.Y;
        sumY += item.diversifiedKw;
      } else {
        targetPhase = PhaseAllocation.B;
        sumB += item.diversifiedKw;
      }

      if (targetPhase != item.phase) {
        suggestions.add(
          RebalanceSuggestion(
            circuitId: item.circuitId,
            circuitTitle: item.title,
            fromPhase: item.phase,
            toPhase: targetPhase,
            loadKw: item.diversifiedKw,
          ),
        );
      }
      optimizedSinglePhase.add(item.copyWith(phase: targetPhase));
    }

    final allOptimized = [...threePhaseItems, ...optimizedSinglePhase];
    // استعادة الترتيب الأصلي حسب رقم الدائرة
    allOptimized.sort((a, b) => a.circuitId.compareTo(b.circuitId));

    final optimizedStats = _calculatePhaseMetrics(allOptimized, vLn);

    return PhaseBalanceReport(
      loadRKw: currentStats.rKw,
      loadYKw: currentStats.yKw,
      loadBKw: currentStats.bKw,
      currentRAmps: currentStats.iR,
      currentYAmps: currentStats.iY,
      currentBAmps: currentStats.iB,
      neutralCurrentAmps: currentStats.iNeutral,
      averagePhaseCurrentAmps: currentStats.iAvg,
      unbalancePercent: currentStats.unbalancePct,
      isCompliant: currentStats.unbalancePct <= 10.0,
      optimizedCircuits: allOptimized,
      suggestions: suggestions,
      optimizedUnbalancePercent: optimizedStats.unbalancePct,
    );
  }

  static _InternalPhaseStats _calculatePhaseMetrics(
    List<LoadItemModel> circuits,
    double vLn,
  ) {
    double rKw = 0.0, yKw = 0.0, bKw = 0.0;
    double iR = 0.0, iY = 0.0, iB = 0.0;

    for (final c in circuits) {
      final pf = c.pf > 0 ? c.pf : 0.85;
      if (c.phase == PhaseAllocation.threePhase) {
        final phaseKw = c.diversifiedKw / 3.0;
        final phaseCurrent = (phaseKw * 1000.0) / (vLn * pf);
        rKw += phaseKw;
        yKw += phaseKw;
        bKw += phaseKw;
        iR += phaseCurrent;
        iY += phaseCurrent;
        iB += phaseCurrent;
      } else {
        final phaseKw = c.diversifiedKw;
        final phaseCurrent = (phaseKw * 1000.0) / (vLn * pf);
        if (c.phase == PhaseAllocation.R) {
          rKw += phaseKw;
          iR += phaseCurrent;
        } else if (c.phase == PhaseAllocation.Y) {
          yKw += phaseKw;
          iY += phaseCurrent;
        } else if (c.phase == PhaseAllocation.B) {
          bKw += phaseKw;
          iB += phaseCurrent;
        }
      }
    }

    final iAvg = (iR + iY + iB) / 3.0;
    double unbalancePct = 0.0;
    if (iAvg > 0) {
      final maxDev = [
        (iR - iAvg).abs(),
        (iY - iAvg).abs(),
        (iB - iAvg).abs(),
      ].reduce(math.max);
      unbalancePct = (maxDev / iAvg) * 100.0;
    }

    // حساب تيار خط التعادل (Neutral Current) هندسياً بزاوية 120 درجة بين الفازات
    final iNeutralSq = (iR * iR) +
        (iY * iY) +
        (iB * iB) -
        (iR * iY) -
        (iY * iB) -
        (iB * iR);
    final iNeutral = iNeutralSq > 0 ? math.sqrt(iNeutralSq) : 0.0;

    return _InternalPhaseStats(
      rKw: rKw,
      yKw: yKw,
      bKw: bKw,
      iR: iR,
      iY: iY,
      iB: iB,
      iAvg: iAvg,
      iNeutral: iNeutral,
      unbalancePct: unbalancePct,
    );
  }
}

class _InternalPhaseStats {
  final double rKw, yKw, bKw;
  final double iR, iY, iB, iAvg, iNeutral, unbalancePct;

  const _InternalPhaseStats({
    required this.rKw,
    required this.yKw,
    required this.bKw,
    required this.iR,
    required this.iY,
    required this.iB,
    required this.iAvg,
    required this.iNeutral,
    required this.unbalancePct,
  });
}
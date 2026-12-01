import 'dart:async';
import 'package:flutter/foundation.dart';
import '../domain/models/volt_chat_models.dart';
import '../domain/volt_ai_expert_engine.dart';

class VoltAiApiClient {
  VoltAiApiClient._();
  static final VoltAiApiClient instance = VoltAiApiClient._();

  String backendBaseUrl = 'https://api.volt-engineering.ai/v1';

  Stream<String> streamAiResponse({
    required String prompt,
    required Map<String, dynamic> sessionContext,
    required VoltAiExpertAnalysis expertAnalysis,
    required CancellationToken cancellationToken,
  }) async* {
    if (expertAnalysis.isElectricalQuery &&
        expertAnalysis.deterministicResult != null) {
      yield expertAnalysis.markdownResponse;
      return;
    }

    final fullText = expertAnalysis.markdownResponse;
    final chunks = _chunkText(fullText, 6);

    for (final chunk in chunks) {
      if (cancellationToken.isCancelled) {
        yield '\n\n*(تم إيقاف التوليد بناءً على طلبك)*';
        break;
      }
      await Future.delayed(const Duration(milliseconds: 35));
      yield chunk;
    }
  }

  Future<UserAiQuotaConfig> fetchUserQuota() async {
    try {
      await Future.delayed(const Duration(milliseconds: 150));
      return const UserAiQuotaConfig(
        tier: AiSubscriptionTier.pro,
        usedMessagesInPeriod: 14,
        maxMessagesInPeriod: 250,
        allowFileAndPdfUpload: true,
        allowVisionSchematicAnalysis: true,
        allowWebSearch: true,
        activeProviderName: 'Volt Hybrid Engine + Gemini 2.5 Flash',
      );
    } catch (e) {
      debugPrint('Quota fetch warning: $e');
      return const UserAiQuotaConfig();
    }
  }

  List<String> _chunkText(String text, int wordsPerChunk) {
    final words = text.split(' ');
    final result = <String>[];
    for (var i = 0; i < words.length; i += wordsPerChunk) {
      final end = (i + wordsPerChunk < words.length)
          ? i + wordsPerChunk
          : words.length;
      result.add('${words.sublist(i, end).join(' ')} ');
    }
    return result;
  }
}

class CancellationToken {
  bool _isCancelled = false;
  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }

  void reset() {
    _isCancelled = false;
  }
}
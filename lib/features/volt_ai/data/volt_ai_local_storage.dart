import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/local_db_service.dart';
import '../domain/models/volt_chat_models.dart';

class VoltAiLocalStorage {
  VoltAiLocalStorage._();
  static final VoltAiLocalStorage instance = VoltAiLocalStorage._();

  // ذاكرة تخزين سريعة تعمل على المتصفح (Web) وكطبقة Cache فورية على الهواتف
  final Map<String, VoltChatSession> _memorySessions = {};
  bool _tableInitialized = false;

  Future<void> _ensureTableExists() async {
    if (kIsWeb || _tableInitialized) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      final db = await LocalDbService.instance.database;
      await db.execute('''
        CREATE TABLE IF NOT EXISTS volt_ai_sessions (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          payload_json TEXT NOT NULL
        )
      ''');
      _tableInitialized = true;
    } catch (e) {
      debugPrint('VoltAI SQLite init notice: $e');
    }
  }

  /// استرجاع جميع المحادثات المحفوظة مرتبة من الأحدث إلى الأقدم
  Future<List<VoltChatSession>> loadAllSessions() async {
    await _ensureTableExists();
    if (!kIsWeb && _tableInitialized) {
      try {
        final db = await LocalDbService.instance.database;
        final rows = await db.query(
          'volt_ai_sessions',
          orderBy: 'updated_at DESC',
        );
        for (final row in rows) {
          final rawJson = row['payload_json'] as String?;
          if (rawJson != null && rawJson.isNotEmpty) {
            final map = jsonDecode(rawJson) as Map<String, dynamic>;
            final session = VoltChatSession.fromJson(map);
            _memorySessions[session.id] = session;
          }
        }
      } catch (e) {
        debugPrint('Load sessions warning: $e');
      }
    }

    final list = _memorySessions.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  /// حفظ أو تحديث محادثة مع توليد ملخص تلقائي إذا طالت المحادثة
  Future<void> saveSession(VoltChatSession session) async {
    final summarizedSession = _updateRollingSummaryIfNeeded(session);
    _memorySessions[summarizedSession.id] = summarizedSession;

    await _ensureTableExists();
    if (!kIsWeb && _tableInitialized) {
      try {
        final db = await LocalDbService.instance.database;
        await db.insert(
          'volt_ai_sessions',
          {
            'id': summarizedSession.id,
            'title': summarizedSession.title,
            'updated_at': summarizedSession.updatedAt.toIso8601String(),
            'payload_json': jsonEncode(summarizedSession.toJson()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (e) {
        debugPrint('Save session warning: $e');
      }
    }
  }

  /// حذف محادثة محددة من السجل
  Future<void> deleteSession(String sessionId) async {
    _memorySessions.remove(sessionId);
    await _ensureTableExists();
    if (!kIsWeb && _tableInitialized) {
      try {
        final db = await LocalDbService.instance.database;
        await db.delete(
          'volt_ai_sessions',
          where: 'id = ?',
          whereArgs: [sessionId],
        );
      } catch (e) {
        debugPrint('Delete session warning: $e');
      }
    }
  }

  /// مسح جميع المحادثات
  Future<void> clearAllSessions() async {
    _memorySessions.clear();
    await _ensureTableExists();
    if (!kIsWeb && _tableInitialized) {
      try {
        final db = await LocalDbService.instance.database;
        await db.delete('volt_ai_sessions');
      } catch (e) {
        debugPrint('Clear sessions warning: $e');
      }
    }
  }

  /// توليد عنوان ذكي للمحادثة من أول سؤال للمستخدم
  static String generateSmartTitle(String firstUserMessage, {required bool isAr}) {
    final cleaned = firstUserMessage.replaceAll('\n', ' ').trim();
    if (cleaned.isEmpty) {
      return isAr ? 'محادثة جديدة' : 'New Conversation';
    }
    if (cleaned.length <= 38) return cleaned;
    return '${cleaned.substring(0, 38)}...';
  }

  /// تلخيص تلقائي للمحادثات الطويلة (> 10 رسائل) للحفاظ على سياق المحادثة بكفاءة
  VoltChatSession _updateRollingSummaryIfNeeded(VoltChatSession session) {
    if (session.messages.length < 8) return session;

    final olderMessages = session.messages.take(session.messages.length - 4);
    final keyPoints = <String>[];
    for (final m in olderMessages) {
      if (m.isUser) {
        final snippet = m.content.length > 70
            ? '${m.content.substring(0, 70)}...'
            : m.content;
        keyPoints.add('User asked: $snippet');
      } else if (m.deterministicResult != null &&
          m.deterministicResult!.metrics.isNotEmpty) {
        final metricsSummary = m.deterministicResult!.metrics
            .map((e) => '${e.symbol}=${e.value.toStringAsFixed(2)}${e.unit}')
            .join(', ');
        keyPoints.add('Engine calculated: $metricsSummary');
      }
    }

    final memEntries = session.contextMemory.entries
        .map((e) => '${e.key}: ${e.value}')
        .join(' | ');

    final summaryText = [
      if (memEntries.isNotEmpty) 'Remembered Parameters: [$memEntries]',
      if (keyPoints.isNotEmpty)
        'Earlier Context: ${keyPoints.take(6).join(' ; ')}',
    ].join('\n');

    return session.copyWith(rollingSummary: summaryText);
  }
}
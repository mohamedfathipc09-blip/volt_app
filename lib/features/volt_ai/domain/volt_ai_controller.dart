import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/legacy.dart';
import 'package:http/http.dart' as http;

import '../data/volt_ai_local_storage.dart';
import 'models/volt_chat_models.dart';
import 'volt_ai_expert_engine.dart';

final voltAiControllerProvider =
    StateNotifierProvider<VoltAiController, VoltAiChatState>((ref) {
  return VoltAiController();
});

class VoltAiChatState {
  final List<VoltChatSession> sessions;
  final VoltChatSession? activeSession;
  final bool isGenerating;
  final UserAiQuotaConfig quotaConfig;
  final VoltAiDomainMode selectedMode;
  final String? errorMessage;

  const VoltAiChatState({
    this.sessions = const [],
    this.activeSession,
    this.isGenerating = false,
    this.quotaConfig = const UserAiQuotaConfig(),
    this.selectedMode = VoltAiDomainMode.autoDetect,
    this.errorMessage,
  });

  VoltAiChatState copyWith({
    List<VoltChatSession>? sessions,
    VoltChatSession? activeSession,
    bool? isGenerating,
    UserAiQuotaConfig? quotaConfig,
    VoltAiDomainMode? selectedMode,
    String? errorMessage,
    bool clearActiveSession = false,
  }) {
    return VoltAiChatState(
      sessions: sessions ?? this.sessions,
      activeSession:
          clearActiveSession ? null : (activeSession ?? this.activeSession),
      isGenerating: isGenerating ?? this.isGenerating,
      quotaConfig: quotaConfig ?? this.quotaConfig,
      selectedMode: selectedMode ?? this.selectedMode,
      errorMessage: errorMessage,
    );
  }
}

class VoltAiController extends StateNotifier<VoltAiChatState> {
  VoltAiController() : super(const VoltAiChatState()) {
    loadSessionsAndInit();
  }

  bool _isGenerationCancelled = false;

  Future<void> loadSessionsAndInit() async {
    final loaded = await VoltAiLocalStorage.instance.loadAllSessions();
    final quota = const UserAiQuotaConfig();

    if (loaded.isEmpty) {
      await createNewSession(isAr: true);
    } else {
      state = state.copyWith(
        sessions: loaded,
        activeSession: loaded.first,
        quotaConfig: quota,
      );
    }
  }

   Future<VoltChatSession> createNewSession({required bool isAr}) async {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final newSession = VoltChatSession(
      id: newId,
      title: isAr ? 'محادثة جديدة' : 'New Chat',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      messages: [
        VoltChatMessage(
          id: 'welcome_$newId',
          sessionId: newId,
          role: ChatMessageRole.assistant,
          content: isAr
              ? '''⚡ **مرحباً بك في Volt AI** ⚡
مساعدك الهندسي الذكي المتخصص في الكهرباء.

**🛠️ ما يمكنني فعله من أجلك:**
• 📏 **حساب الكابلات:** اختيار المقاطع المناسبة وفق معايير IEC.
• 📉 **هبوط الجهد:** التحقق من أقصى مسافة مسموحة.
• ⚙️ **المحركات:** حساب تيار الحمل (FLC) وتصميم دوائر البدء.
• 🏢 **المحولات:** حساب تيار القصر (Isc) ونسبة التحميل.
• 🛡️ **الحمايات:** اختيار القواطع وتنسيقها (Coordination).
• 🌍 **التأريض:** مقاومة القضبان ومقطع موصل PE.
• 🩺 **تشخيص الأعطال:** تحليل المشكلات الكهربائية واقتراح الحلول الجذرية.

🧠 **ميزة خاصة:** أنا مرتبط بمحرك حسابي دقيق (Deterministic Engine)، لذا جميع الأرقام التي ستحصل عليها هي نتائج حسابية موثوقة، وليست مجرد تخمين.

**كيف يمكنني مساعدتك في مشروعك الكهربائي اليوم؟**'''
              : '''⚡ **Welcome to Volt AI** ⚡
Your specialized intelligent electrical engineering assistant.

**🛠️ What I can do for you:**
• 📏 **Cable Sizing:** Selecting the correct cross-section per IEC standards.
• 📉 **Voltage Drop:** Verifying maximum permissible distance.
• ⚙️ **Motors:** FLC calculation and starter circuit design.
• 🏢 **Transformers:** Short-circuit current (Isc) and loading analysis.
• 🛡️ **Protection:** Breaker selection and coordination.
• 🌍 **Earthing:** Rod resistance and PE conductor sizing.
• 🩺 **Troubleshooting:** Analyzing electrical faults and recommending root-cause solutions.

🧠 **Special Feature:** I am connected to a Deterministic Calculation Engine, so all numbers you receive are verified calculations, not just estimates.

**How can I assist you with your electrical project today?**''',
          timestamp: DateTime.now(),
        ),
      ],
    );
    
    // ... (أكمل باقي الكود كما هو موجود في ملفك الأصلي: حفظ الجلسة وتحديث الحالة)

    final updatedList = [newSession, ...state.sessions];
    await VoltAiLocalStorage.instance.saveSession(newSession);

    state = state.copyWith(
      sessions: updatedList,
      activeSession: newSession,
    );

    return newSession;
  }

  void switchSession(String sessionId) {
    final session = state.sessions.firstWhere(
      (s) => s.id == sessionId,
      orElse: () => state.activeSession ?? state.sessions.first,
    );
    state = state.copyWith(activeSession: session);
  }

  Future<void> deleteSession(String sessionId) async {
    await VoltAiLocalStorage.instance.deleteSession(sessionId);
    final remaining = state.sessions.where((s) => s.id != sessionId).toList();

    if (remaining.isEmpty) {
      state = state.copyWith(sessions: [], clearActiveSession: true);
      await createNewSession(isAr: true);
    } else {
      if (state.activeSession?.id == sessionId) {
        state = state.copyWith(
          sessions: remaining,
          activeSession: remaining.first,
        );
      } else {
        state = state.copyWith(sessions: remaining);
      }
    }
  }

  void setDomainMode(VoltAiDomainMode mode) {
    state = state.copyWith(selectedMode: mode);
  }

  void stopGeneration() {
    _isGenerationCancelled = true;
    state = state.copyWith(isGenerating: false);
  }

  Future<void> sendMessage({
    required String text,
    required bool isAr,
    List<ChatAttachment> attachments = const [],
    String standardCode = 'IEC 60364',
  }) async {
    if (text.trim().isEmpty && attachments.isEmpty) return;
    if (state.isGenerating) return;

    _isGenerationCancelled = false;

    var currentSession = state.activeSession;
    currentSession ??= await createNewSession(isAr: isAr);

    final userMsgId = 'user_${DateTime.now().millisecondsSinceEpoch}';
    final userMessage = VoltChatMessage(
      id: userMsgId,
      sessionId: currentSession.id,
      role: ChatMessageRole.user,
      content: text,
      timestamp: DateTime.now(),
      attachments: attachments,
    );

    var sessionTitle = currentSession.title;
    if (currentSession.messages.length <= 1) {
      sessionTitle = VoltAiLocalStorage.generateSmartTitle(text, isAr: isAr);
    }

    // 1. تشغيل المحرك الهندسي الحتمي (للبحث عن حسابات)
    final expertAnalysis = VoltAiExpertEngine.analyzeAndExecute(
      query: text,
      sessionMemory: currentSession.contextMemory,
      isAr: isAr,
      standardCode: standardCode,
      selectedMode: state.selectedMode,
      attachments: attachments,
    );

    final assistantMsgId = 'assistant_${DateTime.now().millisecondsSinceEpoch}';
    var assistantMessage = VoltChatMessage(
      id: assistantMsgId,
      sessionId: currentSession.id,
      role: ChatMessageRole.assistant,
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
      detectedDomain: expertAnalysis.detectedDomain,
      deterministicResult: expertAnalysis.deterministicResult,
      designClassificationAr: expertAnalysis.designClassificationAr,
      designClassificationEn: expertAnalysis.designClassificationEn,
      missingDataPrompts: expertAnalysis.missingDataPrompts,
      citations: expertAnalysis.citations,
    );

    var updatedMessages = [
      ...currentSession.messages,
      userMessage,
      assistantMessage,
    ];
    var updatedSession = currentSession.copyWith(
      title: sessionTitle,
      updatedAt: DateTime.now(),
      messages: updatedMessages,
      contextMemory: expertAnalysis.updatedContextMemory,
    );

    state = state.copyWith(
      isGenerating: true,
      activeSession: updatedSession,
      sessions: state.sessions
          .map((s) => s.id == updatedSession.id ? updatedSession : s)
          .toList(),
    );

    try {
      // 2. تجهيز سياق المحرك الهندسي
      Map<String, dynamic>? engineContext;
      if (expertAnalysis.deterministicResult != null) {
        engineContext = {
          'standard': expertAnalysis.designClassificationAr,
          'metrics': expertAnalysis.deterministicResult!.metrics
              .map((m) => "${m.labelAr}: ${m.value} ${m.unit}")
              .toList(),
          'warnings': expertAnalysis.deterministicResult!.warningsAr,
        };
      }

      // 3. استدعاء الدالة مباشرة باستخدام حزمة http
      // ⚠️ تم التعديل هنا: استخدام الاسم الفعلي bright-function
      final url = Uri.parse(
          'https://qusnyfrvtshkyumzsexu.supabase.co/functions/v1/bright-function');

      final httpResponse = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          // ✅ نرسل apikey فقط (حذفنا Authorization لتجنب فشل الطلب)
          'apikey': 'sb_publishable_gDcqXeM8t8zGSuykC984Lw_dtuxMUq1',
        },
        body: jsonEncode({
          'userMessage': text,
          'history': currentSession.messages.take(10).map((m) => {
                'isUser': m.isUser,
                'content': m.content,
              }).toList(),
          'engineContext': engineContext,
        }),
      );

      if (_isGenerationCancelled) {
        throw Exception("تم إيقاف التوليد بواسطة المستخدم");
      }

      if (httpResponse.statusCode == 200) {
        final data = jsonDecode(httpResponse.body);
        final aiText = data['text'] as String;

        // 4. محاكاة الـ Streaming
        var accumulatedText = '';
        const chunkSize = 50;

        for (var i = 0; i < aiText.length; i += chunkSize) {
          if (_isGenerationCancelled) break;
          await Future.delayed(const Duration(milliseconds: 30));
          
          final end = (i + chunkSize < aiText.length) ? i + chunkSize : aiText.length;
          accumulatedText += aiText.substring(i, end);

          assistantMessage = assistantMessage.copyWith(content: accumulatedText);
          updatedMessages = updatedMessages
              .map((m) => m.id == assistantMsgId ? assistantMessage : m)
              .toList();
          updatedSession = updatedSession.copyWith(messages: updatedMessages);

          state = state.copyWith(
            activeSession: updatedSession,
            sessions: state.sessions
                .map((s) => s.id == updatedSession.id ? updatedSession : s)
                .toList(),
          );
        }

        assistantMessage = assistantMessage.copyWith(isStreaming: false);
        updatedMessages = updatedMessages
            .map((m) => m.id == assistantMsgId ? assistantMessage : m)
            .toList();
        updatedSession = updatedSession.copyWith(
          messages: updatedMessages,
          updatedAt: DateTime.now(),
        );

        await VoltAiLocalStorage.instance.saveSession(updatedSession);

        state = state.copyWith(
          isGenerating: false,
          activeSession: updatedSession,
          sessions: state.sessions
              .map((s) => s.id == updatedSession.id ? updatedSession : s)
              .toList(),
        );
      } else {
        throw Exception("فشل الاتصال بالخادم: ${httpResponse.statusCode} - ${httpResponse.body}");
      }
    } catch (e) {
      assistantMessage = assistantMessage.copyWith(
        isStreaming: false,
        isError: true,
        content: isAr
            ? 'عذراً، حدث خطأ أثناء الاتصال: $e'
            : 'Sorry, connection error occurred: $e',
      );
      updatedMessages = updatedMessages
          .map((m) => m.id == assistantMsgId ? assistantMessage : m)
          .toList();
      updatedSession = updatedSession.copyWith(messages: updatedMessages);

      state = state.copyWith(
        isGenerating: false,
        activeSession: updatedSession,
      );
    }
  }
}
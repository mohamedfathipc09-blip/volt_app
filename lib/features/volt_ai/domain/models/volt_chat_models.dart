import 'dart:convert';
import 'dart:typed_data';
import '../../../../engineering_engine/models/calculation_result.dart';

/// الباقات المدعومة (تُدار حدودها ديناميكياً من الـ Backend دون قيم صلبة ثابتة)
enum AiSubscriptionTier { free, pro, aiPremium }

/// مجالات عمل المساعد الذكي المتعددة
enum VoltAiDomainMode {
  autoDetect,          // اكتشاف تلقائي لمجال السؤال (عام، برمجي، هندسي، علمي، إلخ)
  electricalExpert,    // وضع الخبير الكهربائي المربوط بالمحرك الحسابي الحتمي
  codingAndTech,       // وضع البرمجة وتطوير التطبيقات والتكنولوجيا
  documentAndVision,   // وضع تحليل المخططات الكهربائية والصور وملفات PDF
}

enum ChatMessageRole { user, assistant, system }

enum AttachmentType { image, pdf, electricalSchematic, textDocument }

/// نموذج المرفقات (صور، PDF، رسومات كهربائية)
class ChatAttachment {
  final String id;
  final String fileName;
  final AttachmentType type;
  final String mimeType;
  final int sizeBytes;
  final Uint8List? bytes;
  final String? extractedText;
  final String? visionAnalysisSummary;

  const ChatAttachment({
    required this.id,
    required this.fileName,
    required this.type,
    required this.mimeType,
    required this.sizeBytes,
    this.bytes,
    this.extractedText,
    this.visionAnalysisSummary,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'type': type.name,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'bytesBase64': bytes != null ? base64Encode(bytes!) : null,
        'extractedText': extractedText,
        'visionAnalysisSummary': visionAnalysisSummary,
      };

  factory ChatAttachment.fromJson(Map<String, dynamic> json) {
    final b64 = json['bytesBase64'] as String?;
    return ChatAttachment(
      id: json['id'] as String? ?? '',
      fileName: json['fileName'] as String? ?? 'attachment',
      type: AttachmentType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => AttachmentType.textDocument,
      ),
      mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      bytes: b64 != null && b64.isNotEmpty ? base64Decode(b64) : null,
      extractedText: json['extractedText'] as String?,
      visionAnalysisSummary: json['visionAnalysisSummary'] as String?,
    );
  }
}

/// نموذج المصادر المرجعية عند استخدام البحث الخارجي أو المعايير القياسية
class MessageSourceCitation {
  final String title;
  final String urlOrStandardCode;
  final String snippet;
  final bool isLiveWebSearch;

  const MessageSourceCitation({
    required this.title,
    required this.urlOrStandardCode,
    required this.snippet,
    this.isLiveWebSearch = false,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'urlOrStandardCode': urlOrStandardCode,
        'snippet': snippet,
        'isLiveWebSearch': isLiveWebSearch,
      };

  factory MessageSourceCitation.fromJson(Map<String, dynamic> json) {
    return MessageSourceCitation(
      title: json['title'] as String? ?? '',
      urlOrStandardCode: json['urlOrStandardCode'] as String? ?? '',
      snippet: json['snippet'] as String? ?? '',
      isLiveWebSearch: json['isLiveWebSearch'] as bool? ?? false,
    );
  }
}

/// نموذج الرسالة الواحدة داخل المحادثة
class VoltChatMessage {
  final String id;
  final String sessionId;
  final ChatMessageRole role;
  final String content;
  final DateTime timestamp;
  final bool isStreaming;
  final bool wasCancelled;
  final bool isError;
  final String? detectedDomain;
  final List<ChatAttachment> attachments;
  final CalculationResult? deterministicResult;
  final String? designClassificationAr;
  final String? designClassificationEn;
  final List<String> missingDataPrompts;
  final List<MessageSourceCitation> citations;

  const VoltChatMessage({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isStreaming = false,
    this.wasCancelled = false,
    this.isError = false,
    this.detectedDomain,
    this.attachments = const [],
    this.deterministicResult,
    this.designClassificationAr,
    this.designClassificationEn,
    this.missingDataPrompts = const [],
    this.citations = const [],
  });

  bool get isUser => role == ChatMessageRole.user;

  VoltChatMessage copyWith({
    String? id,
    String? sessionId,
    ChatMessageRole? role,
    String? content,
    DateTime? timestamp,
    bool? isStreaming,
    bool? wasCancelled,
    bool? isError,
    String? detectedDomain,
    List<ChatAttachment>? attachments,
    CalculationResult? deterministicResult,
    String? designClassificationAr,
    String? designClassificationEn,
    List<String>? missingDataPrompts,
    List<MessageSourceCitation>? citations,
  }) {
    return VoltChatMessage(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isStreaming: isStreaming ?? this.isStreaming,
      wasCancelled: wasCancelled ?? this.wasCancelled,
      isError: isError ?? this.isError,
      detectedDomain: detectedDomain ?? this.detectedDomain,
      attachments: attachments ?? this.attachments,
      deterministicResult: deterministicResult ?? this.deterministicResult,
      designClassificationAr:
          designClassificationAr ?? this.designClassificationAr,
      designClassificationEn:
          designClassificationEn ?? this.designClassificationEn,
      missingDataPrompts: missingDataPrompts ?? this.missingDataPrompts,
      citations: citations ?? this.citations,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sessionId': sessionId,
        'role': role.name,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        'wasCancelled': wasCancelled,
        'isError': isError,
        'detectedDomain': detectedDomain,
        'attachments': attachments.map((a) => a.toJson()).toList(),
        'designClassificationAr': designClassificationAr,
        'designClassificationEn': designClassificationEn,
        'missingDataPrompts': missingDataPrompts,
        'citations': citations.map((c) => c.toJson()).toList(),
        // حفظ ملخص النتيجة الحتمية لاسترجاعها من السجل
        if (deterministicResult != null)
          'deterministicResult': {
            'isSuccess': deterministicResult!.isSuccess,
            'standardRef': deterministicResult!.standardRef,
            'confidenceLevel': deterministicResult!.confidenceLevel.name,
            'warningsAr': deterministicResult!.warningsAr,
            'warningsEn': deterministicResult!.warningsEn,
            'metrics': deterministicResult!.metrics
                .map((m) => {
                      'symbol': m.symbol,
                      'labelAr': m.labelAr,
                      'labelEn': m.labelEn,
                      'value': m.value,
                      'unit': m.unit,
                    })
                .toList(),
            'steps': deterministicResult!.steps
                .map((s) => {
                      'titleAr': s.titleAr,
                      'titleEn': s.titleEn,
                      'formulaUsed': s.formulaUsed,
                      'substitution': s.substitution,
                      'resultWithUnit': s.resultWithUnit,
                    })
                .toList(),
            'assumptions': deterministicResult!.assumptions
                .map((a) => {
                      'parameter': a.parameter,
                      'assumedValue': a.assumedValue,
                      'reasonAr': a.reasonAr,
                      'reasonEn': a.reasonEn,
                    })
                .toList(),
          },
      };

  factory VoltChatMessage.fromJson(Map<String, dynamic> json) {
    CalculationResult? parsedCalc;
    if (json['deterministicResult'] != null) {
      final d = json['deterministicResult'] as Map<String, dynamic>;
      parsedCalc = CalculationResult(
        isSuccess: d['isSuccess'] as bool? ?? true,
        standardRef: d['standardRef'] as String? ?? 'IEC 60364',
        confidenceLevel: ConfidenceLevel.values.firstWhere(
          (e) => e.name == d['confidenceLevel'],
          orElse: () => ConfidenceLevel.deterministic,
        ),
        warningsAr: (d['warningsAr'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        warningsEn: (d['warningsEn'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        metrics: (d['metrics'] as List<dynamic>?)
                ?.map((m) => OutputMetric(
                      symbol: m['symbol'] as String? ?? '',
                      labelAr: m['labelAr'] as String? ?? '',
                      labelEn: m['labelEn'] as String? ?? '',
                      value: (m['value'] as num?)?.toDouble() ?? 0.0,
                      unit: m['unit'] as String? ?? '',
                    ))
                .toList() ??
            const [],
        steps: (d['steps'] as List<dynamic>?)
                ?.map((s) => CalculationStep(
                      titleAr: s['titleAr'] as String? ?? '',
                      titleEn: s['titleEn'] as String? ?? '',
                      formulaUsed: s['formulaUsed'] as String? ?? '',
                      substitution: s['substitution'] as String? ?? '',
                      resultWithUnit: s['resultWithUnit'] as String? ?? '',
                    ))
                .toList() ??
            const [],
        assumptions: (d['assumptions'] as List<dynamic>?)
                ?.map((a) => Assumption(
                      parameter: a['parameter'] as String? ?? '',
                      assumedValue: a['assumedValue'] as String? ?? '',
                      reasonAr: a['reasonAr'] as String? ?? '',
                      reasonEn: a['reasonEn'] as String? ?? '',
                    ))
                .toList() ??
            const [],
      );
    }

    return VoltChatMessage(
      id: json['id'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      role: ChatMessageRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => ChatMessageRole.assistant,
      ),
      content: json['content'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      wasCancelled: json['wasCancelled'] as bool? ?? false,
      isError: json['isError'] as bool? ?? false,
      detectedDomain: json['detectedDomain'] as String?,
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((a) => ChatAttachment.fromJson(a as Map<String, dynamic>))
              .toList() ??
          const [],
      deterministicResult: parsedCalc,
      designClassificationAr: json['designClassificationAr'] as String?,
      designClassificationEn: json['designClassificationEn'] as String?,
      missingDataPrompts: (json['missingDataPrompts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      citations: (json['citations'] as List<dynamic>?)
              ?.map((c) =>
                  MessageSourceCitation.fromJson(c as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

/// نموذج جلسة المحادثة المستقلة مع الذاكرة السياقية الخاصة بها
class VoltChatSession {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<VoltChatMessage> messages;

  /// ذاكرة السياق المستخلصة داخل هذه المحادثة فقط (مثلاً: الجهد، التيار، طول الكابل، لغة البرمجة المفضلة)
  /// تضمن عدم مطالبة المستخدم بتكرار البيانات التي ذكرها في رسائل سابقة
  final Map<String, dynamic> contextMemory;

  /// ملخص تلقائي للمحادثات الطويلة للحفاظ على نافذة السياق (Context Window)
  final String? rollingSummary;

  const VoltChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
    this.contextMemory = const {},
    this.rollingSummary,
  });

  VoltChatSession copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<VoltChatMessage>? messages,
    Map<String, dynamic>? contextMemory,
    String? rollingSummary,
  }) {
    return VoltChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
      contextMemory: contextMemory ?? this.contextMemory,
      rollingSummary: rollingSummary ?? this.rollingSummary,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
        'contextMemory': contextMemory,
        'rollingSummary': rollingSummary,
      };

  factory VoltChatSession.fromJson(Map<String, dynamic> json) {
    return VoltChatSession(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'محادثة جديدة',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      messages: (json['messages'] as List<dynamic>?)
              ?.map((m) => VoltChatMessage.fromJson(m as Map<String, dynamic>))
              .toList() ??
          const [],
      contextMemory:
          (json['contextMemory'] as Map<String, dynamic>?) ?? const {},
      rollingSummary: json['rollingSummary'] as String?,
    );
  }
}

/// حالة باقة المستخدم وحدود الاستهلاك الديناميكية القادمة من الـ Backend
class UserAiQuotaConfig {
  final AiSubscriptionTier tier;
  final int usedMessagesInPeriod;
  final int maxMessagesInPeriod;
  final int maxAttachmentSizeMb;
  final bool allowFileAndPdfUpload;
  final bool allowVisionSchematicAnalysis;
  final bool allowWebSearch;
  final String activeProviderName; // e.g., "Gemini 2.5 Flash / Pro", "OpenAI GPT-4o"

  const UserAiQuotaConfig({
    this.tier = AiSubscriptionTier.pro,
    this.usedMessagesInPeriod = 0,
    this.maxMessagesInPeriod = 200,
    this.maxAttachmentSizeMb = 20,
    this.allowFileAndPdfUpload = true,
    this.allowVisionSchematicAnalysis = true,
    this.allowWebSearch = true,
    this.activeProviderName = 'Volt Hybrid Engine + Cloud LLM',
  });

  bool get hasRemainingQuota => usedMessagesInPeriod < maxMessagesInPeriod;
  int get remainingMessages =>
      (maxMessagesInPeriod - usedMessagesInPeriod).clamp(0, 999999);

  UserAiQuotaConfig copyWith({
    AiSubscriptionTier? tier,
    int? usedMessagesInPeriod,
    int? maxMessagesInPeriod,
    int? maxAttachmentSizeMb,
    bool? allowFileAndPdfUpload,
    bool? allowVisionSchematicAnalysis,
    bool? allowWebSearch,
    String? activeProviderName,
  }) {
    return UserAiQuotaConfig(
      tier: tier ?? this.tier,
      usedMessagesInPeriod: usedMessagesInPeriod ?? this.usedMessagesInPeriod,
      maxMessagesInPeriod: maxMessagesInPeriod ?? this.maxMessagesInPeriod,
      maxAttachmentSizeMb: maxAttachmentSizeMb ?? this.maxAttachmentSizeMb,
      allowFileAndPdfUpload:
          allowFileAndPdfUpload ?? this.allowFileAndPdfUpload,
      allowVisionSchematicAnalysis:
          allowVisionSchematicAnalysis ?? this.allowVisionSchematicAnalysis,
      allowWebSearch: allowWebSearch ?? this.allowWebSearch,
      activeProviderName: activeProviderName ?? this.activeProviderName,
    );
  }

  /// تحديث الحدود ديناميكياً من استجابة الـ Backend (بدون أسعار أو أرقام ثابتة جامدة)
  factory UserAiQuotaConfig.fromBackendJson(Map<String, dynamic> json) {
    final tierStr = (json['tier'] as String? ?? 'pro').toLowerCase();
    final tier = AiSubscriptionTier.values.firstWhere(
      (e) => e.name.toLowerCase() == tierStr,
      orElse: () => AiSubscriptionTier.free,
    );
    return UserAiQuotaConfig(
      tier: tier,
      usedMessagesInPeriod: json['usedMessages'] as int? ?? 0,
      maxMessagesInPeriod: json['maxMessages'] as int? ?? 50,
      maxAttachmentSizeMb: json['maxAttachmentSizeMb'] as int? ?? 10,
      allowFileAndPdfUpload: json['allowFileUpload'] as bool? ?? true,
      allowVisionSchematicAnalysis: json['allowVision'] as bool? ?? false,
      allowWebSearch: json['allowWebSearch'] as bool? ?? true,
      activeProviderName:
          json['providerName'] as String? ?? 'Volt Cloud AI Provider',
    );
  }
}
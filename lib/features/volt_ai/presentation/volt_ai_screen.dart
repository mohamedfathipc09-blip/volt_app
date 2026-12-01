import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../domain/models/volt_chat_models.dart';
import '../domain/volt_ai_controller.dart';

class VoltAiScreen extends ConsumerStatefulWidget {
  const VoltAiScreen({super.key});

  @override
  ConsumerState<VoltAiScreen> createState() => _VoltAiScreenState();
}

class _VoltAiScreenState extends ConsumerState<VoltAiScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatAttachment> _pendingAttachments = [];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend(bool isAr, String standardCode) {
    final text = _inputController.text.trim();
    if (text.isEmpty && _pendingAttachments.isEmpty) return;

    final attachmentsToSend = List<ChatAttachment>.from(_pendingAttachments);
    _inputController.clear();
    setState(() => _pendingAttachments.clear());

    ref.read(voltAiControllerProvider.notifier).sendMessage(
          text: text.isEmpty
              ? (isAr ? 'حلل هذا الملف المرفق' : 'Analyze this attached file')
              : text,
          isAr: isAr,
          attachments: attachmentsToSend,
          standardCode: standardCode,
        );
    _scrollToBottom();
  }

  void _showAttachmentPickerSheet(bool isAr) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'إرفاق ملف أو مخطط لتحليله عبر Volt AI',
                    'Attach File or Schematic for Volt AI Analysis',
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.electricBlue,
                    child: Icon(Icons.schema_rounded, color: Colors.white),
                  ),
                  title: Text(
                    AppStrings.tr(
                      isAr,
                      'إرفاق مخطط لوحة تحكم ومحرك (صورة/رسم كهربائي)',
                      'Attach Motor Control Panel Schematic (Image)',
                    ),
                  ),
                  subtitle: Text(
                    AppStrings.tr(
                      isAr,
                      'تحليل الرموز IEC 60617 ومراجعة القواطع والكونتاكتورات',
                      'Analyze IEC 60617 symbols, breakers & contactors',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _pendingAttachments.add(
                        ChatAttachment(
                          id: 'att_${DateTime.now().millisecondsSinceEpoch}',
                          fileName: 'Motor_StarDelta_Schematic_IEC.png',
                          type: AttachmentType.electricalSchematic,
                          mimeType: 'image/png',
                          sizeBytes: 428 * 1024,
                          bytes: Uint8List(0),
                          extractedText:
                              'QF1: MCCB 63A, KM1/KM2: AC-3 40A,KM3 Star: 25A, FR1 Overload: 30-40A, Motor: 22kW 400V 3-Phase',
                        ),
                      );
                    });
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.electricCyan,
                    child: Icon(Icons.picture_as_pdf_rounded,
                        color: AppColors.carbonBlack),
                  ),
                  title: Text(
                    AppStrings.tr(
                      isAr,
                      'إرفاق مستند مواصفات أو جدول أحمال (PDF)',
                      'Attach Load Schedule / Specification Document (PDF)',
                    ),
                  ),
                  subtitle: Text(
                    AppStrings.tr(
                      isAr,
                      'استخراج البيانات من الملف والإجابة عن الأسئلة المتعلقة به',
                      'Extract document parameters and answer questions',
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _pendingAttachments.add(
                        ChatAttachment(
                          id: 'pdf_${DateTime.now().millisecondsSinceEpoch}',
                          fileName: 'Substation_Load_Schedule_1000kVA.pdf',
                          type: AttachmentType.pdf,
                          mimeType: 'application/pdf',
                          sizeBytes: 1240 * 1024,
                          bytes: Uint8List(0),
                          extractedText:
                              'Transformer: 1000 kVA, 11kV/0.4kV, Z=5%, Connected Load: 720 kW, Power Factor: 0.78 lagging.',
                        ),
                      );
                    });
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSessionsHistorySheet(bool isAr, VoltAiChatState aiState) {
    final controller = ref.read(voltAiControllerProvider.notifier);
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.tr(
                          isAr, 'سجل المحادثات المحفوظة', 'Saved Conversations'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        controller.createNewSession(isAr: isAr);
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(AppStrings.tr(isAr, 'جديدة', 'New Chat')),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Expanded(
                  child: ListView.builder(
                    itemCount: aiState.sessions.length,
                    itemBuilder: (context, idx) {
                      final s = aiState.sessions[idx];
                      final isCurrent = s.id == aiState.activeSession?.id;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          selected: isCurrent,
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: isCurrent
                                ? AppColors.electricCyan
                                : AppColors.electricBlue,
                          ),
                          title: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${s.messages.length} ${AppStrings.tr(isAr, "رسالة", "messages")}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.statusDanger,
                            ),
                            onPressed: () {
                              controller.deleteSession(s.id);
                              Navigator.pop(ctx);
                            },
                          ),
                          onTap: () {
                            controller.switchSession(s.id);
                            Navigator.pop(ctx);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aiState = ref.watch(voltAiControllerProvider);
    final controller = ref.read(voltAiControllerProvider.notifier);
    final messages = aiState.activeSession?.messages ?? const [];

    final quickPrompts = isAr
        ? [
            'محرك 30 كيلوواط 400 فولت ستار دلتا: احسب التيار والقاطع والكونتاكتور',
            'احسب مقطع الكابل وهبوط الجهد لحمل 45 كيلوواط بطول 95 متر',
            'حساب بنك المكثفات لرفع معامل القدرة من 0.75 إلى 0.95 لحمل 250 kW',
            'اشرح تحجيم إشارة 4-20mA في PLC مع كود Structured Text',
          ]
        : [
            '30 kW 400V Star-Delta motor: calculate FLC, breaker & contactors',
            'Size cable & voltage drop for 45 kW 3-phase load at 95m length',
            'Capacitor bank kVAR for 250 kW load from PF 0.75 to 0.95',
            'Explain 4-20mA PLC analog scaling with IEC 61131-3 SCL code',
          ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppColors.electricButtonGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aiState.activeSession?.title ?? 'Volt AI',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    AppStrings.tr(
                      isAr,
                      'خبير الكهرباء الحتمي + مساعد شامل متعدد المجالات',
                      'Deterministic Electrical Expert + Multi-Domain AI',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? AppColors.electricCyan
                          : AppColors.electricBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isAr, 'سجل المحادثات', 'Chat History'),
            icon: const Icon(Icons.history_rounded),
            onPressed: () => _showSessionsHistorySheet(isAr, aiState),
          ),
          IconButton(
            tooltip: AppStrings.tr(isAr, 'محادثة جديدة', 'New Chat'),
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () => controller.createNewSession(isAr: isAr),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? AppColors.darkBackgroundGradient : null,
          color: isDark ? null : AppColors.lightBackground,
        ),
        child: Column(
          children: [
            // ✅ تم إزالة شريط اختيار الأوضاع (Modes) بالكامل

            // قائمة الرسائل والاقتراحات السريعة
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                itemCount: messages.length + (messages.length <= 1 ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == messages.length) {
                    // عرض بطاقات الاقتراحات الجاهزة عند بداية المحادثة
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: quickPrompts.map((prompt) {
                          return ActionChip(
                            avatar: const Icon(
                              Icons.bolt_rounded,
                              size: 16,
                              color: AppColors.electricCyan,
                            ),
                            label: Text(
                              prompt,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () {
                              _inputController.text = prompt;
                              _handleSend(isAr, settings.activeStandard);
                            },
                          );
                        }).toList(),
                      ),
                    );
                  }

                  final msg = messages[index];
                  return _ChatMessageTile(
                    message: msg,
                    isAr: isAr,
                    isDark: isDark,
                    onRegenerate: !msg.isUser && index > 0
                        ? () {
                            final prevUserMsg = messages
                                .take(index)
                                .lastWhere((m) => m.isUser, orElse: () => msg);
                            controller.sendMessage(
                              text: prevUserMsg.content,
                              isAr: isAr,
                              standardCode: settings.activeStandard,
                            );
                          }
                        : null,
                  );
                },
              ),
            ),

            // مؤشر التوليد الجاري + زر إيقاف التوليد
            if (aiState.isGenerating)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.electricCyan,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AppStrings.tr(
                        isAr,
                        'جاري التحليل وتوليد الإجابة...',
                        'Analyzing & streaming response...',
                      ),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () => controller.stopGeneration(),
                      icon: const Icon(
                        Icons.stop_circle_outlined,
                        color: AppColors.statusDanger,
                        size: 18,
                      ),
                      label: Text(
                        AppStrings.tr(isAr, 'إيقاف التوليد', 'Stop'),
                        style: const TextStyle(color: AppColors.statusDanger),
                      ),
                    ),
                  ],
                ),
              ),

            // معاينة الملفات المرفقة قبل الإرسال
            if (_pendingAttachments.isNotEmpty)
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pendingAttachments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final att = _pendingAttachments[i];
                    return Chip(
                      avatar: const Icon(
                        Icons.attach_file_rounded,
                        size: 16,
                        color: AppColors.electricCyan,
                      ),
                      label: Text(
                        '${att.fileName} (${att.formattedSize})',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onDeleted: () {
                        setState(() => _pendingAttachments.removeAt(i));
                      },
                    );
                  },
                ),
              ),

            // صندوق الكتابة السفلي وأزرار الإرفاق والإرسال
            _buildBottomComposerBar(isAr, isDark, settings.activeStandard),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomComposerBar(
    bool isAr,
    bool isDark,
    String standardCode,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceNavy : AppColors.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderNavy : AppColors.lightBorder,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: AppStrings.tr(
                  isAr, 'إرفاق صورة مخطط أو PDF', 'Attach Image or PDF'),
              onPressed: () => _showAttachmentPickerSheet(isAr),
              icon: Icon(
                Icons.attach_file_rounded,
                color: isDark ? AppColors.electricCyan : AppColors.electricBlue,
              ),
            ),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 130),
                child: TextField(
                  controller: _inputController,
                  maxLines: null,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: AppStrings.tr(
                      isAr,
                      'اسأل Volt AI في أي مجال أو صف مسألتك الكهربائية...',
                      'Ask Volt AI anything or describe your electrical problem...',
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _handleSend(isAr, standardCode),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.electricButtonGradient,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessageTile extends StatelessWidget {
  final VoltChatMessage message;
  final bool isAr;
  final bool isDark;
  final VoidCallback? onRegenerate;

  const _ChatMessageTile({
    required this.message,
    required this.isAr,
    required this.isDark,
    this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final badgeText = isAr
        ? message.designClassificationAr
        : message.designClassificationEn;

    return Align(
      alignment: isUser
          ? (isAr ? Alignment.centerRight : Alignment.centerLeft)
          : (isAr ? Alignment.centerLeft : Alignment.centerRight),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 7),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.90,
        ),
        decoration: BoxDecoration(
          gradient: isUser
              ? AppColors.electricButtonGradient
              : (isDark
                  ? AppColors.darkCardGradient
                  : AppColors.lightCardGradient),
          borderRadius: BorderRadius.circular(18),
          border: isUser
              ? null
              : Border.all(
                  color: isDark ? AppColors.borderNavy : AppColors.lightBorder,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser && badgeText != null && badgeText.isNotEmpty) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.electricCyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.electricCyan
                        : AppColors.electricBlue,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (message.attachments.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: message.attachments.map((a) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.insert_drive_file_rounded,
                            size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          a.fileName,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],

            // ✅ عرض النص باستخدام Markdown
            if (isUser)
              SelectableText(
                message.content,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Colors.white, // لون النص للمستخدم
                ),
              )
            else
              MarkdownBody(
                data: message.content,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  // تنسيق النص العادي
                  p: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                  // تنسيق العناوين
                  h1: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black),
                  h2: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black),
                  h3: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.electricCyan),
                  // تنسيق الخط العريض (**)
                  strong: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.electricCyan : AppColors.electricBlue,
                  ),
                  // تنسيق القوائم النقطية
                  listBullet: const TextStyle(
                    color: AppColors.electricCyan,
                    fontSize: 16,
                  ),
                  // تنسيق الجداول
                  tableHead: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                  tableBody: TextStyle(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight),
                  tableBorder: TableBorder.all(
                      color: isDark ? AppColors.borderNavy : AppColors.lightBorder,
                      width: 1),
                  tableCellsPadding: const EdgeInsets.all(8),
                  // تنسيق الأكواد البرمجية
                  code: TextStyle(
                    backgroundColor:
                        isDark ? const Color(0xFF071128) : Colors.grey[200],
                    color: AppColors.electricCyan,
                    fontFamily: 'monospace',
                  ),
                  codeblockDecoration: BoxDecoration(
                    color: isDark ? const Color(0xFF071128) : Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: isDark
                            ? AppColors.borderNavy
                            : AppColors.lightBorder),
                  ),
                ),
              ),

            if (!isUser && message.content.isNotEmpty) ...[
              const Divider(height: 18),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: AppStrings.tr(isAr, 'نسخ الإجابة', 'Copy'),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: message.content));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppStrings.tr(
                                isAr, 'تم نسخ الإجابة بنجاح', 'Copied to clipboard'),
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  if (onRegenerate != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip:
                          AppStrings.tr(isAr, 'إعادة التوليد', 'Regenerate'),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      onPressed: onRegenerate,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

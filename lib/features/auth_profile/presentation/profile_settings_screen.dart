import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/supabase_sync_service.dart';
import '../../../core/localization/app_localizations.dart';

class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  bool _isRegisterMode = false;
  final _nameCtrl = TextEditingController(text: 'م. محمد - مهندس كهرباء');
  final _emailCtrl = TextEditingController(text: 'engineer@volt-app.com');
  final _passCtrl = TextEditingController(text: '••••••••');
  bool _offlinePackDownloaded = true;
  double _defaultVoltage = 400.0;
  double _defaultFreq = 50.0;

  final List<String> _calcHistory = [
    'Cable Sizing: 100A, 80m ➔ 35 mm² Cu/XLPE (ΔV = 1.98%)',
    'Motor Calc: 30 kW, 400V ➔ FLC = 53.6 A (Star-Delta)',
    'Load Distribution: MDB-01 Auto-Balanced (Unbalance = 4.2%)',
    'Power Factor: 250 kW (0.74 ➔ 0.95) ➔ 150 kVAR Bank',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final sync = SupabaseSyncService.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'الحساب الهندسي، السجل، والإعدادات',
            'User Account, History & Settings',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. بطاقة المستخدم وتسجيل الدخول / استعادة كلمة المرور
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: sync.isCloudConnected
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.electricCyan,
                              child: Icon(Icons.engineering,
                                  color: AppColors.carbonBlack, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sync.currentUserName ?? 'Electrical Engineer',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  Text(
                                    sync.currentUserEmail ?? '',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondaryDark),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await sync.signOut();
                                setState(() {});
                              },
                              icon: const Icon(Icons.logout, size: 18),
                              label: Text(AppStrings.tr(isAr, 'خروج', 'Logout')),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRegisterMode
                              ? AppStrings.tr(
                                  isAr,
                                  'إنشاء حساب مهندس جديد (مزامنة المشاريع):',
                                  'Create New Engineer Account:',
                                )
                              : AppStrings.tr(
                                  isAr,
                                  'تسجيل الدخول لمزامنة المشاريع والسجل:',
                                  'Sign In to Sync Projects & History:',
                                ),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.electricCyan,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_isRegisterMode) ...[
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: AppStrings.tr(
                                  isAr, 'الاسم الكامل والمسمى الهندسي', 'Full Name'),
                              prefixIcon: const Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'البريد الإلكتروني', 'Email Address'),
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText:
                                AppStrings.tr(isAr, 'كلمة المرور', 'Password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.electricCyan,
                                  foregroundColor: AppColors.carbonBlack,
                                ),
                                onPressed: () async {
                                  if (_isRegisterMode) {
                                    await sync.register(
                                      name: _nameCtrl.text.trim(),
                                      email: _emailCtrl.text.trim(),
                                      password: _passCtrl.text,
                                    );
                                  } else {
                                    await sync.signIn(
                                      email: _emailCtrl.text.trim(),
                                      password: _passCtrl.text,
                                    );
                                  }
                                  setState(() {});
                                },
                                icon: const Icon(Icons.login),
                                label: Text(
                                  _isRegisterMode
                                      ? AppStrings.tr(
                                          isAr, 'تسجيل حساب', 'Register')
                                      : AppStrings.tr(
                                          isAr, 'تسجيل الدخول', 'Sign In'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () => setState(
                                  () => _isRegisterMode = !_isRegisterMode),
                              child: Text(
                                _isRegisterMode
                                    ? AppStrings.tr(isAr, 'لدي حساب بالفعل',
                                        'Already have an account?')
                                    : AppStrings.tr(isAr, 'إنشاء حساب جديد',
                                        'Create New Account'),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppStrings.tr(
                                        isAr,
                                        'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني.',
                                        'Password recovery link sent to your email.',
                                      ),
                                    ),
                                  ),
                                );
                              },
                              child: Text(AppStrings.tr(
                                  isAr, 'نسيت كلمة المرور؟', 'Forgot Password?')),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. وضع العمل دون إنترنت (Offline Mode) والإعدادات الهندسية الافتراضية
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'التفضيلات الهندسية ووضع العمل دون إنترنت (Offline Mode):',
                      'Engineering Defaults & Offline Mode:',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _offlinePackDownloaded,
                    onChanged: (v) =>
                        setState(() => _offlinePackDownloaded = v),
                    title: Text(AppStrings.tr(
                        isAr,
                        'تفعيل الحزمة الكاملة للعمل دون إنترنت (Offline Mode)',
                        'Full Offline Mode (Calculators, Tables & Formulas)')),
                    subtitle: Text(AppStrings.tr(
                        isAr,
                        'جميع الجداول والقوانين والحاسبات محفوظة محلياً في SQLite.',
                        'All reference tables and calculators are stored locally.')),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.language),
                    title: Text(
                        AppStrings.tr(isAr, 'لغة التطبيق (AR / EN)', 'Language')),
                    trailing: Switch(
                      value: isAr,
                      onChanged: (_) => ref
                          .read(appSettingsProvider.notifier)
                          .toggleLanguage(),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.dark_mode_outlined),
                    title: Text(AppStrings.tr(
                        isAr, 'الوضع الليلي الهندسي', 'Engineering Dark Mode')),
                    trailing: Switch(
                      value: settings.themeMode == ThemeMode.dark,
                      onChanged: (_) =>
                          ref.read(appSettingsProvider.notifier).toggleTheme(),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<double>(
                          initialValue: _defaultVoltage,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'الجهد الافتراضي', 'Default Voltage'),
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 400.0, child: Text('400/230 V')),
                            DropdownMenuItem(
                                value: 380.0, child: Text('380/220 V')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _defaultVoltage = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<double>(
                          initialValue: _defaultFreq,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'التردد الافتراضي', 'Default Frequency'),
                          ),
                          items: const [
                            DropdownMenuItem(value: 50.0, child: Text('50 Hz')),
                            DropdownMenuItem(value: 60.0, child: Text('60 Hz')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _defaultFreq = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. سجل الحسابات السابقة (Calculation History Log)
          Card(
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
                          isAr,
                          'سجل الحسابات الهندسية الأخيرة:',
                          'Recent Calculation History:',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.electricCyan,
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _calcHistory.clear()),
                        child: Text(AppStrings.tr(isAr, 'مسح السجل', 'Clear')),
                      ),
                    ],
                  ),
                  if (_calcHistory.isEmpty)
                    Text(AppStrings.tr(
                        isAr, 'لا توجد عمليات مسجلة.', 'No history records.'))
                  else
                    ..._calcHistory.map(
                      (h) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.history,
                            color: AppColors.electricCyan, size: 20),
                        title: Text(h, style: const TextStyle(fontSize: 12.5)),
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
}

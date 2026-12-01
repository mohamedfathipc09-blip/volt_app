import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/volt_theme.dart';

class VoltApp extends ConsumerWidget {
  const VoltApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // قراءة الإعدادات
    final settings = ref.watch(appSettingsProvider);
    
    // قراءة الراوتر من الـ Provider
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'VOLT – Smart Electrical Engineering',
      debugShowCheckedModeBanner: false,
      theme: VoltTheme.lightTheme,
      darkTheme: VoltTheme.darkTheme,
      themeMode: settings.themeMode,
      locale: settings.locale,
      routerConfig: router, // استخدام المتغير هنا
      builder: (context, child) {
        return Directionality(
          textDirection: settings.isAr ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
// ✅ تأكد من مسار شاشة البداية (قد يختلف حسب مكان حفظها)
import 'features/splash/presentation/volt_splash_screen.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qusnyfrvtshkyumzsexu.supabase.co', 
    // ignore: deprecated_member_use
    anonKey: 'sb_publishable_gDcqXeM8t8zGSuykC984Lw_dtuxMUq1', 
  );

  // ✅ نمرر التطبيق داخل الغلاف الجديد
  runApp(const ProviderScope(child: VoltAppWithSplash()));
}

/// غلاف (Wrapper) لإدارة الانتقال من شاشة البداية إلى التطبيق الرئيسي
class VoltAppWithSplash extends StatefulWidget {
  const VoltAppWithSplash({super.key});

  @override
  State<VoltAppWithSplash> createState() => _VoltAppWithSplashState();
}

class _VoltAppWithSplashState extends State<VoltAppWithSplash> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      // ✅ عرض شاشة البداية المتحركة
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: VoltSplashScreen(
          onFinished: (context) {
            setState(() {
              _showSplash = false; // الانتقال للتطبيق بعد انتهاء الأنيميشن
            });
          },
        ),
      );
    }
    
    // ✅ بعد انتهاء شاشة البداية، نعرض التطبيق الرئيسي
    return const VoltApp();
  }
}
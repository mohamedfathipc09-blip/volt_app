import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // الهوية البصرية الرئيسية للوضع الداكن (Premium Dark Navy & Neon Electric Identity)
  static const Color carbonBlack = Color(0xFF050B1D); // الخلفية الرئيسية #050B1D
  static const Color deepNavy = Color(0xFF071026);    // خلفية ثانوية متدرجة
  static const Color surfaceNavy = Color(0xFF0B1735); // خلفية البطاقات #0B1735
  static const Color cardElevated = Color(0xFF102048); // خلفية البطاقات النشطة
  static const Color borderNavy = Color(0xFF123F83);  // الحدود المضيئة الهادئة #123F83

  // الأزرق الكهربائي والسماوي المضيء (Neon Accents)
  static const Color electricBlue = Color(0xFF087CFF); // الأزرق الكهربائي #087CFF
  static const Color electricCyan = Color(0xFF00D9FF); // السماوي المضيء #00D9FF
  static const Color amberSpark = Color(0xFFFFB300);   // كهرماني للمؤشرات التحذيرية

  // الهوية اللونية للوضع الفاتح (Clean Engineering Light Mode)
  static const Color lightBackground = Color(0xFFF3F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFEAF2FF);
  static const Color lightBorder = Color(0xFFC7DAF3);

  // ألوان الأطوار الكهربائية القياسية (R / Y / B)
  static const Color phaseRed = Color(0xFFFF1744);
  static const Color phaseYellow = Color(0xFFFFD600);
  static const Color phaseBlue = Color(0xFF2979FF);

  // ألوان الحالات الهندسية (Safe / Warning / Danger)
  static const Color statusSafe = Color(0xFF00E676);
  static const Color statusWarning = Color(0xFFFFB300);
  static const Color statusDanger = Color(0xFFFF1744);

  // ألوان النصوص
  static const Color textPrimaryDark = Color(0xFFFFFFFF);   // النص الرئيسي #FFFFFF
  static const Color textSecondaryDark = Color(0xFFA9B9D3); // النص الثانوي #A9B9D3
  static const Color textPrimaryLight = Color(0xFF07132B);
  static const Color textSecondaryLight = Color(0xFF4A607A);

  // تدرجات الهوية الهندسية (Gradients)
  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF07122E),
      Color(0xFF050B1D),
      Color(0xFF040817),
    ],
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0E1E44),
      Color(0xFF0B1735),
    ],
  );

  static const LinearGradient lightCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF5F9FF),
    ],
  );

  static const LinearGradient heroAiBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0D285E),
      Color(0xFF091B42),
      Color(0xFF0B1735),
    ],
  );

  static const LinearGradient electricButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF087CFF),
      Color(0xFF00C6FF),
    ],
  );
}
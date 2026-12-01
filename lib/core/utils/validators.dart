class EngineeringValidators {
  EngineeringValidators._();

  static String? validatePositiveNumber(String? value, {required bool isAr}) {
    if (value == null || value.trim().isEmpty) {
      return isAr ? 'هذا الحقل مطلوب' : 'This field is required';
    }
    final numVal = double.tryParse(value.trim());
    if (numVal == null || numVal <= 0) {
      return isAr
          ? 'أدخل قيمة رقمية موجبة أكبر من صفر'
          : 'Enter a positive number greater than zero';
    }
    return null;
  }

  static String? validatePowerFactor(String? value, {required bool isAr}) {
    if (value == null || value.trim().isEmpty) return null;
    final pf = double.tryParse(value.trim());
    if (pf == null || pf <= 0.0 || pf > 1.0) {
      return isAr
          ? 'معامل القدرة يجب أن يكون بين 0.01 و 1.00'
          : 'Power Factor must be between 0.01 and 1.00';
    }
    return null;
  }

  static String? validatePercentage(String? value, {required bool isAr}) {
    if (value == null || value.trim().isEmpty) return null;
    final pct = double.tryParse(value.trim());
    if (pct == null || pct <= 0.0 || pct > 100.0) {
      return isAr
          ? 'النسبة المئوية يجب أن تكون بين 1 و 100%'
          : 'Percentage must be between 1 and 100%';
    }
    return null;
  }
}
// import 'package:flutter/material.dart';
//
// /// ألوان وتصميم متجر الزهراء - مطابق للموقع
// class AppTheme {
//   static const Color primary = Color(0xFFDC2626);
//   static const Color primaryDark = Color(0xFFB91C1C);
//   static const Color background = Color(0xFFF8FAFC);
//   static const Color surface = Color(0xFFFFFFFF);
//   static const Color textPrimary = Color(0xFF1E293B);
//   static const Color textSecondary = Color(0xFF64748B);
//   static const Color textMuted = Color(0xFF475569);
//   static const Color border = Color(0xFFE2E8F0);
//   static const Color divider = Color(0xFFF1F5F9);
//
//   static ThemeData get theme {
//     return ThemeData(
//       useMaterial3: true,
//       colorScheme: ColorScheme.light(
//         primary: primary,
//         onPrimary: Colors.white,
//         surface: surface,
//         onSurface: textPrimary,
//         error: const Color(0xFFDC2626),
//       ),
//       scaffoldBackgroundColor: background,
//       appBarTheme: const AppBarTheme(
//         elevation: 0,
//         centerTitle: true,
//         backgroundColor: surface,
//         foregroundColor: textPrimary,
//         titleTextStyle: TextStyle(
//           color: textPrimary,
//           fontSize: 18,
//           fontWeight: FontWeight.w700,
//         ),
//       ),
//       cardTheme: CardThemeData(
//         elevation: 0,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//         color: surface,
//       ),
//       elevatedButtonTheme: ElevatedButtonThemeData(
//         style: ElevatedButton.styleFrom(
//           backgroundColor: primary,
//           foregroundColor: Colors.white,
//           elevation: 0,
//           padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//         ),
//       ),
//       inputDecorationTheme: InputDecorationTheme(
//         filled: true,
//         fillColor: surface,
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//         contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';

/// 🎨 Theme احترافي لمتجر الزهراء
class AppTheme {
  // 🔴 لون الهوية (نستخدمه بذكاء فقط)
  static const Color accent = Color(0xFFDC2626);
  static const Color accentDark = Color(0xFFB91C1C);

  // ⚫ ألوان أساسية مريحة
  static const Color primary = Color(0xFF1E293B); // رمادي غامق أنيق
  static const Color primaryDark = Color(0xFF0F172A);

  //  ألوان عامة
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);

  //  نصوص
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF475569);

  //  حدود
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,

      //  نظام الألوان
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: accent,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        error: accent,
      ),

      scaffoldBackgroundColor: background,

      // 🔝 AppBar
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: surface,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20, // ✨ تعديل
          fontWeight: FontWeight.bold,
        ),
      ),

      // 📦 Cards
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // ✨ أنعم
        ),
        color: surface,
      ),

      // 🔘 Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent, // 🔴 فقط هنا
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
              horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // 📝 Inputs
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent), // 🔴 عند التركيز فقط
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),

      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: textSecondary,
        ),
      ),

      // ✨ Divider
      dividerColor: divider,
    );
  }
}
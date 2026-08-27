import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF075E54);
  static const primaryLight = Color(0xFF128C7E);
  static const accent = Color(0xFF25D366);
  static const bubbleMe = Color(0xFFDCF8C6);
  static const bubbleOther = Color(0xFFFFFFFF);
  static const chatBg = Color(0xFFECE5DD);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppColors.primary,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0E2A5C);
  static const red = Color(0xFFE53935);
  static const blue = Color(0xFF1E6FE8);
  static const skyBg = Color(0xFFEAF2FC);
  static const bubbleUser = Color(0xFFCFE3FB);
  static const field = Color(0xFFF7F9FC);
  static const border = Color(0xFFD9E1EC);
  static const muted = Color(0xFF6B7A90);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.red,
      primary: AppColors.red,
      secondary: AppColors.blue,
    ),
    scaffoldBackgroundColor: Colors.white,
  );
}

InputDecoration appInput(String hint, IconData icon, {Widget? suffix}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.muted),
    prefixIcon: Icon(icon, color: AppColors.muted),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.field,
    contentPadding: const EdgeInsets.symmetric(vertical: 16),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.blue),
    errorBorder: border(AppColors.red),
    focusedErrorBorder: border(AppColors.red),
  );
}

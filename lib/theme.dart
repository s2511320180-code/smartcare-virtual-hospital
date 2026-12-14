import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF1E5EFF);
  static const primaryDark = Color(0xFF0B3C9E);
  static const bg = Color(0xFFF1F6FD);
  static const text = Color(0xFF1B2B4B);
  static const muted = Color(0xFF6B7A99);
  static const border = Color(0xFFDDE7F6);
  static const green = Color(0xFF2EAD6B);
  static const orange = Color(0xFFF59E0B);
  static const red = Color(0xFFE5484D);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
}

InputDecoration fieldDeco(String label, {IconData? icon, String? hint}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(AppColors.border),
    enabledBorder: b(AppColors.border),
    focusedBorder: b(AppColors.primary),
  );
}

ButtonStyle filledStyle() => FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );

ButtonStyle outlinedStyle() => OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.primary),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );

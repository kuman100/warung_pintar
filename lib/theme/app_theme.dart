import 'package:flutter/material.dart';

class AppTheme {
  // Warna Utama
  static const Color primary = Color(0xFF2563EB);
  static const Color secondary = Color(0xFF3B82F6);
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  static const Color background = Color(0xFFF3F4F6);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);

  // --- GAYA TEXT (Fixed) ---
  static TextStyle headerStyle = const TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  // INI YANG TADI ERROR (Sekarang sudah ada)
  static TextStyle bodyStyle = const TextStyle(
    fontSize: 14,
    color: textSecondary,
  );

  static TextStyle priceStyle = const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: primary,
  );

  // Dekorasi Card (Fixed withValues)
  static BoxDecoration cardDecoration = BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(12),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05), // Pengganti withOpacity
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

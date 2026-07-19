import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Paleta principal — Navy/Grafite + Dourado
  static const Color primary = Color(0xFF1A2744);
  static const Color primaryLight = Color(0xFF243660);
  static const Color primaryDark = Color(0xFF0F1829);

  static const Color accent = Color(0xFFD4A843);
  static const Color accentLight = Color(0xFFE8C068);
  static const Color accentDark = Color(0xFFB8902E);

  // Superfícies dark mode
  static const Color surface = Color(0xFF1E2535);
  static const Color surfaceVariant = Color(0xFF252D40);
  static const Color surfaceCard = Color(0xFF2A3350);
  static const Color background = Color(0xFF141B2D);

  // Status de vencimento
  static const Color statusOk = Color(0xFF2ECC71);
  static const Color statusWarning = Color(0xFFF39C12);
  static const Color statusAlert = Color(0xFFE67E22);
  static const Color statusUrgent = Color(0xFFE74C3C);
  static const Color statusExpired = Color(0xFFC0392B);

  // Texto
  static const Color textPrimary = Color(0xFFF0F4FF);
  static const Color textSecondary = Color(0xFFB0BAD3);
  static const Color textDisabled = Color(0xFF6B7599);
  static const Color textOnAccent = Color(0xFF1A2744);

  // Bordas e divisores
  static const Color border = Color(0xFF2E3A55);
  static const Color divider = Color(0xFF1E2844);

  // Gradientes
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentLight, accentDark],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primary, background],
  );
}

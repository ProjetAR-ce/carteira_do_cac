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

  // Status de vencimento. Tons claros o bastante para texto pequeno: todos
  // passam de 4,5:1 (WCAG AA) sobre background, surface, surfaceVariant,
  // surfaceCard e sobre o gradiente do cabeçalho.
  static const Color statusOk = Color(0xFF2ECC71);
  static const Color statusWarning = Color(0xFFF39C12);
  static const Color statusAlert = Color(0xFFF0924A);
  static const Color statusUrgent = Color(0xFFFF7B6E);
  static const Color statusExpired = Color(0xFFFF8A80);

  /// Fundo cheio do selo "Vencido", sempre com texto branco (5,4:1).
  static const Color statusExpiredFill = Color(0xFFC0392B);

  // Texto
  static const Color textPrimary = Color(0xFFF0F4FF);
  static const Color textSecondary = Color(0xFFB0BAD3);
  /// Texto de apoio (dicas, rótulos). 4,7:1 no pior fundo do app.
  static const Color textDisabled = Color(0xFF98A3C4);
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

class AppConstants {
  AppConstants._();

  static const String appName = 'Carteira CAC';
  static const String appVersion = '1.0.0';

  /// Fonte remota dos banners de patrocinadores (clubes, despachantes,
  /// advogados, lojas...). Hoje é um JSON hospedado no próprio repositório
  /// do app; quando o site de gestão de anúncios existir, basta trocar a
  /// URL mantendo o mesmo formato (ver sponsors/README.md).
  static const String sponsorsUrl =
      'https://raw.githubusercontent.com/ProjetAR-ce/carteira_do_cac/main/sponsors/sponsors.json';

  // Dias de antecedência para alertas
  static const int alertDays90 = 90;
  static const int alertDays60 = 60;
  static const int alertDays30 = 30;
  static const int alertDays15 = 15;
  static const int alertDays7 = 7;
}

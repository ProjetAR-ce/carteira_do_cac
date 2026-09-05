class AppConstants {
  AppConstants._();

  static const String appName = 'Carteira CAC';
  static const String appVersion = '1.0.0';

  /// Site e painel de gestão dos anunciantes. Tudo que o app troca com a
  /// internet sai daqui — trocar de domínio é mexer só nesta linha.
  static const String siteUrl = 'https://carteiradocac.projetarsolucoes.com';

  /// Fonte remota dos banners de patrocinadores. Devolve o mesmo formato do
  /// antigo sponsors.json do repositório; o que muda é que agora quem
  /// responde é o painel, então pausar um banner (ou uma mensalidade vencer)
  /// tira o anunciante do ar sozinho.
  static const String sponsorsUrl = '$siteUrl/api/sponsors';

  /// Para onde o app avisa quais banners realmente apareceram na tela. É o
  /// que permite mostrar ao patrocinador quantas visualizações ele teve —
  /// o clique, esse, é contado pelo próprio link do banner.
  static const String sponsorEventsUrl = '$siteUrl/api/eventos';

  // Dias de antecedência para alertas
  static const int alertDays90 = 90;
  static const int alertDays60 = 60;
  static const int alertDays30 = 30;
  static const int alertDays15 = 15;
  static const int alertDays7 = 7;
}

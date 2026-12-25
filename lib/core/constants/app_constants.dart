class AppConstants {
  AppConstants._();

  static const String appName = 'Carteira do CAC';

  // Quem responde pelo app. A versão instalada vem do package_info_plus.
  static const String companyName = 'PROJETAR SOLUCOES TECNOLOGIA LTDA';
  static const String companyCnpj = '59.890.944/0001-24';
  static const String companyAddress =
      'Av. Jose Waldemar Rego, 774, Letra E, Alto Brilhante, Tauá/CE, CEP 63660-000';
  static const String contactEmail = 'licencaambiental@projetarsolucoes.com';

  /// Site e painel de gestão dos anunciantes. Tudo que o app troca com a
  /// internet sai daqui — trocar de domínio é mexer só nesta linha.
  static const String siteUrl = 'https://carteiradocac.projetarsolucoes.com';

  static const String privacyPolicyUrl = '$siteUrl/politica-de-privacidade';
  static const String termsOfUseUrl = '$siteUrl/termos-de-uso';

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

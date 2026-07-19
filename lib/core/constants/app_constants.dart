class AppConstants {
  AppConstants._();

  static const String appName = 'Carteira CAC';
  static const String appVersion = '1.0.0';

  // RevenueCat
  static const String revenueCatApiKeyAndroid = 'YOUR_REVENUECAT_ANDROID_KEY';
  static const String revenueCatApiKeyIos = 'YOUR_REVENUECAT_IOS_KEY';
  static const String premiumEntitlementId = 'premium';
  static const String premiumProductId = 'carteira_cac_premium';

  // Dias de antecedência para alertas
  static const int alertDays90 = 90;
  static const int alertDays60 = 60;
  static const int alertDays30 = 30;
  static const int alertDays15 = 15;

  // Limites do plano gratuito
  static const int freeWeaponsLimit = 1;
  static const int freeDocumentsPerWeaponLimit = 2;

  // Secure Storage keys
  static const String keyEncryptionKey = 'cac_enc_key';
  static const String keyPinHash = 'cac_pin_hash';
  static const String keyBiometricEnabled = 'cac_biometric';
  static const String keyPremiumStatus = 'cac_premium';

  // Tipos de documento
  static const String docTypeCr = 'CR';
  static const String docTypeCraf = 'CRAF';
  static const String docTypeGuiaTrafego = 'GUIA_TRAFEGO';
  static const String docTypeSigma = 'SIGMA';
  static const String docTypeCertClube = 'CERT_CLUBE';
  static const String docTypeOutro = 'OUTRO';

  // Validades padrão (dias)
  static const int defaultValidityCr = 1095;       // 3 anos
  static const int defaultValidityCraf = 1095;     // 3 anos
  static const int defaultValidityGuia = 10;       // 10 dias
  static const int defaultValiditySigma = 365;     // 1 ano
  static const int defaultValidityClube = 365;     // 1 ano
}

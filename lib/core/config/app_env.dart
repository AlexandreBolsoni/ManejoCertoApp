/// Configuracao de ambiente injetada via `--dart-define-from-file`.
///
/// Nenhum segredo privado de parceiros (ex.: WeatherLink Secret, Service Account FCM)
/// deve ser declarado neste arquivo ou embutido no binario mobile (Q4/Q5).
class AppEnv {
  const AppEnv._();

  static const String flavor = String.fromEnvironment(
    'APP_FLAVOR',
    defaultValue: 'dev',
  );

  static const String appDisplayName = 'Manejo Certo';
  static const String brandWordmark = 'ManejoCerto';

  static const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String firebaseAuthDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const String firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String firebaseMeasurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
  );

  /// Client ID OAuth web opcional para Google Sign-In nativo (serverClientId).
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// Chave opcional de tiles CARTO (nunca hardcoded — Q4/auditoria).
  static const String cartoApiKey = String.fromEnvironment('CARTO_API_KEY');

  /// Indica se as configuracoes publicas basicas do Firebase foram fornecidas.
  static bool get isFirebaseConfigured =>
      firebaseApiKey.isNotEmpty &&
      firebaseProjectId.isNotEmpty &&
      firebaseAppId.isNotEmpty;

  /// Origem oficial web para links externos (Q2: Landing, /docs e SEO na web).
  static const String webBaseUrl = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: 'https://manejocerto.app.br',
  );

  static bool get isProduction => flavor == 'prod';
}

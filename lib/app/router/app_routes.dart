/// Constantes oficiais de rotas nativas do Manejo Certo (escopo Q2/Q6).
///
/// Landing, `/docs` e paginas de SEO (137 URLs) permanecem exclusivamente na web.
class AppRoutes {
  const AppRoutes._();

  static const String root = '/';
  static const String login = '/entrar';
  static const String locationSetup = '/configurar-localizacao';

  // 5 abas principais do shell adaptativo
  static const String today = '/hoje';
  static const String radar = '/radar';
  static const String locations = '/talhoes';
  static const String market = '/mercado';
  static const String more = '/mais';

  // Rotas operacionais secundarias (dentro do shell)
  static const String alerts = '/alertas';
  static const String sources = '/fontes';
  static const String account = '/conta';
  static const String preferences = '/preferencias';

  // Aliases legados da web redirecionados conforme decisao travada Q6
  static const String legacyFarms = '/fazendas';
  static const String legacyTeam = '/equipe';
  static const String legacyPlan = '/plano';
}

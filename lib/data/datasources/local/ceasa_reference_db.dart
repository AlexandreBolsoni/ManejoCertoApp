import '../../models/market_models.dart';

/// Itens CEASA-ES e series de referencia historica portados de
/// `ManejoCerto/src/modules/market/repositories/market.repository.ts`.
///
/// Transparencia (Q4): nenhum preco simulado e rotulado como ao vivo;
/// itens CEASA-ES exibem explicitamente status "Aguardando API oficial CEASA-ES".
class CeasaReferenceDb {
  const CeasaReferenceDb._();

  static const List<CeasaPreviewItem> ceasaPreviewItems = [
    CeasaPreviewItem(
      id: 'ceasa-tomate',
      product: 'Tomate Mesa / Salada',
      category: 'Hortaliça',
      unit: 'Caixa 20 kg',
      unitsCovered: 'Cariacica · Cachoeiro · Colatina',
      statusLabel: 'Aguardando API oficial CEASA-ES',
    ),
    CeasaPreviewItem(
      id: 'ceasa-banana',
      product: 'Banana Prata',
      category: 'Fruta',
      unit: 'Caixa 20 kg',
      unitsCovered: 'Cariacica · São Mateus · Colatina',
      statusLabel: 'Aguardando API oficial CEASA-ES',
    ),
    CeasaPreviewItem(
      id: 'ceasa-gengibre',
      product: 'Gengibre Lavado',
      category: 'Raiz / Serrana',
      unit: 'Caixa 14 a 16 kg',
      unitsCovered: 'Cariacica · Região Serrana ES',
      statusLabel: 'Aguardando API oficial CEASA-ES',
    ),
    CeasaPreviewItem(
      id: 'ceasa-inhame',
      product: 'Inhame e Mandioca',
      category: 'Raiz / Tubérculo',
      unit: 'Caixa 20 kg',
      unitsCovered: 'Cariacica · Guarapari · Norte ES',
      statusLabel: 'Aguardando API oficial CEASA-ES',
    ),
  ];

  static const List<String> fallbackDayLabels = [
    'D-6',
    'D-5',
    'D-4',
    'D-3',
    'D-2',
    'Ontem',
    'Hoje',
  ];

  static const Map<String, List<double>> referenceSeries = {
    'usd': [5.58, 5.61, 5.65, 5.71, 5.75, 5.78, 5.83],
    'eur': [6.09, 6.14, 6.18, 6.24, 6.31, 6.35, 6.39],
    'arabica': [1625, 1640, 1635, 1658, 1664, 1672, 1680],
    'conilon': [942, 950, 955, 962, 960, 968, 974],
    'sojaSaca': [158, 159.5, 160, 161.2, 160.8, 162, 163.5],
    'milhoSaca': [66.2, 66.8, 67.1, 67.4, 67.8, 68.0, 68.4],
    'sojaTonUsd': [462, 465, 468, 471, 470, 474, 476],
    'milhoTonUsd': [189, 191, 192, 194, 193, 195, 196],
    'gengibreTonUsd': [1580, 1600, 1615, 1620, 1640, 1645, 1660],
  };
}

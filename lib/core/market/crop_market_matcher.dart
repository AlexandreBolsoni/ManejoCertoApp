import '../../data/models/ceasa_models.dart';
import '../utils/input_sanitizer.dart';

/// Regras de correspondencia cultura <-> boletim CEASA-ES (`cropMarketMatcher.ts`),
/// incluindo travas explicitas contra falsos positivos documentadas na v2.15.0:
/// - `CACAO` no boletim e o pescado **cação**, NUNCA a fruta *Cacau*.
/// - `UVA PASSA` / `UVA PASSAS` nao e uva fresca.
/// - `FAR.DE MANDIOCA` / `POLVILHO` nao e mandioca in natura.
class CropMarketMatcher {
  const CropMarketMatcher._();

  static const Map<String, List<String>> _cropAliases = {
    'banana': ['banana'],
    'tomate': ['tomate'],
    'mandioca': ['mandioca', 'aipim'],
    'aipim': ['mandioca', 'aipim'],
    'uva': ['uva'],
    'cacau': ['cacau'],
    'gengibre': ['gengibre'],
    'batata': ['batata'],
    'cebola': ['cebola'],
    'alho': ['alho'],
    'pimentao': ['pimentao'],
    'cenoura': ['cenoura'],
    'chuchu': ['chuchu'],
    'repolho': ['repolho'],
    'alface': ['alface'],
    'maracuja': ['maracuja'],
    'limao': ['limao'],
    'laranja': ['laranja'],
    'mamao': ['mamao'],
    'manga': ['manga'],
    'abacate': ['abacate'],
    'abacaxi': ['abacaxi'],
    'morango': ['morango'],
    'inhame': ['inhame'],
    'beterraba': ['beterraba'],
    'quiabo': ['quiabo'],
    'pepino': ['pepino'],
    'berinjela': ['berinjela'],
    'abobrinha': ['abobrinha'],
    'abobora': ['abobora'],
    'feijao': ['feijao'],
    'milho': ['milho verde'],
    'goiaba': ['goiaba'],
    'tangerina': ['tangerina', 'ponkan', 'mexerica'],
    'ponkan': ['tangerina', 'ponkan', 'mexerica'],
    'melancia': ['melancia'],
    'melao': ['melao'],
    'coco': ['coco'],
    'pimenta': ['pimenta'],
  };

  static bool itemMatchesCrop(CeasaLiveItem item, String cropName) {
    final normCrop = InputSanitizer.normalizeSearchText(cropName);
    final normItem = InputSanitizer.normalizeSearchText(item.name);
    if (normCrop.isEmpty || normItem.isEmpty) return false;

    // Bloqueios explicitos anti-falso-positivo (doc v2.15.0 §3.4)
    if (normCrop.contains('cacau')) {
      if (RegExp(r'\bcacao\b').hasMatch(normItem)) return false;
      return RegExp(r'\bcacau\b').hasMatch(normItem);
    }

    if (normCrop.contains('uva')) {
      if (normItem.contains('passa') || normItem.contains('suco')) return false;
    }

    if (normCrop.contains('mandioca') || normCrop.contains('aipim')) {
      if (normItem.contains('far ') ||
          normItem.contains('far.') ||
          normItem.contains('far de') ||
          normItem.contains('farde') ||
          normItem.contains('farinha') ||
          normItem.contains('polvilho') ||
          normItem.contains('tapioca')) {
        return false;
      }
    }

    // Variedades especificas de Banana (ex.: "Banana da Terra" nao deve trazer Prata/Nanica/Maca/Figo)
    if (normCrop.contains('banana')) {
      if (!RegExp(r'\bbanana\b').hasMatch(normItem)) return false;
      if (normCrop.contains('terra')) {
        return RegExp(r'\bterra\b').hasMatch(normItem);
      }
      if (normCrop.contains('prata')) {
        return RegExp(r'\bprata\b').hasMatch(normItem);
      }
      if (normCrop.contains('nanica') ||
          normCrop.contains('caturra') ||
          normCrop.contains('cavendish')) {
        return RegExp(r'\bnanica\b').hasMatch(normItem);
      }
      if (normCrop.contains('maca')) {
        return RegExp(r'\bmaca\b').hasMatch(normItem);
      }
      if (normCrop.contains('ouro')) {
        return RegExp(r'\bouro\b').hasMatch(normItem);
      }
      if (normCrop.contains('figo')) {
        return RegExp(r'\bfigo\b').hasMatch(normItem);
      }
      return true;
    }

    if (normCrop.contains('tomate')) {
      if (normItem.contains('seco') ||
          normItem.contains('extrato') ||
          normItem.contains('molho')) {
        return false;
      }
      if (!RegExp(r'\btomate\b').hasMatch(normItem)) return false;
      if (normCrop.contains('cereja')) {
        return normItem.contains('cereja');
      }
      if (normCrop.contains('italiano')) {
        return normItem.contains('italiano');
      }
      // Generico "Tomate" agrupa todas as variedades frescas (Longa Vida, Cereja, Italiano)
      return true;
    }

    if (normCrop.contains('batata')) {
      if (normItem.contains('palha') || normItem.contains('chips')) return false;
    }

    if (normItem.contains('suco de ') || normItem.contains('polpa de ')) {
      return false;
    }

    for (final entry in _cropAliases.entries) {
      if (normCrop.contains(entry.key)) {
        return entry.value.any((alias) {
          final pattern = RegExp('\\b${RegExp.escape(alias)}');
          return pattern.hasMatch(normItem);
        });
      }
    }

    final tokens = normCrop
        .split(' ')
        .where((t) => t.length >= 4)
        .toList(growable: false);
    if (tokens.isEmpty) return false;
    return tokens.any((token) => normItem.contains(token));
  }

  static List<CeasaLiveItem> filterByCrops(
    List<CeasaLiveItem> items,
    List<String> crops,
  ) {
    if (crops.isEmpty) return const [];
    return items
        .where((item) => crops.any((crop) => itemMatchesCrop(item, crop)))
        .toList(growable: false);
  }

  /// Verifica correspondencia entre uma cotacao nacional/exterior (ex.: Cafe Conilon,
  /// Soja, Milho, Trigo, Boi Gordo) e o nome de cultura salvo pelo usuario.
  static bool quoteMatchesCrop(String quoteName, String cropName) {
    final normQuote = InputSanitizer.normalizeSearchText(quoteName);
    final normCrop = InputSanitizer.normalizeSearchText(cropName);
    if (normQuote.isEmpty || normCrop.isEmpty) return false;
    if (normQuote.contains(normCrop) || normCrop.contains(normQuote)) {
      return true;
    }

    const commodityKeywords = [
      'cafe',
      'conilon',
      'arabica',
      'soja',
      'milho',
      'trigo',
      'boi',
      'bezerro',
      'vaca',
      'leite',
      'suino',
      'frango',
      'ovo',
      'algodao',
      'cacau',
      'acucar',
      'etanol',
      'arroz',
      'feijao',
      'banana',
      'laranja',
      'tomate',
    ];
    for (final kw in commodityKeywords) {
      if (normCrop.contains(kw) && normQuote.contains(kw)) {
        return true;
      }
    }

    final cropTokens = normCrop
        .split(' ')
        .where((t) => t.length >= 4 && t != 'para' && t != 'tipo')
        .toList(growable: false);
    return cropTokens.any((t) => normQuote.contains(t));
  }
}

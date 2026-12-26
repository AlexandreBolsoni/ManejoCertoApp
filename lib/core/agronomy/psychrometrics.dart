import 'dart:math' as math;

/// Equacoes psicrometricas e hidricas unificadas do Manejo Certo.
///
/// Decisao oficial travada (**Q7**): formula unica de Delta-T baseada em
/// **Stull (2011)** — `T_bulbo_seco - T_bulbo_umido` — substituindo `(100 - UR)/5`.
class Psychrometrics {
  const Psychrometrics._();

  /// Faixa de validade oficial de Stull (2011):
  /// T ∈ [-20 °C, 50 °C], UR ∈ [5%, 99%] ao nível do mar (1013,25 hPa).
  static bool isValidStullInput(double tempC, double humidityPct) {
    if (!tempC.isFinite || !humidityPct.isFinite) return false;
    return tempC >= -20.0 && tempC <= 50.0 && humidityPct >= 0.0 && humidityPct <= 100.0;
  }

  /// Calcula temperatura de bulbo umido (°C) pela aproximacao empirica de Stull (2011).
  /// Retorna `null` se as entradas forem invalidas (`NaN`/infinito/fora da faixa).
  static double? tryWetBulbTempStullC(double tempC, double humidityPct) {
    if (!isValidStullInput(tempC, humidityPct)) return null;
    if (humidityPct >= 99.5) return tempC;
    final rh = humidityPct.clamp(5.0, 99.0);
    final t = tempC;
    final tw = t * math.atan(0.151977 * math.sqrt(rh + 8.313659)) +
        math.atan(t + rh) -
        math.atan(rh - 1.676331) +
        0.00391838 * math.pow(rh, 1.5) * math.atan(0.023101 * rh) -
        4.686035;
    return tw.isFinite ? tw : null;
  }

  /// Calcula temperatura de bulbo umido (°C) pela aproximacao empirica de Stull (2011).
  static double wetBulbTempStullC(double tempC, double humidityPct) {
    final safeT = tempC.isFinite ? tempC.clamp(-20.0, 50.0) : 20.0;
    final safeRh = humidityPct.isFinite ? humidityPct.clamp(0.0, 100.0) : 60.0;
    return tryWetBulbTempStullC(safeT, safeRh) ?? safeT;
  }

  /// Calcula o indice Delta-T (°C) usando Stull (2011), retornando `null` se invalido.
  /// Sem piso artificial de 0,5 °C: em saturacao (UR >= 99,5% / neblina) retorna 0,0 °C.
  static double? tryCalculateDeltaTStull(double tempC, double humidityPct) {
    final wetBulb = tryWetBulbTempStullC(tempC, humidityPct);
    if (wetBulb == null) return null;
    final deltaT = math.max(0.0, tempC - wetBulb);
    return (deltaT * 10).roundToDouble() / 10;
  }

  /// Calcula o indice Delta-T (°C) usando Stull (2011), arredondado em 1 casa decimal.
  /// Faixa geral de referencia (GRDC/Embrapa): 2,0 °C a 8,0 °C.
  static double calculateDeltaTStull(double tempC, double humidityPct) {
    final value = tryCalculateDeltaTStull(tempC, humidityPct);
    if (value != null) return value;
    final wetBulb = wetBulbTempStullC(tempC, humidityPct);
    final safeT = tempC.isFinite ? tempC.clamp(-20.0, 50.0) : 20.0;
    final deltaT = math.max(0.0, safeT - wetBulb);
    return (deltaT * 10).roundToDouble() / 10;
  }

  /// Deficit de pressao de vapor (VPD em kPa) via equacao de Tetens (`null` se invalido).
  static double? tryCalculateVpdKpa(double tempC, double humidityPct) {
    if (!tempC.isFinite || !humidityPct.isFinite) return null;
    final rh = humidityPct.clamp(0.0, 100.0);
    final es = 0.6108 * math.exp((17.27 * tempC) / (tempC + 237.3));
    if (!es.isFinite) return null;
    return math.max(0.0, es * (1 - rh / 100.0));
  }

  /// Deficit de pressao de vapor (VPD em kPa) via equacao de Tetens.
  static double calculateVpdKpa(double tempC, double humidityPct) {
    return tryCalculateVpdKpa(tempC, humidityPct) ?? 0.0;
  }

  /// Estimativa do ponto de orvalho (°C) via equacao de Magnus.
  static double calculateDewPointC(double tempC, double humidityPct) {
    if (!tempC.isFinite || !humidityPct.isFinite) return 0.0;
    final rh = humidityPct.clamp(1.0, 100.0);
    const a = 17.27;
    const b = 237.7;
    final alpha = ((a * tempC) / (b + tempC)) + math.log(rh / 100.0);
    final dp = (b * alpha) / (a - alpha);
    return dp.isFinite ? (dp * 10).roundToDouble() / 10 : tempC;
  }
}

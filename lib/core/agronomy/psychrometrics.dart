import 'dart:math' as math;

/// Equacoes psicrometricas e hidricas unificadas do Manejo Certo.
///
/// Decisao oficial travada (**Q7**): formula unica de Delta-T baseada em
/// **Stull (2011)** — `T_bulbo_seco - T_bulbo_umido` — substituindo `(100 - UR)/5`.
class Psychrometrics {
  const Psychrometrics._();

  /// Calcula temperatura de bulbo umido (°C) pela aproximacao empirica de Stull (2011).
  static double wetBulbTempStullC(double tempC, double humidityPct) {
    final rh = humidityPct.clamp(10.0, 99.0);
    final t = tempC;
    return t * math.atan(0.151977 * math.sqrt(rh + 8.313659)) +
        math.atan(t + rh) -
        math.atan(rh - 1.676331) +
        0.00391838 * math.pow(rh, 1.5) * math.atan(0.023101 * rh) -
        4.686035;
  }

  /// Calcula o indice Delta-T (°C) usando Stull (2011), arredondado em 1 casa decimal.
  /// Faixa ideal de pulverizacao agricola: 2,0 °C a 8,0 °C.
  static double calculateDeltaTStull(double tempC, double humidityPct) {
    final wetBulb = wetBulbTempStullC(tempC, humidityPct);
    final deltaT = math.max(0.5, tempC - wetBulb);
    return (deltaT * 10).roundToDouble() / 10;
  }

  /// Deficit de pressao de vapor (VPD em kPa) via equacao de Tetens.
  static double calculateVpdKpa(double tempC, double humidityPct) {
    final rh = humidityPct.clamp(0.0, 100.0);
    final es = 0.6108 * math.exp((17.27 * tempC) / (tempC + 237.3));
    return math.max(0.0, es * (1 - rh / 100.0));
  }

  /// Estimativa do ponto de orvalho (°C) via equacao de Magnus.
  static double calculateDewPointC(double tempC, double humidityPct) {
    final rh = humidityPct.clamp(1.0, 100.0);
    const a = 17.27;
    const b = 237.7;
    final alpha = ((a * tempC) / (b + tempC)) + math.log(rh / 100.0);
    final dp = (b * alpha) / (a - alpha);
    return (dp * 10).roundToDouble() / 10;
  }
}

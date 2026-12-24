/// Conversao real entre sistema metrico e imperial (preferencia `metricUnits` — Q8).
class UnitConverter {
  const UnitConverter._();

  static double tempForDisplay(double celsius, {required bool metricUnits}) =>
      metricUnits ? celsius : (celsius * 9 / 5) + 32;

  static String formatTemp(double celsius, {required bool metricUnits}) {
    final value = tempForDisplay(celsius, metricUnits: metricUnits).round();
    final unit = metricUnits ? '°C' : '°F';
    return '$value$unit';
  }

  static String formatWind(double kmh, {required bool metricUnits}) {
    if (metricUnits) {
      final val = (kmh * 10).round() / 10;
      return '${val.toString().replaceAll('.', ',')} km/h';
    }
    final mph = (kmh * 0.621371 * 10).round() / 10;
    return '${mph.toString().replaceAll('.', ',')} mph';
  }

  static String formatRain(double mm, {required bool metricUnits}) {
    if (metricUnits) {
      final val = (mm * 10).round() / 10;
      return '${val.toString().replaceAll('.', ',')} mm';
    }
    final inches = (mm * 0.0393701 * 100).round() / 100;
    return '${inches.toString().replaceAll('.', ',')} in';
  }

  static String formatArea(double hectares, {required bool metricUnits}) {
    if (metricUnits) {
      final val = (hectares * 10).round() / 10;
      return '${val.toString().replaceAll('.', ',')} ha';
    }
    final acres = (hectares * 2.47105 * 10).round() / 10;
    return '${acres.toString().replaceAll('.', ',')} ac';
  }

  static String formatDistance(double km, {required bool metricUnits}) {
    if (metricUnits) {
      final val = (km * 10).round() / 10;
      return '${val.toString().replaceAll('.', ',')} km';
    }
    final miles = (km * 0.621371 * 10).round() / 10;
    return '${miles.toString().replaceAll('.', ',')} mi';
  }
}

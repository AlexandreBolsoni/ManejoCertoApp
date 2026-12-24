import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/weather_models.dart';

@immutable
class SampledWeatherPoint {
  const SampledWeatherPoint({
    required this.tempC,
    required this.humidityPct,
    required this.rainMmH,
    required this.rainAccumMm,
    required this.cloudHighPct,
    required this.cloudTotalPct,
    required this.estimatedCloudTopC,
    required this.windSpeedKmh,
    required this.windGustKmh,
    required this.windDirDeg,
    required this.pressureHpa,
  });

  final double tempC;
  final double humidityPct;
  final double rainMmH;
  final double rainAccumMm;
  final double cloudHighPct;
  final double cloudTotalPct;
  final int estimatedCloudTopC;
  final double windSpeedKmh;
  final double windGustKmh;
  final double windDirDeg;
  final double pressureHpa;
}

@immutable
class IsobarSegment {
  const IsobarSegment({
    required this.levelHpa,
    required this.lat1,
    required this.lon1,
    required this.lat2,
    required this.lon2,
  });

  final double levelHpa;
  final double lat1;
  final double lon1;
  final double lat2;
  final double lon2;
}

@immutable
class PressureCenter {
  const PressureCenter({
    required this.kind,
    required this.pressureHpa,
    required this.lat,
    required this.lon,
  });

  final String kind; // 'H' | 'L'
  final int pressureHpa;
  final double lat;
  final double lon;
}

/// Interpolacao bicubica Catmull-Rom 2D e extracao Marching Squares de isobaras,
/// portadas de `ManejoCerto/src/core/api/spatialWeatherGrid.api.ts`.
class WeatherSpatialMath {
  const WeatherSpatialMath._();

  static double _catmullRom(double p0, double p1, double p2, double p3, double t) {
    final t2 = t * t;
    final t3 = t2 * t;
    return 0.5 *
        (2 * p1 +
            (-p0 + p2) * t +
            (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 +
            (-p0 + 3 * p1 - 3 * p2 + p3) * t3);
  }

  static SampledWeatherPoint? samplePoint(
    SpatialWeatherGrid grid, {
    required double lat,
    required double lon,
    required int hourIdx,
    required int dayIdx,
  }) {
    if (grid.rows < 2 || grid.cols < 2 || grid.points.isEmpty) return null;
    final latRange = grid.maxLat - grid.minLat;
    final lonRange = grid.maxLon - grid.minLon;
    if (latRange == 0 || lonRange == 0) return null;

    final normR = (((lat - grid.minLat) / latRange) * (grid.rows - 1))
        .clamp(0.0, grid.rows - 1.0001);
    final normC = (((lon - grid.minLon) / lonRange) * (grid.cols - 1))
        .clamp(0.0, grid.cols - 1.0001);

    final r1 = normR.floor();
    final c1 = normC.floor();
    final fr = normR - r1;
    final fc = normC - c1;

    final r0 = math.max(0, r1 - 1);
    final r2 = math.min(grid.rows - 1, r1 + 1);
    final r3 = math.min(grid.rows - 1, r1 + 2);
    final c0 = math.max(0, c1 - 1);
    final c2 = math.min(grid.cols - 1, c1 + 1);
    final c3 = math.min(grid.cols - 1, c1 + 2);

    double at(List<double> list, int idx, double fallback) =>
        (idx >= 0 && idx < list.length) ? list[idx] : fallback;

    double bicubic(double Function(SpatialGridPoint p) getter, {bool clampZero = false}) {
      double rowVal(int rr) => _catmullRom(
            getter(grid.points[rr][c0]),
            getter(grid.points[rr][c1]),
            getter(grid.points[rr][c2]),
            getter(grid.points[rr][c3]),
            fc,
          );
      final val = _catmullRom(rowVal(r0), rowVal(r1), rowVal(r2), rowVal(r3), fr);
      return clampZero ? math.max(0.0, val) : val;
    }

    double windVec(bool isU) {
      double comp(SpatialGridPoint pt) {
        final spd = at(pt.hourlyWindSpeed, hourIdx, 0);
        final deg = at(pt.hourlyWindDir, hourIdx, 0);
        final rad = ((deg + 180) * math.pi) / 180;
        return isU ? math.sin(rad) * spd : -math.cos(rad) * spd;
      }

      final p00 = comp(grid.points[r1][c1]);
      final p01 = comp(grid.points[r1][c2]);
      final p10 = comp(grid.points[r2][c1]);
      final p11 = comp(grid.points[r2][c2]);
      return p00 * (1 - fr) * (1 - fc) +
          p01 * (1 - fr) * fc +
          p10 * fr * (1 - fc) +
          p11 * fr * fc;
    }

    final u = windVec(true);
    final v = windVec(false);
    final windSpeedKmh = math.sqrt(u * u + v * v);
    final windDirDeg = ((math.atan2(u, -v) * 180) / math.pi + 180 + 360) % 360;

    final rainMmH = bicubic((p) => at(p.hourlyRain, hourIdx, 0), clampZero: true);
    final rainAccum = bicubic((p) => at(p.dailyRainSum, dayIdx, 0), clampZero: true);
    final cloudHigh = math.min(
      100.0,
      bicubic((p) => at(p.hourlyCloudHigh, hourIdx, 0), clampZero: true),
    );
    final cloudTotal = math.min(
      100.0,
      bicubic((p) => at(p.hourlyCloudTotal, hourIdx, 0), clampZero: true),
    );
    final depthScore = cloudHigh * 0.8 + math.min(40.0, rainMmH * 8);
    final cloudTopC = (18 - math.min(96.0, depthScore * 0.92)).round();

    return SampledWeatherPoint(
      tempC: bicubic((p) => at(p.hourlyTemp, hourIdx, 25)),
      humidityPct: bicubic((p) => at(p.hourlyHumidity, hourIdx, 65), clampZero: true)
          .clamp(10.0, 100.0),
      rainMmH: rainMmH,
      rainAccumMm: rainAccum,
      cloudHighPct: cloudHigh,
      cloudTotalPct: cloudTotal,
      estimatedCloudTopC: cloudTopC,
      windSpeedKmh: windSpeedKmh,
      windGustKmh: bicubic((p) => at(p.hourlyWindGust, hourIdx, 0), clampZero: true),
      windDirDeg: windDirDeg,
      pressureHpa: bicubic((p) => at(p.hourlyPressure, hourIdx, 1013)),
    );
  }

  static ({List<IsobarSegment> segments, List<PressureCenter> centers}) extractIsobars(
    SpatialWeatherGrid grid, {
    required int hourIdx,
    double stepHpa = 1.5,
  }) {
    const sampleSize = 18;
    final field = <List<double>>[];
    var minP = double.infinity;
    var maxP = double.negativeInfinity;
    var minLat = grid.minLat;
    var minLon = grid.minLon;
    var maxLat = grid.minLat;
    var maxLon = grid.minLon;

    for (var r = 0; r < sampleSize; r++) {
      final row = <double>[];
      final lat =
          grid.minLat + (r / (sampleSize - 1)) * (grid.maxLat - grid.minLat);
      for (var c = 0; c < sampleSize; c++) {
        final lon =
            grid.minLon + (c / (sampleSize - 1)) * (grid.maxLon - grid.minLon);
        final p = samplePoint(grid, lat: lat, lon: lon, hourIdx: hourIdx, dayIdx: 0)
                ?.pressureHpa ??
            1013;
        row.add(p);
        if (p < minP) {
          minP = p;
          minLat = lat;
          minLon = lon;
        }
        if (p > maxP) {
          maxP = p;
          maxLat = lat;
          maxLon = lon;
        }
      }
      field.add(row);
    }

    final segments = <IsobarSegment>[];
    if (!minP.isFinite || !maxP.isFinite || maxP - minP < 0.2) {
      return (segments: segments, centers: const []);
    }

    double interp(double level, double v1, double v2) =>
        (v2 - v1).abs() < 0.0001 ? 0.5 : (level - v1) / (v2 - v1);

    final startLevel = (minP / stepHpa).ceil() * stepHpa;
    for (var level = startLevel; level <= maxP; level += stepHpa) {
      final lvl = (level * 10).round() / 10;
      for (var r = 0; r < sampleSize - 1; r++) {
        final latA =
            grid.minLat + (r / (sampleSize - 1)) * (grid.maxLat - grid.minLat);
        final latB = grid.minLat +
            ((r + 1) / (sampleSize - 1)) * (grid.maxLat - grid.minLat);
        for (var c = 0; c < sampleSize - 1; c++) {
          final lonA = grid.minLon +
              (c / (sampleSize - 1)) * (grid.maxLon - grid.minLon);
          final lonB = grid.minLon +
              ((c + 1) / (sampleSize - 1)) * (grid.maxLon - grid.minLon);

          final bl = field[r][c];
          final br = field[r][c + 1];
          final tr = field[r + 1][c + 1];
          final tl = field[r + 1][c];
          final crossings = <(double, double)>[];

          if ((bl < lvl) != (br < lvl)) {
            final t = interp(lvl, bl, br);
            crossings.add((latA, lonA + t * (lonB - lonA)));
          }
          if ((br < lvl) != (tr < lvl)) {
            final t = interp(lvl, br, tr);
            crossings.add((latA + t * (latB - latA), lonB));
          }
          if ((tl < lvl) != (tr < lvl)) {
            final t = interp(lvl, tl, tr);
            crossings.add((latB, lonA + t * (lonB - lonA)));
          }
          if ((bl < lvl) != (tl < lvl)) {
            final t = interp(lvl, bl, tl);
            crossings.add((latA + t * (latB - latA), lonA));
          }
          if (crossings.length >= 2) {
            segments.add(
              IsobarSegment(
                levelHpa: lvl,
                lat1: crossings[0].$1,
                lon1: crossings[0].$2,
                lat2: crossings[1].$1,
                lon2: crossings[1].$2,
              ),
            );
          }
        }
      }
    }

    final centers = maxP - minP >= 1.2
        ? [
            PressureCenter(
              kind: 'H',
              pressureHpa: maxP.round(),
              lat: maxLat,
              lon: maxLon,
            ),
            PressureCenter(
              kind: 'L',
              pressureHpa: minP.round(),
              lat: minLat,
              lon: minLon,
            ),
          ]
        : const <PressureCenter>[];

    return (segments: segments, centers: centers);
  }
}

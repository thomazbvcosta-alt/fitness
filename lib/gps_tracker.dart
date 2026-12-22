import 'dart:math' as math;

const double _earthRadiusMeters = 6371000;

double _toRadians(double degrees) => degrees * math.pi / 180;

/// Distância em metros entre duas coordenadas (fórmula de Haversine).
double distanceBetweenMeters(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  final deltaLatitude = _toRadians(latitude2 - latitude1);
  final deltaLongitude = _toRadians(longitude2 - longitude1);
  final sinLatitude = math.sin(deltaLatitude / 2);
  final sinLongitude = math.sin(deltaLongitude / 2);
  final a =
      sinLatitude * sinLatitude +
      math.cos(_toRadians(latitude1)) *
          math.cos(_toRadians(latitude2)) *
          sinLongitude *
          sinLongitude;
  final c = 2 * math.asin(math.min(1, math.sqrt(a)));
  return _earthRadiusMeters * c;
}

class RoutePoint {
  const RoutePoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  Map<String, Object> toJson() => <String, Object>{
    'lat': latitude,
    'lng': longitude,
  };
}

/// Acumula os pontos recebidos do GPS, filtrando ruído e somando a distância.
class GpsTrackAccumulator {
  GpsTrackAccumulator({
    this.maxAccuracyMeters = 50,
    this.minMoveMeters = 1.5,
    this.maxSegmentMeters = 1000,
  });

  /// Pontos com precisão pior que este valor são ignorados.
  final double maxAccuracyMeters;

  /// Deslocamentos menores que este valor são tratados como ruído parado.
  final double minMoveMeters;

  /// Saltos maiores que este valor são tratados como erro do GPS.
  final double maxSegmentMeters;

  final List<RoutePoint> _points = [];
  double _distanceMeters = 0;
  bool _breakPending = false;

  List<RoutePoint> get points => List<RoutePoint>.unmodifiable(_points);

  double get distanceMeters => _distanceMeters;

  double get distanceKm => _distanceMeters / 1000;

  /// Marca uma pausa: o próximo trecho não soma a distância percorrida durante
  /// a pausa, mas o ponto continua no percurso.
  void breakTrack() {
    _breakPending = true;
  }

  void reset() {
    _points.clear();
    _distanceMeters = 0;
    _breakPending = false;
  }

  /// Adiciona uma leitura do GPS. Retorna `true` quando o ponto foi aceito.
  bool add(
    double latitude,
    double longitude, {
    double? accuracyMeters,
  }) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return false;
    }
    if (accuracyMeters != null &&
        (!accuracyMeters.isFinite || accuracyMeters > maxAccuracyMeters)) {
      return false;
    }

    final point = RoutePoint(latitude: latitude, longitude: longitude);
    if (_points.isEmpty) {
      _points.add(point);
      return true;
    }

    final last = _points.last;
    final segment = distanceBetweenMeters(
      last.latitude,
      last.longitude,
      latitude,
      longitude,
    );
    if (segment < minMoveMeters) return false;
    if (segment > maxSegmentMeters) return false;

    if (_breakPending) {
      _breakPending = false;
      _points.add(point);
      return true;
    }

    _distanceMeters += segment;
    _points.add(point);
    return true;
  }
}

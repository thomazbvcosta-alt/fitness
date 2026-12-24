import 'package:fitness/gps_tracker.dart';

enum OutdoorActivityType {
  walk('walk', 'Caminhada'),
  run('run', 'Corrida'),
  bike('bike', 'Bicicleta');

  const OutdoorActivityType(this.value, this.label);

  final String value;
  final String label;

  static OutdoorActivityType? fromValue(String? value) {
    for (final type in OutdoorActivityType.values) {
      if (type.value == value) return type;
    }
    return null;
  }
}

class OutdoorActivityEntry {
  const OutdoorActivityEntry({
    required this.date,
    required this.type,
    required this.km,
    required this.minutes,
    this.route = const <RoutePoint>[],
  });

  final DateTime date;
  final OutdoorActivityType type;
  final double km;
  final int minutes;
  final List<RoutePoint> route;
}

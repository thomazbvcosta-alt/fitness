import 'package:fitness/gps_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calcula a distância entre coordenadas em metros', () {
    final distance = distanceBetweenMeters(0, 0, 0.01, 0);
    expect(distance, closeTo(1111.95, 0.5));
  });

  test('acumula pontos do GPS filtrando ruído, precisão ruim e saltos', () {
    final accumulator = GpsTrackAccumulator();

    expect(accumulator.add(0, 0, accuracyMeters: 5), isTrue);
    expect(accumulator.add(0.001, 0, accuracyMeters: 5), isTrue);
    expect(accumulator.distanceMeters, closeTo(111.19, 0.5));
    expect(accumulator.points, hasLength(2));

    // Parado: deslocamento menor que 1,5 m é ignorado.
    expect(
      accumulator.add(0.0010001, 0.0000001, accuracyMeters: 5),
      isFalse,
    );
    // Precisão ruim é ignorada.
    expect(accumulator.add(0.002, 0, accuracyMeters: 80), isFalse);
    // Salto grande demais é tratado como erro do GPS.
    expect(accumulator.add(0.2, 0, accuracyMeters: 5), isFalse);
    expect(accumulator.points, hasLength(2));

    expect(accumulator.add(0.002, 0, accuracyMeters: 5), isTrue);
    expect(accumulator.points, hasLength(3));
    expect(accumulator.distanceMeters, closeTo(222.39, 0.5));
    expect(accumulator.distanceKm, closeTo(0.222, 0.001));

    // Pausa: o primeiro ponto depois de retomar entra no percurso sem somar
    // a distância percorrida durante a pausa.
    accumulator.breakTrack();
    expect(accumulator.add(0.01, 0, accuracyMeters: 5), isTrue);
    expect(accumulator.distanceMeters, closeTo(222.39, 0.5));
    expect(accumulator.points, hasLength(4));
    expect(accumulator.add(0.011, 0, accuracyMeters: 5), isTrue);
    expect(accumulator.distanceMeters, closeTo(333.58, 0.5));
    expect(accumulator.points, hasLength(5));

    accumulator.reset();
    expect(accumulator.points, isEmpty);
    expect(accumulator.distanceMeters, 0);
  });

  test('ignora coordenadas inválidas', () {
    final accumulator = GpsTrackAccumulator();
    expect(accumulator.add(double.nan, 0), isFalse);
    expect(accumulator.add(95, 0), isFalse);
    expect(accumulator.add(0, 200), isFalse);
    expect(accumulator.points, isEmpty);
  });
}

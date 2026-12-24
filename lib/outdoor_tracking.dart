import 'dart:async';

import 'package:fitness/gps_tracker.dart';
import 'package:fitness/outdoor_activity.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

String _formatKm2(double kilometers) =>
    kilometers.toStringAsFixed(2).replaceAll('.', ',');

String _formatClock(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
  return '$mm:$ss';
}

String _shortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month';
}

IconData _activityIcon(OutdoorActivityType type) {
  return switch (type) {
    OutdoorActivityType.walk => Icons.directions_walk_rounded,
    OutdoorActivityType.run => Icons.directions_run_rounded,
    OutdoorActivityType.bike => Icons.directions_bike_rounded,
  };
}

enum _GpsState { idle, starting, tracking, paused, error }

/// Registra caminhada, corrida ou pedalada usando o GPS, calculando distância
/// e rota.
class GpsActivityPage extends StatefulWidget {
  const GpsActivityPage({super.key, required this.type});

  final OutdoorActivityType type;

  @override
  State<GpsActivityPage> createState() => _GpsActivityPageState();
}

class _GpsActivityPageState extends State<GpsActivityPage> {
  final GpsTrackAccumulator _accumulator = GpsTrackAccumulator();
  final Stopwatch _stopwatch = Stopwatch();
  StreamSubscription<Position>? _positionSubscription;
  Timer? _ticker;
  _GpsState _state = _GpsState.idle;
  String? _errorMessage;
  double? _accuracyMeters;
  DateTime? _startedAt;

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _start() async {
    if (_state == _GpsState.starting || _state == _GpsState.tracking) return;
    setState(() {
      _state = _GpsState.starting;
      _errorMessage = null;
      _accuracyMeters = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _state = _GpsState.error;
          _errorMessage =
              'O GPS está desligado. Ative a localização do aparelho e '
              'toque em Tentar novamente.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        if (!mounted) return;
        setState(() {
          _state = _GpsState.error;
          _errorMessage =
              'O acesso à localização foi negado. Permita a localização no '
              'aparelho ou navegador e toque em Tentar novamente.';
        });
        return;
      }

      _positionSubscription?.cancel();
      _ticker?.cancel();
      _accumulator.reset();
      _stopwatch
        ..reset()
        ..start();
      _startedAt = DateTime.now();
      _listenToPositions();
      _startTicker();
      if (!mounted) return;
      setState(() => _state = _GpsState.tracking);
    } on LocationServiceDisabledException {
      _failStart(
        'O GPS está desligado. Ative a localização do aparelho e toque em '
        'Tentar novamente.',
      );
    } on PermissionDeniedException {
      _failStart(
        'O acesso à localização foi negado. Permita a localização no '
        'aparelho ou navegador e toque em Tentar novamente.',
      );
    } catch (_) {
      _failStart(
        'Não foi possível acessar o GPS. Verifique se a localização está '
        'disponível e tente novamente.',
      );
    }
  }

  void _failStart(String message) {
    if (!mounted) return;
    setState(() {
      _state = _GpsState.error;
      _errorMessage = message;
    });
  }

  void _listenToPositions() {
    _positionSubscription?.cancel();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen(_onPosition, onError: _onPositionError);
  }

  void _onPosition(Position position) {
    if (!mounted || _state != _GpsState.tracking) return;
    _accumulator.add(
      position.latitude,
      position.longitude,
      accuracyMeters: position.accuracy,
    );
    setState(() => _accuracyMeters = position.accuracy);
  }

  void _onPositionError(Object error) {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();
    if (!mounted) return;
    setState(() {
      _state = _GpsState.error;
      _errorMessage = error is PermissionDeniedException
          ? 'O acesso à localização foi negado. Permita a localização e '
                'toque em Tentar novamente.'
          : 'Não foi possível ler o sinal do GPS. Tente novamente.';
    });
  }

  void _pause() {
    if (_state != _GpsState.tracking) return;
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();
    setState(() => _state = _GpsState.paused);
  }

  void _resume() {
    if (_state != _GpsState.paused) return;
    _accumulator.breakTrack();
    _stopwatch.start();
    _listenToPositions();
    _startTicker();
    setState(() => _state = _GpsState.tracking);
  }

  void _finish() {
    final distanceKm = _accumulator.distanceKm;
    if (distanceKm <= 0 || _accumulator.points.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nenhuma distância registrada ainda. Ande ou corra alguns '
            'metros antes de finalizar.',
          ),
        ),
      );
      return;
    }

    _positionSubscription?.cancel();
    _positionSubscription = null;
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();

    final rawMinutes = (_stopwatch.elapsed.inSeconds / 60).ceil();
    final minutes = rawMinutes < 1 ? 1 : (rawMinutes > 1440 ? 1440 : rawMinutes);
    final roundedKm = (distanceKm * 1000).round() / 1000;

    Navigator.of(context).pop(
      OutdoorActivityEntry(
        date: _startedAt ?? DateTime.now(),
        type: widget.type,
        km: roundedKm,
        minutes: minutes,
        route: _accumulator.points,
      ),
    );
  }

  String get _statusText {
    switch (_state) {
      case _GpsState.idle:
        return 'Toque em Iniciar para calcular sua distância pelo GPS.';
      case _GpsState.starting:
        return 'Solicitando acesso à localização...';
      case _GpsState.tracking:
        if (_accumulator.points.isEmpty) {
          final accuracy = _accuracyMeters;
          if (accuracy != null &&
              accuracy > _accumulator.maxAccuracyMeters) {
            return 'Sinal fraco do GPS (precisão de ${accuracy.round()} m). '
                'Vá para um local aberto.';
          }
          return 'Aguardando sinal do GPS...';
        }
        return 'Gravando seu percurso pelo GPS...';
      case _GpsState.paused:
        return 'Atividade pausada. Retome ou finalize para salvar.';
      case _GpsState.error:
        return _errorMessage ?? 'Não foi possível acessar o GPS.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _state == _GpsState.tracking;
    final isPaused = _state == _GpsState.paused;
    final isStarting = _state == _GpsState.starting;
    final accuracy = _accuracyMeters;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.type.label} com GPS',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      _activityIcon(widget.type),
                      size: 40,
                      color: const Color(0xFF177A5B),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatKm2(_accumulator.distanceKm),
                      key: const Key('gps-distance'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(
                            color: const Color(0xFF19352B),
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Text(
                      'km percorridos',
                      style: TextStyle(color: Color(0xFF718078)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _formatClock(_stopwatch.elapsed),
                      key: const Key('gps-time'),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: const Color(0xFF19352B),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Text(
                      'tempo',
                      style: TextStyle(color: Color(0xFF718078)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _statusText,
                      key: const Key('gps-status'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _state == _GpsState.error
                            ? const Color(0xFFB3261E)
                            : const Color(0xFF52665C),
                        height: 1.3,
                      ),
                    ),
                    if (accuracy != null &&
                        (isActive || isPaused)) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Precisão do GPS: ±${accuracy.round()} m',
                        key: const Key('gps-accuracy'),
                        style: const TextStyle(
                          color: Color(0xFF718078),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_state == _GpsState.idle || _state == _GpsState.error)
              FilledButton.icon(
                key: const Key('gps-start'),
                onPressed: _start,
                icon: const Icon(Icons.gps_fixed_rounded),
                label: Text(
                  _state == _GpsState.error
                      ? 'Tentar novamente'
                      : 'Iniciar',
                ),
              )
            else if (isStarting)
              FilledButton.icon(
                onPressed: null,
                icon: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                label: const Text('Aguardando permissão do GPS...'),
              )
            else if (isActive) ...[
              OutlinedButton.icon(
                key: const Key('gps-pause'),
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
                label: const Text('Pausar'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('gps-finish'),
                onPressed: _finish,
                icon: const Icon(Icons.flag_rounded),
                label: const Text('Finalizar e salvar'),
              ),
            ] else if (isPaused) ...[
              FilledButton.icon(
                key: const Key('gps-resume'),
                onPressed: _resume,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Retomar'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('gps-finish'),
                onPressed: _finish,
                icon: const Icon(Icons.flag_rounded),
                label: const Text('Finalizar e salvar'),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'O GPS calcula a distância automaticamente. No fim, o app '
              'mostra o mapa com o seu percurso. Use locais abertos para '
              'melhor precisão do sinal.',
              style: TextStyle(color: Color(0xFF718078), height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mostra o mapa com o percurso exato registrado pelo GPS.
class ActivityMapPage extends StatelessWidget {
  const ActivityMapPage({super.key, required this.entry});

  final OutdoorActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final points = entry.route
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList();
    final hasRoute = points.length >= 2;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mapa do percurso',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F4EF),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _activityIcon(entry.type),
                        color: const Color(0xFF177A5B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.type.label,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${entry.minutes} min • ${_shortDate(entry.date)}',
                            style: const TextStyle(
                              color: Color(0xFF718078),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_formatKm2(entry.km)} km',
                      key: const Key('activity-map-distance'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF19352B),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: hasRoute
                    ? FlutterMap(
                        key: const Key('activity-route-map'),
                        options: MapOptions(
                          initialCameraFit: CameraFit.bounds(
                            bounds: LatLngBounds.fromPoints(points),
                            padding: const EdgeInsets.all(40),
                            maxZoom: 18,
                          ),
                          interactionOptions: const InteractionOptions(
                            flags:
                                InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.fitness',
                            maxNativeZoom: 19,
                          ),
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: points,
                                strokeWidth: 5,
                                color: const Color(0xFF177A5B),
                                borderStrokeWidth: 2,
                                borderColor: Colors.white,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: points.first,
                                width: 32,
                                height: 32,
                                child: const _RouteMarker(
                                  color: Color(0xFF259B79),
                                  icon: Icons.play_arrow_rounded,
                                  label: 'Início do percurso',
                                ),
                              ),
                              Marker(
                                point: points.last,
                                width: 32,
                                height: 32,
                                child: const _RouteMarker(
                                  color: Color(0xFFB36C28),
                                  icon: Icons.flag_rounded,
                                  label: 'Fim do percurso',
                                ),
                              ),
                            ],
                          ),
                          SimpleAttributionLayer.singleLink(
                            text: '© OpenStreetMap contributors',
                            backgroundColor: const Color(0xD9FFFFFF),
                            foregroundColor: const Color(0xFF19352B),
                          ),
                        ],
                      )
                    : const _NoRoutePlaceholder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('close-activity-map'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Concluir'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoRoutePlaceholder extends StatelessWidget {
  const _NoRoutePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEAF0EC),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.map_outlined, size: 40, color: Color(0xFF718078)),
          SizedBox(height: 8),
          Text(
            'Este registro não tem um percurso salvo no mapa.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF52665C)),
          ),
        ],
      ),
    );
  }
}

class _RouteMarker extends StatelessWidget {
  const _RouteMarker({
    required this.color,
    required this.icon,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

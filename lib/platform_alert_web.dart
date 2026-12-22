import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

web.AudioContext? _audioContext;

Future<void> prepareWorkoutAlert() async {
  _audioContext ??= web.AudioContext();
  final context = _audioContext!;
  if (context.state == 'suspended') {
    await context.resume().toDart;
  }
}

Future<void> playWorkoutAlert() async {
  await HapticFeedback.vibrate();
  final context = _audioContext ??= web.AudioContext();
  if (context.state == 'suspended') {
    await context.resume().toDart;
  }

  for (var index = 0; index < 3; index++) {
    final oscillator = context.createOscillator();
    final volume = context.createGain();
    final startAt = context.currentTime + index * 0.35;
    oscillator.frequency.value = 880;
    volume.gain.value = 0.2;
    oscillator.connect(volume);
    volume.connect(context.destination);
    oscillator.start(startAt);
    oscillator.stop(startAt + 0.2);
  }
}

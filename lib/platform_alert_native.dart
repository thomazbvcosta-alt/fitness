import 'package:flutter/services.dart';

Future<void> prepareWorkoutAlert() async {}

Future<void> playWorkoutAlert() async {
  await HapticFeedback.vibrate();
  await SystemSound.play(SystemSoundType.alert);
}

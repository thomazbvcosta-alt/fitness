import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class AlarmPermissionStatus {
  const AlarmPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;
}

class WorkoutAlarmService {
  static const notificationId = 7101;
  static const _androidChannelId = 'workout_timer';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> initialize() async {
    if (!isSupportedPlatform || _initialized) return;

    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    if (initialized != true) {
      throw StateError(
        'Não foi possível iniciar as notificações do cronômetro.',
      );
    }
    _initialized = true;
  }

  Future<AlarmPermissionStatus> requestPermissions() async {
    if (!_initialized) {
      return const AlarmPermissionStatus(
        notificationsGranted: false,
        exactAlarmsGranted: false,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notificationsGranted =
          await android?.requestNotificationsPermission() ?? false;
      if (!notificationsGranted) {
        return const AlarmPermissionStatus(
          notificationsGranted: false,
          exactAlarmsGranted: false,
        );
      }
      final exactAlarmsGranted =
          await android?.requestExactAlarmsPermission() ?? false;
      return AlarmPermissionStatus(
        notificationsGranted: notificationsGranted,
        exactAlarmsGranted: exactAlarmsGranted,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final granted =
          await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
      return AlarmPermissionStatus(
        notificationsGranted: granted,
        exactAlarmsGranted: true,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final granted =
          await _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
      return AlarmPermissionStatus(
        notificationsGranted: granted,
        exactAlarmsGranted: true,
      );
    }

    return const AlarmPermissionStatus(
      notificationsGranted: false,
      exactAlarmsGranted: false,
    );
  }

  Future<void> schedule({
    required DateTime at,
    required String body,
    required bool exact,
  }) async {
    if (!_initialized || !isSupportedPlatform) {
      throw StateError(
        'As notificações em segundo plano não estão disponíveis.',
      );
    }

    await _plugin.zonedSchedule(
      id: notificationId,
      title: 'Hora de treinar!',
      body: body,
      scheduledDate: timezone.TZDateTime.from(at, timezone.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          'Cronômetro de treino',
          channelDescription: 'Aviso quando o cronômetro de treino terminar',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
        macOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'workout-timer',
    );
  }

  Future<void> cancel() async {
    if (!_initialized || !isSupportedPlatform) return;
    await _plugin.cancel(id: notificationId);
  }
}

final workoutAlarmService = WorkoutAlarmService();

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import '../models/medicine.dart';

/// Schedules the "running low" and "runs out today" alerts.
abstract class StockNotifier {
  Future<void> init();
  Future<void> requestPermission();
  Future<void> reschedule(List<Medicine> medicines, int hour, S s);
}

/// Used in tests and as a fallback when the platform plugin is unavailable.
class NoopNotifier implements StockNotifier {
  @override
  Future<void> init() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> reschedule(List<Medicine> medicines, int hour, S s) async {}
}

/// A planned alert, kept separate from the plugin so it can be unit tested.
class PlannedAlert {
  const PlannedAlert(this.when, this.title, this.body);
  final DateTime when;
  final String title;
  final String body;
}

/// Because stock is a pure function of the date, the days on which a medicine
/// turns low and runs out are known in advance and can simply be scheduled.
List<PlannedAlert> planAlerts(
    List<Medicine> medicines, int hour, S s, DateTime now) {
  final alerts = <PlannedAlert>[];
  for (final m in medicines) {
    if (!m.autoDeduct) continue;
    final left = m.daysLeft(now);
    final low = m.lowDate(now);
    final out = m.runOutDate(now);
    if (left == null || low == null || out == null) continue;

    final lowAt = DateTime(low.year, low.month, low.day, hour);
    final outAt = DateTime(out.year, out.month, out.day, hour);
    if (lowAt.isAfter(now) && lowAt.isBefore(outAt)) {
      final daysAtAlert = left < m.alertDays ? left : m.alertDays;
      alerts.add(PlannedAlert(
        lowAt,
        s.t('notifLowTitle', {'name': m.name}),
        s.t('notifLowBody', {'n': '$daysAtAlert'}),
      ));
    }
    if (outAt.isAfter(now)) {
      alerts.add(PlannedAlert(
        outAt,
        s.t('notifOutTitle', {'name': m.name}),
        s.t('notifOutBody'),
      ));
    }
  }
  return alerts;
}

class LocalNotifier implements StockNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  @override
  Future<void> requestPermission() async {
    if (!_ready) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}
  }

  @override
  Future<void> reschedule(List<Medicine> medicines, int hour, S s) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'stock_alerts',
          s.t('channelName'),
          channelDescription: s.t('channelDesc'),
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      );
      var id = 0;
      for (final a in planAlerts(medicines, hour, s, DateTime.now())) {
        // The alert is a fixed instant, so UTC avoids needing the device zone.
        await _plugin.zonedSchedule(
          id++,
          a.title,
          a.body,
          tz.TZDateTime.from(a.when, tz.UTC),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {}
  }
}

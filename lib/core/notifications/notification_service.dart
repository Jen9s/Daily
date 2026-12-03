import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';
import '../utils/date_utils.dart';
import 'reminder_planner.dart';

/// Local notifications via flutter_local_notifications. Uses inexact alarms
/// (no SCHEDULE_EXACT_ALARM permission needed).
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String deadlinesChannelId = 'deadlines';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Sets up time zones and the plugin. Idempotent.
  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep the default (UTC) location if the device zone is unknown.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  /// Asks for the Android 13+ notification permission. False if not granted
  /// or not applicable. Call at the point of use, not at startup.
  Future<bool> requestPermission() async {
    await init();
    return (await _android?.requestNotificationsPermission()) ?? false;
  }

  /// Replaces all pending deadline reminders with [reminders].
  Future<void> rescheduleAll(
    List<PlannedReminder> reminders,
    AppLocalizations l,
  ) async {
    await init();
    await _plugin.cancelAllPendingNotifications();
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        deadlinesChannelId,
        l.notifChannelDeadlines,
        importance: Importance.defaultImportance,
      ),
    );

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        deadlinesChannelId,
        l.notifChannelDeadlines,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    for (final r in reminders) {
      final deadline = fromDateKey(r.deadlineKey);
      final dateText = deadline == null
          ? r.deadlineKey
          : DateFormat.yMMMd(l.localeName).format(deadline);
      final title = r.daysBefore == 1
          ? l.notifDeadlineTomorrow(r.title)
          : l.notifDeadlineWeek(r.title);
      try {
        await _plugin.zonedSchedule(
          id: r.id,
          title: title,
          body: l.notifDeadlineBody(dateText),
          scheduledDate: tz.TZDateTime.from(r.fireAtLocal, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {
        // One failing item must not stop the others from being scheduled.
      }
    }
  }
}

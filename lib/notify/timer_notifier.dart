import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zt_reminders/zt_reminders.dart';

import '../l10n/l10n.dart';

/// Shows that a timer is running, outside the app.
abstract interface class TimerNotifier {
  /// A lasting notification with a clock counting from [start] and a Stop
  /// button (Android), and, when
  /// [nudgeAt] is in the future, one "still running?" reminder then.
  /// [title] is the only entry text that leaves the vault.
  Future<void> showRunning({
    required DateTime start,
    required String title,
    DateTime? nudgeAt,
  });

  Future<void> clear();

  /// Asks for notification permission. False when it is off.
  Future<bool> requestPermission();
}

/// For tests and platforms without notifications.
class NoopTimerNotifier implements TimerNotifier {
  DateTime? runningSince;
  String? title;
  DateTime? nudgeAt;

  @override
  Future<void> showRunning({
    required DateTime start,
    required String title,
    DateTime? nudgeAt,
  }) async {
    runningSince = start;
    this.title = title;
    this.nudgeAt = nudgeAt;
  }

  @override
  Future<void> clear() async {
    runningSince = null;
    title = null;
    nudgeAt = null;
  }

  @override
  Future<bool> requestPermission() async => true;
}

class LocalTimerNotifier implements TimerNotifier {
  LocalTimerNotifier([ZtReminders? reminders])
    : _reminders = reminders ?? ZtReminders.forThisPlatform();

  /// The core's reminders (zt_reminders): the plugin, permission and the
  /// "still running?" nudge.
  final ZtReminders _reminders;

  /// The ids and channel id are Time's own, as before the move.
  static const _runningId = 1;
  static const _nudgeId = 2;

  /// The running notification, posted by the Android side.
  static const _running = MethodChannel('dev.sagron.zerotrusttime/running_notification');

  bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The nudge's channel, in the app's language.
  static ZtReminderChannel _nudgeChannel(AppL10n l) => ZtReminderChannel(
    id: 'timer_nudge',
    name: l.channelLong,
    description: l.channelLongBody,
    visibility: NotificationVisibility.private,
  );

  @override
  Future<bool> requestPermission() => _reminders.requestPermission();

  @override
  Future<void> showRunning({
    required DateTime start,
    required String title,
    DateTime? nudgeAt,
  }) async {
    await _reminders.initialize();
    final l = currentL10n;
    // The live clock and its Stop button are Android only; iOS gets only
    // the nudge. Posted natively (RunningTimerNotification.kt) so that Stop
    // works while the vault is locked, like the widget's Stop.
    if (_android) {
      await _running.invokeMethod<void>('show', {
        'start': start.millisecondsSinceEpoch,
        'title': title,
        'body': l.tapToOpen,
        'stop': l.stop,
        'channelName': l.channelRunning,
        'channelDescription': l.channelRunningBody,
        // For a timer started by place while the app is closed.
        'running': l.timerRunning,
      });
    }
    // Also a nudge already shown for an earlier timer.
    await _reminders.cancel(_nudgeId);
    if (nudgeAt != null && nudgeAt.isAfter(DateTime.now())) {
      // The only reminder Time sets. An instant, so the phone's time zone
      // doesn't matter; not exact: close enough for a nudge, and needs no
      // exact-alarm permission.
      await _reminders.sync([
        ZtReminder.at(
          id: _nudgeId,
          at: nudgeAt,
          title: l.timerStillRunning,
          body: l.timerStillRunningBody,
          channel: _nudgeChannel(l),
        ),
      ]);
    }
  }

  @override
  Future<void> clear() async {
    await _reminders.initialize();
    if (_android) {
      await _running.invokeMethod<void>('clear');
    }
    // Also one an older version posted through the plugin.
    await _reminders.cancel(_runningId);
    await _reminders.cancel(_nudgeId);
  }
}

final timerNotifierProvider = Provider<TimerNotifier>((ref) {
  if (kIsWeb ||
      !(defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    return NoopTimerNotifier();
  }
  return LocalTimerNotifier();
});

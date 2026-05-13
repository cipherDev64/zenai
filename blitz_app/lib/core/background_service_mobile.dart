import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'notifications.dart';
import 'zen_brain.dart';

const kProactiveCheckTask = 'zen_proactive_check';
const kMorningBriefingTask = 'zen_morning_briefing';
const kTaskReprioritizeTask = 'zen_reprioritize';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      switch (task) {
        case kProactiveCheckTask:
          final notifications = ZenNotifications();
          await notifications.init();
          await notifications.runProactiveChecks();
          break;
        case kMorningBriefingTask:
          final brain = ZenBrain();
          await brain.init();
          final briefing = await brain.generateMorningBriefing();
          final notifications = ZenNotifications();
          await notifications.init();
          await notifications.showMorningBriefing(briefing);
          break;
        case kTaskReprioritizeTask:
          final brain = ZenBrain();
          await brain.init();
          await brain.analyzeAndPrioritizeTasks();
          break;
      }
      return true;
    } catch (e) {
      debugPrint('[Background] Task $task failed: $e');
      return false;
    }
  });
}

class BackgroundService {
  static Future<void> init() async {
    if (kIsWeb) return;

    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    await Workmanager().registerPeriodicTask(
      kProactiveCheckTask,
      kProactiveCheckTask,
      frequency: const Duration(hours: 1),
      initialDelay: Duration.zero,
      constraints: Constraints(networkType: NetworkType.notRequired),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    await Workmanager().registerPeriodicTask(
      kMorningBriefingTask,
      kMorningBriefingTask,
      frequency: const Duration(hours: 24),
      initialDelay: _timeUntilMorning(),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    await Workmanager().registerPeriodicTask(
      kTaskReprioritizeTask,
      kTaskReprioritizeTask,
      frequency: const Duration(hours: 4),
      initialDelay: Duration.zero,
      constraints: Constraints(networkType: NetworkType.notRequired),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );
  }

  static Duration _timeUntilMorning() {
    final now = DateTime.now();
    var morning = DateTime(now.year, now.month, now.day, 7, 0);
    if (morning.isBefore(now)) {
      morning = morning.add(const Duration(days: 1));
    }
    return morning.difference(now);
  }
}

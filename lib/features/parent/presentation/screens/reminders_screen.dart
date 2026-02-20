import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../habit/domain/models/habit_model.dart';
import '../../../habit/data/habit_library.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> initializeNotifications() async {
  tz.initializeTimeZones();
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);
  await flutterLocalNotificationsPlugin.initialize(settings);
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
}

Future<void> scheduleNotification({
  required int id,
  required String title,
  required String body,
  required DateTime scheduledTime,
}) async {
  await flutterLocalNotificationsPlugin.zonedSchedule(
    id,
    title,
    body,
    tz.TZDateTime.from(scheduledTime, tz.local),
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'habit_reminders',
        'Habit Reminders',
        channelDescription: 'Daily reminders for your habits',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    ),
    uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    matchDateTimeComponents: DateTimeComponents.time,
  );
}

HabitModel? _findHabitById(String habitId) {
  for (final h in HabitLibrary.habits) {
    if (h.id == habitId) return h;
  }
  return null;
}

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  @override
  void initState() {
    super.initState();
    initializeNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.whenOrNull(authenticated: (user) => user);
    final activeKidId = ref.watch(activeKidIdProvider);
    final userHabitsAsync = ref.watch(userHabitsProvider);

    if (user == null || activeKidId == null) {
      return const Scaffold(
        body: Center(child: Text('No active kid selected.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await _rescheduleAllReminders(userHabitsAsync.value ?? []);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reminders rescheduled')),
                );
              }
            },
            tooltip: 'Reschedule all reminders',
          ),
        ],
      ),
      body: userHabitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Failed to load reminders.')),
        data: (userHabits) {
          if (userHabits.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.alarm, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No habits yet. Select habits from the library.'),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Set reminder times for each habit',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              ...userHabits.map((uh) => ReminderTile(userHabit: uh)),
            ],
          );
        },
      ),
    );
  }

  Future<void> _rescheduleAllReminders(List userHabits) async {
    await flutterLocalNotificationsPlugin.cancelAll();
    for (final uh in userHabits) {
      final doc = await FirebaseFirestore.instance.collection('reminders').doc(uh.id).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final timeStr = data['time'] as String?;
        final days = List<int>.from(data['days'] as List<dynamic>? ?? []);
        if (timeStr != null && days.isNotEmpty) {
          final parts = timeStr.split(':');
          final hour = int.parse(parts[0]);
          final minute = int.parse(parts[1]);
          final habit = _findHabitById(uh.habitId);
          if (habit != null) {
            for (final day in days) {
              final scheduled = _nextOccurrence(hour: hour, minute: minute, weekday: day);
              await scheduleNotification(
                id: uh.id.hashCode + day,
                title: 'Habit Reminder',
                body: habit.title,
                scheduledTime: scheduled,
              );
            }
          }
        }
      }
    }
  }

  DateTime _nextOccurrence({required int hour, required int minute, required int weekday}) {
    final now = DateTime.now();
    DateTime scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    // Adjust to the correct weekday (1=Mon ... 7=Sun)
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    // If the time has passed today, move to next week
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }
    return scheduled;
  }
}

class ReminderTile extends ConsumerStatefulWidget {
  final dynamic userHabit;
  const ReminderTile({super.key, required this.userHabit});

  @override
  ConsumerState<ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<ReminderTile> {
  TimeOfDay? _time;
  Set<int> _selectedDays = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final doc = await FirebaseFirestore.instance
        .collection('reminders')
        .doc(widget.userHabit.id)
        .get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final timeStr = data['time'] as String?;
      if (timeStr != null) {
        final parts = timeStr.split(':');
        _time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
      _selectedDays = Set<int>.from(data['days'] as List<dynamic>? ?? []);
      setState(() {});
    }
  }

  Future<void> _saveSettings() async {
    await FirebaseFirestore.instance
        .collection('reminders')
        .doc(widget.userHabit.id)
        .set({
      'userHabitId': widget.userHabit.id,
      'time': _time != null ? '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}' : null,
      'days': _selectedDays.toList(),
    });
    // Reschedule notifications for this habit
    await _scheduleForThisHabit();
  }

  Future<void> _scheduleForThisHabit() async {
    // Cancel existing notifications for this habit
    await flutterLocalNotificationsPlugin.cancel(widget.userHabit.id.hashCode);
    if (_time == null || _selectedDays.isEmpty) return;

    final habit = _findHabitById(widget.userHabit.habitId);
    if (habit == null) return;

    for (final day in _selectedDays) {
      final scheduled = _nextOccurrence(hour: _time!.hour, minute: _time!.minute, weekday: day);
      await scheduleNotification(
        id: widget.userHabit.id.hashCode + day,
        title: 'Habit Reminder',
        body: habit.title,
        scheduledTime: scheduled,
      );
    }
  }

  DateTime _nextOccurrence({required int hour, required int minute, required int weekday}) {
    final now = DateTime.now();
    DateTime scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    // Adjust to the correct weekday (1=Mon ... 7=Sun)
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    // If the time has passed today, move to next week
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }
    return scheduled;
  }

  @override
  Widget build(BuildContext context) {
    final habit = _findHabitById(widget.userHabit.habitId);
    if (habit == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'This habit is no longer available.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_getCategoryIcon(habit.category), color: _getCategoryColor(habit.category)),
                const SizedBox(width: 12),
                Expanded(child: Text(habit.title, style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Time: '),
                TextButton(
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0));
                    if (picked != null) {
                      setState(() => _time = picked);
                      await _saveSettings();
                    }
                  },
                  child: Text(_time != null ? '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}' : 'Set time'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Days:'),
            Wrap(
              spacing: 8,
              children: ['M', 'T', 'W', 'Th', 'F', 'Sa', 'Su'].asMap().entries.map((entry) {
                final i = entry.key;
                final label = entry.value;
                final day = i + 1; // TimeOfDay/weekdays: 1=Mon ... 7=Sun
                final isSelected = _selectedDays.contains(day);
                return FilterChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedDays.add(day);
                      } else {
                        _selectedDays.remove(day);
                      }
                    });
                    _saveSettings();
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(HabitCategory category) {
    switch (category) {
      case HabitCategory.focus:
        return Icons.work;
      case HabitCategory.emotions:
        return Icons.favorite;
      case HabitCategory.communication:
        return Icons.people;
      case HabitCategory.physical:
        return Icons.fitness_center;
    }
  }

  Color _getCategoryColor(HabitCategory category) {
    switch (category) {
      case HabitCategory.focus:
        return Colors.green;
      case HabitCategory.emotions:
        return Colors.red;
      case HabitCategory.communication:
        return Colors.blue;
      case HabitCategory.physical:
        return Colors.orange;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../../shared/services/notification_service.dart';

class DailyChecklistSettings {
  final String kidId;
  final TimeOfDay checklistTime;
  final bool notificationsEnabled;

  const DailyChecklistSettings({
    required this.kidId,
    required this.checklistTime,
    this.notificationsEnabled = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'kidId': kidId,
      'checklistTime': '${checklistTime.hour.toString().padLeft(2, '0')}:${checklistTime.minute.toString().padLeft(2, '0')}',
      'notificationsEnabled': notificationsEnabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory DailyChecklistSettings.fromMap(Map<String, dynamic> map) {
    final timeStr = map['checklistTime'] as String? ?? '09:00';
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    
    return DailyChecklistSettings(
      kidId: map['kidId'] ?? '',
      checklistTime: TimeOfDay(hour: hour, minute: minute),
      notificationsEnabled: map['notificationsEnabled'] ?? true,
    );
  }
}

class DailyChecklistSettingsNotifier extends StateNotifier<DailyChecklistSettings?> {
  DailyChecklistSettingsNotifier() : super(null);

  Future<void> loadSettings(String kidId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('dailyChecklistSettings')
          .doc(kidId)
          .get();
      
      if (doc.exists) {
        state = DailyChecklistSettings.fromMap(doc.data()!);
      } else {
        // Create default settings
        final defaultSettings = DailyChecklistSettings(
          kidId: kidId,
          checklistTime: const TimeOfDay(hour: 9, minute: 0),
        );
        state = defaultSettings;
        await saveSettings(defaultSettings);
      }
    } catch (e) {
      // Handle error
      print('Error loading checklist settings: $e');
    }
  }

  Future<void> saveSettings(DailyChecklistSettings settings) async {
    try {
      await FirebaseFirestore.instance
          .collection('dailyChecklistSettings')
          .doc(settings.kidId)
          .set(settings.toMap());
    } catch (e) {
      print('Error saving checklist settings: $e');
    }
  }

  Future<void> updateChecklistTime(TimeOfDay time) async {
    if (state == null) return;
    
    state = DailyChecklistSettings(
      kidId: state!.kidId,
      checklistTime: time,
      notificationsEnabled: state!.notificationsEnabled,
    );
    await saveSettings(state!);
    
    // Schedule notifications for both parent and kid
    if (state!.notificationsEnabled) {
      final notificationService = NotificationService();
      final now = DateTime.now();
      final scheduledTime = DateTime(
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      
      // Schedule for parent
      final parentDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(state!.kidId)
          .get();
      final parentId = parentDoc.data()?['parentId'];
      
      if (parentId != null) {
        await notificationService.scheduleNotification(
          userId: parentId,
          title: 'Daily Checklist Time! 📝',
          body: 'Time to help your child complete their daily habit checklist',
          scheduledTime: scheduledTime,
          data: {'type': 'daily_checklist_reminder'},
        );
      }
      
      // Schedule for kid
      await notificationService.scheduleNotification(
        userId: state!.kidId,
        title: 'Time for Daily Checklist! ✅',
        body: 'Time to complete your daily habit checklist with your parent',
        scheduledTime: scheduledTime,
        data: {'type': 'daily_checklist_reminder'},
      );
    }
  }

  Future<void> toggleNotifications() async {
    if (state == null) return;
    
    state = DailyChecklistSettings(
      kidId: state!.kidId,
      checklistTime: state!.checklistTime,
      notificationsEnabled: !state!.notificationsEnabled,
    );
    await saveSettings(state!);
  }
}

final dailyChecklistSettingsProvider = StateNotifierProvider.family<DailyChecklistSettingsNotifier, DailyChecklistSettings?, String>(
  (ref, kidId) => DailyChecklistSettingsNotifier()..loadSettings(kidId),
);

class DailyChecklistScreen extends ConsumerStatefulWidget {
  const DailyChecklistScreen({super.key});

  @override
  ConsumerState<DailyChecklistScreen> createState() => _DailyChecklistScreenState();
}

class _DailyChecklistScreenState extends ConsumerState<DailyChecklistScreen> {
  @override
  Widget build(BuildContext context) {
    final activeKidId = ref.watch(activeKidIdProvider);
    
    if (activeKidId == null) {
      return const Scaffold(
        body: Center(child: Text('No active kid selected.')),
      );
    }

    final settings = ref.watch(dailyChecklistSettingsProvider(activeKidId!));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Checklist Settings'),
      ),
      body: settings == null ? const Center(child: CircularProgressIndicator()) : Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Checklist Schedule',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Set a daily time when your child will go through their habit checklist.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            
            // Time picker
            Card(
              child: ListTile(
                leading: const Icon(Icons.schedule),
                title: const Text('Daily Checklist Time'),
                subtitle: Text(settings.checklistTime.format(context)),
                trailing: TextButton(
                  onPressed: () => _selectTime(context, settings),
                  child: const Text('Change'),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Notifications toggle
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications),
                title: const Text('Parent Notifications'),
                subtitle: const Text('Get notified when checklist is completed'),
                value: settings.notificationsEnabled,
                onChanged: (value) => _toggleNotifications(value, settings),
              ),
            ),
            
            const SizedBox(height: 24),
            
            const Text(
              'How it works:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              '• At the scheduled time, your child will receive a notification\n'
              '• They can check off completed habits from their daily list\n'
              '• You\'ll receive a notification when they complete their checklist\n'
              '• Habits are tracked for progress and streaks',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectTime(BuildContext context, DailyChecklistSettings settings) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: settings.checklistTime,
    );
    
    if (picked != null) {
      final notifier = ref.read(dailyChecklistSettingsProvider(settings.kidId).notifier);
      await notifier.updateChecklistTime(picked);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checklist time updated')),
        );
      }
    }
  }

  Future<void> _toggleNotifications(bool value, DailyChecklistSettings settings) async {
    final notifier = ref.read(dailyChecklistSettingsProvider(settings.kidId).notifier);
    await notifier.toggleNotifications();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(value ? 'Notifications enabled' : 'Notifications disabled')),
      );
    }
  }
}

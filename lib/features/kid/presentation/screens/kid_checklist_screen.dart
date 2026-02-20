import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../habit/domain/models/habit_model.dart';
import '../../../habit/data/habit_library.dart';
import '../../../../shared/services/notification_service.dart';

class DailyChecklistItem {
  final String habitId;
  final String title;
  final String description;
  final String icon;
  bool isCompleted;
  final DateTime date;

  DailyChecklistItem({
    required this.habitId,
    required this.title,
    required this.description,
    required this.icon,
    this.isCompleted = false,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'habitId': habitId,
      'title': title,
      'description': description,
      'icon': icon,
      'isCompleted': isCompleted,
      'date': Timestamp.fromDate(date),
      'completedAt': isCompleted ? FieldValue.serverTimestamp() : null,
    };
  }

  factory DailyChecklistItem.fromMap(Map<String, dynamic> map) {
    return DailyChecklistItem(
      habitId: map['habitId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      icon: map['icon'] ?? '📚',
      isCompleted: map['isCompleted'] ?? false,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class DailyChecklistNotifier extends StateNotifier<List<DailyChecklistItem>> {
  DailyChecklistNotifier() : super([]);
  late String kidId;
  final String todayKey = DateTime.now().toIso8601String().split('T')[0];

  Future<void> loadTodayChecklist(String userId) async {
    kidId = userId;
    try {
      // Get user's active habits
      final habitsDoc = await FirebaseFirestore.instance
          .collection('userHabits')
          .doc(kidId)
          .get();
      
      if (!habitsDoc.exists) {
        state = [];
        return;
      }

      final habitIds = List<String>.from(habitsDoc.data()?['habitIds'] ?? []);
      final habits = habitIds
          .map((id) => HabitLibrary.habits.firstWhere((h) => h.id == id))
          .where((h) => h != null)
          .cast<HabitModel>();

      // Get today's checklist progress
      final checklistDoc = await FirebaseFirestore.instance
          .collection('dailyChecklists')
          .doc(kidId)
          .collection('dates')
          .doc(todayKey)
          .get();

      final completedIds = <String>{};
      if (checklistDoc.exists) {
        final items = List<Map<String, dynamic>>.from(checklistDoc.data()?['items'] ?? []);
        completedIds.addAll(
          items.where((item) => item['isCompleted'] == true)
                .map((item) => item['habitId'] as String)
        );
      }

      // Create checklist items
      final checklistItems = habits.map((habit) => DailyChecklistItem(
        habitId: habit.id,
        title: habit.title,
        description: habit.description,
        icon: habit.icon,
        isCompleted: completedIds.contains(habit.id),
        date: DateTime.now(),
      )).toList();

      state = checklistItems;
    } catch (e) {
      print('Error loading checklist: $e');
      state = [];
    }
  }

  Future<void> toggleItem(String habitId) async {
    try {
      final updatedItems = state.map((item) {
        if (item.habitId == habitId) {
          return DailyChecklistItem(
            habitId: item.habitId,
            title: item.title,
            description: item.description,
            icon: item.icon,
            isCompleted: !item.isCompleted,
            date: item.date,
          );
        }
        return item;
      }).toList();

      state = updatedItems;

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('dailyChecklists')
          .doc(kidId)
          .collection('dates')
          .doc(todayKey)
          .set({
        'items': updatedItems.map((item) => item.toMap()).toList(),
        'date': Timestamp.fromDate(DateTime.now()),
        'completedAt': updatedItems.every((item) => item.isCompleted) 
            ? FieldValue.serverTimestamp() 
            : null,
      }, SetOptions(merge: true));

      // Send notification to parent if all completed
      if (updatedItems.every((item) => item.isCompleted)) {
        await _notifyParent();
      }
    } catch (e) {
      print('Error toggling checklist item: $e');
    }
  }

  Future<void> _notifyParent() async {
    try {
      // Get parent ID
      final kidDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(kidId)
          .get();
      
      final parentId = kidDoc.data()?['parentId'];
      if (parentId == null) return;

      // Send push notification to parent's phone
      final notificationService = NotificationService();
      await notificationService.sendPushNotification(
        userId: parentId,
        title: 'Checklist Complete! 🎉',
        body: 'Your child has completed today\'s habit checklist. Great job!',
        data: {
          'type': 'checklist_complete',
          'kidId': kidId,
        },
      );

      // Also create in-app notification record
      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
        'userId': parentId,
        'title': 'Checklist Complete!',
        'body': 'Your child has completed today\'s habit checklist. Great job!',
        'type': 'checklist_complete',
        'kidId': kidId,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      print('Error notifying parent: $e');
    }
  }

  int get completedCount => state.where((item) => item.isCompleted).length;
  int get totalCount => state.length;
  bool get isAllCompleted => state.isNotEmpty && state.every((item) => item.isCompleted);
}

final dailyChecklistProvider = StateNotifierProvider.family<DailyChecklistNotifier, List<DailyChecklistItem>, String>(
  (ref, kidId) => DailyChecklistNotifier()..loadTodayChecklist(kidId),
);

class KidChecklistScreen extends ConsumerStatefulWidget {
  const KidChecklistScreen({super.key});

  @override
  ConsumerState<KidChecklistScreen> createState() => _KidChecklistScreenState();
}

class _KidChecklistScreenState extends ConsumerState<KidChecklistScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return const Scaffold(body: Center(child: Text('Not authenticated')));

    final checklist = ref.watch(dailyChecklistProvider(auth.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Checklist'),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final checklist = ref.watch(dailyChecklistProvider(auth.uid));
              final completedCount = checklist.where((item) => item.isCompleted).length;
              final totalCount = checklist.length;
              
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '$completedCount/$totalCount',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: completedCount == totalCount ? Colors.green : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: checklist.isEmpty ? const Center(
        child: CircularProgressIndicator(),
      ) : Column(
        children: [
          if (checklist.every((item) => item.isCompleted))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.celebration, color: Colors.green.shade600),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All Done! 🎉',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800,
                          ),
                        ),
                        Text(
                          'Great job completing your checklist today!',
                          style: TextStyle(color: Colors.green.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          
          Expanded(
            child: checklist.isEmpty ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No habits for today',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ask your parent to add some habits!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ) : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: checklist.length,
              itemBuilder: (context, index) {
                final item = checklist[index];
                return _ChecklistItem(
                  item: item,
                  onToggle: () => _toggleItem(item.habitId),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleItem(String habitId) async {
    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return;
    
    final notifier = ref.read(dailyChecklistProvider(auth.uid).notifier);
    await notifier.toggleItem(habitId);
  }
}

class _ChecklistItem extends StatelessWidget {
  final DailyChecklistItem item;
  final VoidCallback onToggle;

  const _ChecklistItem({
    required this.item,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Text(
          item.icon,
          style: const TextStyle(fontSize: 24),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            decoration: item.isCompleted ? TextDecoration.lineThrough : null,
            color: item.isCompleted ? Colors.grey : null,
          ),
        ),
        subtitle: Text(
          item.description,
          style: TextStyle(
            color: item.isCompleted ? Colors.grey : null,
          ),
        ),
        trailing: Checkbox(
          value: item.isCompleted,
          onChanged: (value) => onToggle(),
        ),
        onTap: onToggle,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../habit/domain/models/habit_model.dart';
import '../../../habit/domain/models/completion_model.dart';
import '../../../habit/data/habit_library.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

class KidDailyScreen extends ConsumerWidget {
  const KidDailyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.whenOrNull(authenticated: (user) => user);
    final userHabitsAsync = ref.watch(userHabitsProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'My Habits',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.calendar_today_rounded, size: 20, color: Color(0xFF6B7280)),
            ),
            onPressed: () => _showDatePicker(context),
          ),
        ],
      ),
      body: userHabitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
        data: (userHabits) {
          if (userHabits.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: const Icon(
                      Icons.child_care_rounded,
                      size: 60,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'No habits yet',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ask a parent to select habits from the library',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              _buildDateHeader(),
              _buildHeatmapSection(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: userHabits.length,
                  itemBuilder: (context, index) {
                    final userHabit = userHabits[index];
                    return _HabitCard(userHabit: userHabit, selectedDate: selectedDate);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateHeader() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Consumer(
        builder: (context, ref, child) {
          final selectedDate = ref.watch(selectedDateProvider);
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () {
                  final newDate = selectedDate.subtract(const Duration(days: 1));
                  ref.read(selectedDateProvider.notifier).state = newDate;
                },
                icon: const Icon(Icons.chevron_left, color: Color(0xFF6B7280)),
              ),
              Column(
                children: [
                  Text(
                    _formatDate(selectedDate),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  Text(
                    _formatDay(selectedDate),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () {
                  final newDate = selectedDate.add(const Duration(days: 1));
                  ref.read(selectedDateProvider.notifier).state = newDate;
                },
                icon: const Icon(Icons.chevron_right, color: Color(0xFF6B7280)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeatmapSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This Week',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(7, (i) {
                final day = DateTime.now().subtract(Duration(days: 6 - i));
                final completed = (i % 3 == 0);
                return Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: completed ? const Color(0xFF4CAF50) : const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: completed
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthName(date.month)}';
  }

  String _formatDay(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  void _showDatePicker(BuildContext context) {
    showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    ).then((selected) {
      if (selected != null) {
        // Update selected date
      }
    });
  }
}

class _HabitCard extends ConsumerStatefulWidget {
  final dynamic userHabit;
  final DateTime selectedDate;

  const _HabitCard({required this.userHabit, required this.selectedDate});

  @override
  ConsumerState<_HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends ConsumerState<_HabitCard> {
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _checkCompletionStatus();
  }

  void _checkCompletionStatus() async {
    final authState = ref.read(authProvider);
    final user = authState.whenOrNull(authenticated: (user) => user);
    if (user == null) return;

    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    final completionDoc = await FirebaseFirestore.instance
        .collection('completions')
        .where('userId', isEqualTo: user.id)
        .where('habitId', isEqualTo: widget.userHabit.habitId)
        .where('date', isEqualTo: dateStr)
        .get();

    setState(() {
      _isCompleted = completionDoc.docs.isNotEmpty;
    });
  }

  Future<void> _toggleCompletion() async {
    final authState = ref.read(authProvider);
    final user = authState.whenOrNull(authenticated: (user) => user);
    if (user == null) return;

    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    final completionRef = FirebaseFirestore.instance.collection('completions').doc();

    setState(() {
      _isCompleted = !_isCompleted;
    });

    if (_isCompleted) {
      // Add completion
      await completionRef.set({
        'id': completionRef.id,
        'userId': user.id,
        'habitId': widget.userHabit.habitId,
        'date': dateStr,
        'completedAt': Timestamp.now(),
      });
    } else {
      // Remove completion
      final existingCompletions = await FirebaseFirestore.instance
          .collection('completions')
          .where('userId', isEqualTo: user.id)
          .where('habitId', isEqualTo: widget.userHabit.habitId)
          .where('date', isEqualTo: dateStr)
          .get();

      for (final doc in existingCompletions.docs) {
        await doc.reference.delete();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _getCategoryColor().withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _getCategoryIcon(),
              size: 24,
              color: _getCategoryColor(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getHabitTitle(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getCategoryName(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _toggleCompletion,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _isCompleted ? const Color(0xFF4CAF50) : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(24),
              ),
              child: _isCompleted
                  ? const Icon(Icons.check, size: 24, color: Colors.white)
                  : const Icon(Icons.add, size: 24, color: Color(0xFF6B7280)),
            ),
          ),
        ],
      ),
    );
  }

  String _getHabitTitle() {
    // Get habit title from habit library
    final habit = HabitLibrary.habits.firstWhere(
      (h) => h.id == widget.userHabit.habitId,
      orElse: () => HabitModel(
        id: widget.userHabit.habitId,
        title: 'Habit',
        description: '',
        category: HabitCategory.focus,
        ageRange: '',
        isPositive: true,
        icon: '📚',
      ),
    );
    return habit.title;
  }

  IconData _getCategoryIcon() {
    // Return icon based on habit category
    return Icons.star_rounded;
  }

  Color _getCategoryColor() {
    // Return color based on habit category
    return const Color(0xFF4CAF50);
  }

  String _getCategoryName() {
    // Return category name
    return 'Daily';
  }
}

import '../domain/models/user_habit_model.dart';

class SampleUserHabits {
  static List<UserHabitModel> getSampleHabits() {
    return [
      UserHabitModel(
        id: 'user-habit-1',
        userId: 'current-user-id',
        habitId: 'habit-1', // Morning meditation
        isActive: true,
        createdAt: DateTime.now().subtract(Duration(days: 7)),
      ),
      UserHabitModel(
        id: 'user-habit-2',
        userId: 'current-user-id',
        habitId: 'habit-5', // Gratitude journal
        isActive: true,
        createdAt: DateTime.now().subtract(Duration(days: 5)),
      ),
      UserHabitModel(
        id: 'user-habit-3',
        userId: 'current-user-id',
        habitId: 'habit-9', // Exercise
        isActive: true,
        createdAt: DateTime.now().subtract(Duration(days: 3)),
      ),
    ];
  }
}

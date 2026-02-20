import '../domain/models/habit_model.dart';

class HabitLibrary {
  static const List<HabitModel> habits = [
    // Focus Habits
    HabitModel(
      id: 'focus_1',
      title: 'Read for 20 minutes',
      description: 'Read any book for at least 20 minutes to improve focus and vocabulary',
      category: HabitCategory.focus,
      ageRange: '8-16',
      isPositive: true,
      icon: '📚',
    ),
    HabitModel(
      id: 'focus_2',
      title: 'Homework before screen time',
      description: 'Complete all homework before using any screens or devices',
      category: HabitCategory.focus,
      ageRange: '8-16',
      isPositive: true,
      icon: '📝',
    ),
    HabitModel(
      id: 'focus_3',
      title: 'Practice instrument for 15 min',
      description: 'Practice musical instrument or creative activity for 15 minutes',
      category: HabitCategory.focus,
      ageRange: '8-16',
      isPositive: true,
      icon: '🎵',
    ),
    HabitModel(
      id: 'focus_4',
      title: 'Complete one chore without being asked',
      description: 'Do a household chore without anyone reminding you',
      category: HabitCategory.focus,
      ageRange: '8-16',
      isPositive: true,
      icon: '🧹',
    ),
    HabitModel(
      id: 'focus_5',
      title: 'No phone during meals',
      description: 'Keep phone away during breakfast, lunch, and dinner',
      category: HabitCategory.focus,
      ageRange: '10-16',
      isPositive: true,
      icon: '📵',
    ),

    // Emotions Habits
    HabitModel(
      id: 'emotions_1',
      title: 'Deep breathing when upset',
      description: 'Take 5 deep breaths when feeling angry or frustrated',
      category: HabitCategory.emotions,
      ageRange: '8-16',
      isPositive: true,
      icon: '🧘',
    ),
    HabitModel(
      id: 'emotions_2',
      title: 'Gratitude journal',
      description: 'Write down 3 things you\'re grateful for today',
      category: HabitCategory.emotions,
      ageRange: '8-16',
      isPositive: true,
      icon: '🙏',
    ),
    HabitModel(
      id: 'emotions_3',
      title: 'Name your feelings',
      description: 'Say "I feel [emotion]" when experiencing strong feelings',
      category: HabitCategory.emotions,
      ageRange: '8-16',
      isPositive: true,
      icon: '💭',
    ),
    HabitModel(
      id: 'emotions_4',
      title: 'Reduce yelling',
      description: 'Use normal voice instead of yelling when frustrated',
      category: HabitCategory.emotions,
      ageRange: '8-16',
      isPositive: false,
      icon: '🗣️',
    ),
    HabitModel(
      id: 'emotions_5',
      title: 'Positive self-talk',
      description: 'Say one encouraging thing to yourself in the mirror',
      category: HabitCategory.emotions,
      ageRange: '10-16',
      isPositive: true,
      icon: '💪',
    ),

    // Communication Habits
    HabitModel(
      id: 'communication_1',
      title: 'Ask one question at dinner',
      description: 'Ask a family member about their day during dinner',
      category: HabitCategory.communication,
      ageRange: '8-16',
      isPositive: true,
      icon: '❓',
    ),
    HabitModel(
      id: 'communication_2',
      title: 'Say thank you',
      description: 'Say thank you to someone who helps you today',
      category: HabitCategory.communication,
      ageRange: '8-16',
      isPositive: true,
      icon: '🙏',
    ),
    HabitModel(
      id: 'communication_3',
      title: 'Make eye contact when speaking',
      description: 'Look people in the eyes when having conversations',
      category: HabitCategory.communication,
      ageRange: '8-16',
      isPositive: true,
      icon: '👁️',
    ),
    HabitModel(
      id: 'communication_4',
      title: 'Reduce mumbling',
      description: 'Speak clearly and loudly enough for others to hear',
      category: HabitCategory.communication,
      ageRange: '8-16',
      isPositive: false,
      icon: '🗣️',
    ),
    HabitModel(
      id: 'communication_5',
      title: 'Share one thing from your day',
      description: 'Tell family something interesting that happened today',
      category: HabitCategory.communication,
      ageRange: '8-16',
      isPositive: true,
      icon: '💬',
    ),

    // Physical Habits
    HabitModel(
      id: 'physical_1',
      title: 'Drink 6 glasses of water',
      description: 'Drink at least 6 glasses of water throughout the day',
      category: HabitCategory.physical,
      ageRange: '8-16',
      isPositive: true,
      icon: '💧',
    ),
    HabitModel(
      id: 'physical_2',
      title: '10-minute exercise',
      description: 'Do 10 minutes of physical activity (jumping jacks, dancing, etc.)',
      category: HabitCategory.physical,
      ageRange: '8-16',
      isPositive: true,
      icon: '🏃',
    ),
    HabitModel(
      id: 'physical_3',
      title: 'Brush teeth twice',
      description: 'Brush teeth in morning and before bed',
      category: HabitCategory.physical,
      ageRange: '8-16',
      isPositive: true,
      icon: '🪥',
    ),
    HabitModel(
      id: 'physical_4',
      title: 'Get 8+ hours of sleep',
      description: 'Be in bed with lights out for at least 8 hours',
      category: HabitCategory.physical,
      ageRange: '8-16',
      isPositive: true,
      icon: '😴',
    ),
    HabitModel(
      id: 'physical_5',
      title: 'Eat 2 servings of vegetables',
      description: 'Eat at least 2 servings of vegetables with meals',
      category: HabitCategory.physical,
      ageRange: '8-16',
      isPositive: true,
      icon: '🥦',
    ),
  ];

  static List<HabitModel> getHabitsByCategory(HabitCategory category) {
    return habits.where((habit) => habit.category == category).toList();
  }

  static HabitModel? getHabitById(String id) {
    try {
      return habits.firstWhere((habit) => habit.id == id);
    } catch (e) {
      return null;
    }
  }

  static List<HabitModel> getHabitsForAge(int age) {
    return habits.where((habit) {
      final ageRange = habit.ageRange.split('-');
      final minAge = int.parse(ageRange[0]);
      final maxAge = int.parse(ageRange[1]);
      return age >= minAge && age <= maxAge;
    }).toList();
  }
}

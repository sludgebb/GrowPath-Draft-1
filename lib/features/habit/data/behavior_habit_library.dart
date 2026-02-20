import '../domain/models/habit_model.dart';

class BehaviorHabitLibrary {
  static const List<Habit> habits = [
    // Emotional Regulation
    Habit(
      id: 'emotion_checkin',
      title: 'Emotion Check-in',
      description: 'Name and acknowledge how I\'m feeling right now',
      category: HabitCategory.emotions,
      icon: 'sentiment_satisfied',
      color: 0xFF6366F1,
      isPositive: true,
    ),
    Habit(
      id: 'deep_breathing',
      title: 'Deep Breathing',
      description: 'Take 5 slow, deep breaths when feeling overwhelmed',
      category: HabitCategory.emotions,
      icon: 'air',
      color: 0xFF6366F1,
      isPositive: true,
    ),
    Habit(
      id: 'express_gratitude',
      title: 'Express Gratitude',
      description: 'Share one thing I\'m thankful for today',
      category: HabitCategory.emotions,
      icon: 'favorite',
      color: 0xFF6366F1,
      isPositive: true,
    ),
    
    // Focus & Attention
    Habit(
      id: 'single_task_focus',
      title: 'Single Task Focus',
      description: 'Work on one thing without distractions for 15 minutes',
      category: HabitCategory.focus,
      icon: 'center_focus_strong',
      color: 0xFF10B981,
      isPositive: true,
    ),
    Habit(
      id: 'mindful_transition',
      title: 'Mindful Transition',
      description: 'Take 3 breaths before switching activities',
      category: HabitCategory.focus,
      icon: 'swap_horiz',
      color: 0xFF10B981,
      isPositive: true,
    ),
    Habit(
      id: 'complete_the_cycle',
      title: 'Complete the Cycle',
      description: 'Finish what I start before moving to the next thing',
      category: HabitCategory.focus,
      icon: 'task_alt',
      color: 0xFF10B981,
      isPositive: true,
    ),
    
    // Communication
    Habit(
      id: 'eye_contact',
      title: 'Eye Contact',
      description: 'Make eye contact when someone is speaking to me',
      category: HabitCategory.communication,
      icon: 'visibility',
      color: 0xFFF59E0B,
      isPositive: true,
    ),
    Habit(
      id: 'active_listening',
      title: 'Active Listening',
      description: 'Repeat back what I heard to show I understand',
      category: HabitCategory.communication,
      icon: 'hearing',
      color: 0xFFF59E0B,
      isPositive: true,
    ),
    Habit(
      id: 'use_my_words',
      title: 'Use My Words',
      description: 'Say what I need or feel instead of acting out',
      category: HabitCategory.communication,
      icon: 'record_voice_over',
      color: 0xFFF59E0B,
      isPositive: true,
    ),
    Habit(
      id: 'ask_questions',
      title: 'Ask Questions',
      description: 'Ask for help or clarification when I don\'t understand',
      category: HabitCategory.communication,
      icon: 'help',
      color: 0xFFF59E0B,
      isPositive: true,
    ),
    
    // Physical Regulation
    Habit(
      id: 'movement_break',
      title: 'Movement Break',
      description: 'Get up and move my body for 5 minutes',
      category: HabitCategory.physical,
      icon: 'directions_run',
      color: 0xFFEF4444,
      isPositive: true,
    ),
    Habit(
      id: 'hydration_check',
      title: 'Hydration Check',
      description: 'Drink a glass of water when I feel irritable',
      category: HabitCategory.physical,
      icon: 'local_drink',
      color: 0xFFEF4444,
      isPositive: true,
    ),
    Habit(
      id: 'healthy_snack',
      title: 'Healthy Snack',
      description: 'Choose a nutritious snack when I\'m hungry',
      category: HabitCategory.physical,
      icon: 'restaurant',
      color: 0xFFEF4444,
      isPositive: true,
    ),
    Habit(
      id: 'stretch_break',
      title: 'Stretch Break',
      description: 'Stretch my body when I\'ve been sitting too long',
      category: HabitCategory.physical,
      icon: 'self_improvement',
      color: 0xFFEF4444,
      isPositive: true,
    ),
    
    // Social Skills
    Habit(
      id: 'share_attention',
      title: 'Share Attention',
      description: 'Let others have a turn talking or leading',
      category: HabitCategory.communication,
      icon: 'groups',
      color: 0xFF8B5CF6,
      isPositive: true,
    ),
    Habit(
      id: 'give_compliment',
      title: 'Give a Compliment',
      description: 'Say something nice about someone today',
      category: HabitCategory.communication,
      icon: 'thumb_up',
      color: 0xFF8B5CF6,
      isPositive: true,
    ),
    Habit(
      id: 'respect_boundaries',
      title: 'Respect Boundaries',
      description: 'Ask before touching or borrowing others\' things',
      category: HabitCategory.communication,
      icon: 'pan_tool',
      color: 0xFF8B5CF6,
      isPositive: true,
    ),
    
    // Responsibility
    Habit(
      id: 'clean_up_space',
      title: 'Clean Up My Space',
      description: 'Put away my things when I\'m done using them',
      category: HabitCategory.focus,
      icon: 'cleaning_services',
      color: 0xFF059669,
      isPositive: true,
    ),
    Habit(
      id: 'prepare_ahead',
      title: 'Prepare Ahead',
      description: 'Get my things ready for the next activity',
      category: HabitCategory.focus,
      icon: 'backpack',
      color: 0xFF059669,
      isPositive: true,
    ),
    Habit(
      id: 'follow_instructions',
      title: 'Follow Instructions',
      description: 'Do what I\'m asked the first time',
      category: HabitCategory.focus,
      icon: 'playlist_add_check',
      color: 0xFF059669,
      isPositive: true,
    ),
    
    // Self-Advocacy
    Habit(
      id: 'speak_up',
      title: 'Speak Up for Myself',
      description: 'Say when something doesn\'t feel right to me',
      category: HabitCategory.emotions,
      icon: 'campaign',
      color: 0xFFDC2626,
      isPositive: true,
    ),
    Habit(
      id: 'take_space',
      title: 'Take Space When Needed',
      description: 'Go to a quiet place when I feel overwhelmed',
      category: HabitCategory.emotions,
      icon: 'beach_access',
      color: 0xFFDC2626,
      isPositive: true,
    ),
    Habit(
      id: 'ask_for_break',
      title: 'Ask for a Break',
      description: 'Request a break when I need to recharge',
      category: HabitCategory.emotions,
      icon: 'pause_circle',
      color: 0xFFDC2626,
      isPositive: true,
    ),
  ];

  static List<Habit> getByCategory(HabitCategory category) {
    return habits.where((habit) => habit.category == category).toList();
  }

  static Habit? findById(String id) {
    try {
      return habits.firstWhere((habit) => habit.id == id);
    } catch (e) {
      return null;
    }
  }

  static List<Habit> getRecommendedHabits() {
    // Core behavioral habits that help with regulation
    return [
      findById('emotion_checkin')!,
      findById('deep_breathing')!,
      findById('single_task_focus')!,
      findById('use_my_words')!,
      findById('movement_break')!,
    ];
  }
}

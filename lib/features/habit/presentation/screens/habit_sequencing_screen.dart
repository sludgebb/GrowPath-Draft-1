import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../habit/domain/models/habit_model.dart';
import '../../../habit/data/habit_library.dart';

class HabitRecommendation {
  final HabitModel habit;
  final String reason;
  final int priority;

  const HabitRecommendation({
    required this.habit,
    required this.reason,
    required this.priority,
  });
}

class HabitSequencingService {
  static List<HabitRecommendation> getRecommendations({
    required int age,
    required List<String> interests,
    required List<String> currentHabitIds,
    required List<String> completedHabitIds,
  }) {
    final recommendations = <HabitRecommendation>[];
    
    // Rule-based recommendations based on age and interests
    for (final habit in HabitLibrary.habits) {
      // Skip if already active or completed
      if (currentHabitIds.contains(habit.id) || completedHabitIds.contains(habit.id)) {
        continue;
      }

      // Age appropriateness check
      if (!_isAgeAppropriate(habit, age)) {
        continue;
      }

      // Interest matching
      final interestMatch = _calculateInterestMatch(habit, interests);
      if (interestMatch == 0) continue;

      // Priority based on age and difficulty
      final priority = _calculatePriority(habit, age, interestMatch);
      final reason = _generateReason(habit, age, interests);

      recommendations.add(HabitRecommendation(
        habit: habit,
        reason: reason,
        priority: priority,
      ));
    }

    // Sort by priority (higher first) and limit to 5
    recommendations.sort((a, b) => b.priority.compareTo(a.priority));
    return recommendations.take(5).toList();
  }

  static bool _isAgeAppropriate(HabitModel habit, int age) {
    if (habit.ageRange == null) return true;
    
    final rangeStr = habit.ageRange!;
    final parts = rangeStr.split('-');
    final minAge = int.tryParse(parts[0]) ?? 8;
    final maxAge = int.tryParse(parts[1]) ?? 16;
    
    return age >= minAge && age <= maxAge;
  }

  static int _calculateInterestMatch(HabitModel habit, List<String> interests) {
    if (interests.isEmpty) return 1; // Default match if no interests specified
    
    // Use category and title for matching since tags field doesn't exist
    final habitText = '${habit.category.name} ${habit.title}'.toLowerCase();
    int matchScore = 0;
    
    for (final interest in interests) {
      if (habitText.contains(interest.toLowerCase())) {
        matchScore += 2;
      }
    }
    
    return matchScore > 0 ? matchScore : 1;
  }

  static int _calculatePriority(HabitModel habit, int age, int interestMatch) {
    int priority = 0;
    
    // Base priority from age appropriateness
    if (_isAgeAppropriate(habit, age)) {
      priority += 10;
    }
    
    // Interest match bonus
    priority += interestMatch * 2;
    
    // Category-specific bonuses
    switch (habit.category) {
      case HabitCategory.focus:
        priority += age >= 10 ? 3 : 2;
        break;
      case HabitCategory.emotions:
        priority += age <= 12 ? 4 : 2;
        break;
      case HabitCategory.communication:
        priority += age >= 11 ? 3 : 1;
        break;
      case HabitCategory.physical:
        priority += 5; // Always beneficial
        break;
    }
    
    return priority;
  }

  static String _generateReason(HabitModel habit, int age, List<String> interests) {
    final ageGroup = age <= 11 ? 'kids your age' : 'teens';
    
    if (interests.isNotEmpty) {
      final habitText = '${habit.category.name} ${habit.title}'.toLowerCase();
      final matchingInterests = interests.where((interest) {
        return habitText.contains(interest.toLowerCase());
      }).toList();
      
      if (matchingInterests.isNotEmpty) {
        return 'Great for ${matchingInterests.join(', ')} and popular with $ageGroup';
      }
    }
    
    switch (habit.category) {
      case HabitCategory.focus:
        return age <= 11 
            ? 'Helps build concentration for schoolwork' 
            : 'Improves focus for homework and studying';
      case HabitCategory.emotions:
        return 'Supports emotional awareness and self-regulation';
      case HabitCategory.communication:
        return 'Builds confidence in expressing yourself';
      case HabitCategory.physical:
        return 'Establishes healthy routines for life';
    }
    
    return 'Popular choice for building positive habits';
  }
}

class HabitSequencingScreen extends ConsumerStatefulWidget {
  const HabitSequencingScreen({super.key});

  @override
  ConsumerState<HabitSequencingScreen> createState() => _HabitSequencingScreenState();
}

class _HabitSequencingScreenState extends ConsumerState<HabitSequencingScreen> {
  List<String> _selectedInterests = [];
  List<HabitRecommendation> _recommendations = [];
  bool _isLoading = false;

  final List<String> _availableInterests = [
    'sports',
    'music',
    'art',
    'reading',
    'science',
    'games',
    'nature',
    'technology',
    'cooking',
    'animals',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Recommendations'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Interest selection
            Text(
              'What are you interested in?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableInterests.map((interest) => FilterChip(
                label: Text(interest),
                selected: _selectedInterests.contains(interest),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedInterests.add(interest);
                    } else {
                      _selectedInterests.remove(interest);
                    }
                  });
                },
              )).toList(),
            ),
            
            const SizedBox(height: 24),
            
            // Generate recommendations button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedInterests.isEmpty ? null : _generateRecommendations,
                child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Get Recommendations'),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Recommendations
            Expanded(
              child: _recommendations.isEmpty
                  ? const Center(child: Text('Select interests to get personalized recommendations'))
                  : ListView.builder(
                      itemCount: _recommendations.length,
                      itemBuilder: (context, index) {
                        final recommendation = _recommendations[index];
                        return _RecommendationCard(
                          recommendation: recommendation,
                          onSelect: () {
                            // Navigate to habit selection with this habit pre-selected
                            Navigator.of(context).pop(recommendation.habit.id);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateRecommendations() async {
    setState(() => _isLoading = true);
    
    // Simulate API call delay
    await Future.delayed(const Duration(seconds: 1));
    
    // Get user data (simplified for demo)
    final age = 11; // Would come from user profile
    final currentHabitIds = <String>[]; // Would come from user habits
    final completedHabitIds = <String>[]; // Would come from completed habits
    
    final recommendations = HabitSequencingService.getRecommendations(
      age: age,
      interests: _selectedInterests,
      currentHabitIds: currentHabitIds,
      completedHabitIds: completedHabitIds,
    );
    
    setState(() {
      _recommendations = recommendations;
      _isLoading = false;
    });
  }
}

class _RecommendationCard extends StatelessWidget {
  final HabitRecommendation recommendation;
  final VoidCallback onSelect;

  const _RecommendationCard({
    required this.recommendation,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    recommendation.habit.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getPriorityColor(recommendation.priority),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Match',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              recommendation.habit.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    recommendation.reason,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onSelect,
                child: const Text('Select This Habit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(int priority) {
    if (priority >= 20) return Colors.green;
    if (priority >= 15) return Colors.orange;
    return Colors.blue;
  }
}

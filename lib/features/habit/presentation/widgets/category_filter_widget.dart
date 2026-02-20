import 'package:flutter/material.dart';
import '../../domain/models/habit_model.dart';

class CategoryFilterWidget extends StatelessWidget {
  final HabitCategory? selectedCategory;
  final Function(HabitCategory?) onCategorySelected;

  const CategoryFilterWidget({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildCategoryChip(
            context: context,
            label: 'All',
            icon: Icons.apps,
            isSelected: selectedCategory == null,
            onTap: () => onCategorySelected(null),
          ),
          const SizedBox(width: 8),
          ...HabitCategory.values.map((category) {
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: _buildCategoryChip(
                context: context,
                label: _getCategoryName(category),
                icon: _getCategoryIcon(category),
                isSelected: selectedCategory == category,
                onTap: () => onCategorySelected(category),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (_) => onTap(),
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
      checkmarkColor: Theme.of(context).colorScheme.primary,
    );
  }

  String _getCategoryName(HabitCategory category) {
    switch (category) {
      case HabitCategory.focus:
        return 'Focus';
      case HabitCategory.emotions:
        return 'Emotions';
      case HabitCategory.communication:
        return 'Communication';
      case HabitCategory.physical:
        return 'Physical';
    }
  }

  IconData _getCategoryIcon(HabitCategory category) {
    switch (category) {
      case HabitCategory.focus:
        return Icons.center_focus_strong;
      case HabitCategory.emotions:
        return Icons.sentiment_satisfied;
      case HabitCategory.communication:
        return Icons.chat;
      case HabitCategory.physical:
        return Icons.fitness_center;
    }
  }
}

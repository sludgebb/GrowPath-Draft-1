import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/models/user_model.dart';
import '../../domain/models/habit_model.dart';
import '../../data/habit_library.dart';
import '../widgets/habit_card_widget.dart';
import '../widgets/category_filter_widget.dart';
import '../providers/habit_provider.dart';
import '../../../../shared/providers/tracked_user_provider.dart';

class HabitSelectionScreen extends ConsumerStatefulWidget {
  const HabitSelectionScreen({super.key});

  @override
  ConsumerState<HabitSelectionScreen> createState() => _HabitSelectionScreenState();
}

class _HabitSelectionScreenState extends ConsumerState<HabitSelectionScreen> {
  final Set<String> _selectedHabitIds = <String>{};
  HabitCategory? _selectedCategory;
  final int _maxHabits = 3;

  List<HabitModel> get _filteredHabits {
    final authState = ref.read(authProvider);
    final user = authState.whenOrNull(
      authenticated: (user) => user,
    );
    
    var habits = _selectedCategory != null
        ? HabitLibrary.getHabitsByCategory(_selectedCategory!)
        : HabitLibrary.habits;
    
    // Filter by age if user age is available
    if (user?.age != null) {
      habits = HabitLibrary.getHabitsForAge(user!.age!).where(
        (habit) => _selectedCategory == null || habit.category == _selectedCategory,
      ).toList();
    }
    
    return habits;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Habits'),
        leading: IconButton(
          icon: const Icon(Icons.home_rounded),
          onPressed: () {
            final authState = ref.read(authProvider);
            final user = authState.whenOrNull(authenticated: (user) => user);
            if (user?.role == UserRole.parent) {
              GoRouter.of(context).go('/parent');
            } else {
              GoRouter.of(context).go('/kid');
            }
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth > 600;
          final crossAxisCount = isTablet ? 3 : 2;
          final childAspectRatio = isTablet ? 1.2 : 1.0;
          
          return Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select $_maxHabits Habits to Start',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: isTablet ? 28 : 24,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose habits that will help you grow. You can always change these later!',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: isTablet ? 16 : 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CategoryFilterWidget(
                      selectedCategory: _selectedCategory,
                      onCategorySelected: (category) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                    ),
                  ],
                ),
              ),
              
              // Progress indicator
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
                child: LinearProgressIndicator(
                  value: _selectedHabitIds.length / _maxHabits,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _selectedHabitIds.length >= _maxHabits
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.secondary,
                  ),
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Selection counter
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
                child: Row(
                  children: [
                    Text(
                      '${_selectedHabitIds.length}/$_maxHabits selected',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: isTablet ? 14 : 12,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedHabitIds.length >= _maxHabits)
                      Text(
                        'Ready to continue!',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w500,
                          fontSize: isTablet ? 14 : 12,
                        ),
                      ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Habits list
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.symmetric(horizontal: isTablet ? 24.0 : 16.0),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: childAspectRatio,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _filteredHabits.length,
                  itemBuilder: (context, index) {
                    final habit = _filteredHabits[index];
                    final isSelected = _selectedHabitIds.contains(habit.id);
                    
                    return HabitCardWidget(
                      habit: habit,
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedHabitIds.remove(habit.id);
                          } else if (_selectedHabitIds.length < _maxHabits) {
                            _selectedHabitIds.add(habit.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              
              // Continue button
              Container(
                padding: EdgeInsets.all(isTablet ? 24.0 : 16.0),
                child: SizedBox(
                  width: double.infinity,
                  height: isTablet ? 60 : 50,
                  child: ElevatedButton.icon(
                    onPressed: _selectedHabitIds.length >= _maxHabits
                        ? () async {
                            final authState = ref.read(authProvider);
                            final user = authState.whenOrNull(authenticated: (user) => user);
                            
                            if (user == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please log in first.')),
                              );
                              return;
                            }
                            
                            String userId;
                            if (user.role == UserRole.parent) {
                              final activeKidId = ref.read(activeKidIdProvider);
                              if (activeKidId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please select a child first.')),
                                );
                                return;
                              }
                              userId = activeKidId;
                            } else {
                              userId = user.id;
                            }
                            
                            final repo = ref.read(habitRepositoryProvider);
                            final result = await repo.createUserHabits(userId, _selectedHabitIds.toList());
                            result.fold(
                              (error) => ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to save habits: $error')),
                              ),
                              (_) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Habits saved! 🎉')),
                                );
                                ref.invalidate(userHabitsProvider);
                                
                                // Navigate to home
                                if (user.role == UserRole.parent) {
                                  GoRouter.of(context).go('/parent');
                                } else {
                                  GoRouter.of(context).go('/kid');
                                }
                              },
                            );
                          }
                        : null,
                    icon: const Icon(Icons.home_rounded),
                    label: Text(
                      _selectedHabitIds.length >= _maxHabits
                          ? 'Continue to Dashboard'
                          : 'Select $_maxHabits habits to continue',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedHabitIds.length >= _maxHabits
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

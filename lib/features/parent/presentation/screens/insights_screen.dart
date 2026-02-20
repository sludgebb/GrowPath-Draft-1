import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../habit/domain/models/habit_model.dart';
import '../../../habit/data/habit_library.dart';
import '../widgets/analytics_card.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        title: const Text('Insights'),
      ),
      body: userHabitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Failed to load insights.')),
        data: (userHabits) {
          if (userHabits.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.insights, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No habits yet. Select habits from the library.'),
                ],
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final crossAxisCount = isWide ? 2 : 1;

              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'This Week',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: isWide ? 1.6 : 1.15,
                      ),
                      delegate: SliverChildListDelegate(
                        const [
                          WeeklyTrendCard(),
                          TopHabitsCard(),
                          MissedDaysCard(),
                          BestStreakCard(),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class WeeklyTrendCard extends ConsumerWidget {
  const WeeklyTrendCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completionsAsync = ref.watch(completionsProvider);
    return completionsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (completions) {
        // Calculate completions per day for last 7 days
        final now = DateTime.now();
        final weekData = <DateTime, int>{};
        for (int i = 0; i < 7; i++) {
          final day = DateTime(now.year, now.month, now.day - (6 - i));
          weekData[day] = 0;
        }
        for (final c in completions) {
          if (c.completed) {
            final dayKey = DateTime(c.date.year, c.date.month, c.date.day);
            if (weekData.containsKey(dayKey)) {
              weekData[dayKey] = (weekData[dayKey] ?? 0) + 1;
            }
          }
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bar_chart, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text('Weekly Trend', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: weekData.entries.map((entry) {
                      final completions = entry.value;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 24,
                            height: completions > 0 ? (completions * 16.0).clamp(8.0, 120.0) : 8.0,
                            decoration: BoxDecoration(
                              color: completions > 0 ? Colors.green : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ['M', 'T', 'W', 'Th', 'F', 'Sa', 'Su'][entry.key.weekday - 1],
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TopHabitsCard extends ConsumerWidget {
  const TopHabitsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userHabitsAsync = ref.watch(userHabitsProvider);
    final completionsAsync = ref.watch(completionsProvider);
    return userHabitsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (userHabits) {
        return completionsAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (completions) {
            // Count completions per habit
            final habitCounts = <String, int>{};
            for (final uh in userHabits) {
              habitCounts[uh.id] = 0;
            }
            for (final c in completions) {
              if (c.completed && habitCounts.containsKey(c.userHabitId)) {
                habitCounts[c.userHabitId] = (habitCounts[c.userHabitId] ?? 0) + 1;
              }
            }
            // Sort by count descending
            final sorted = habitCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            if (sorted.isEmpty || sorted.every((e) => e.value == 0)) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber),
                          const SizedBox(width: 8),
                          Text('Top Habits', style: Theme.of(context).textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text('No completions yet.'),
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
                        const Icon(Icons.star, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text('Top Habits', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...sorted.take(3).map((entry) {
                      final userHabit = userHabits.firstWhere((uh) => uh.id == entry.key);
                      final habit = HabitLibrary.habits.firstWhere((h) => h.id == userHabit.habitId);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, size: 16, color: Colors.green),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${habit.title} (${entry.value})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class MissedDaysCard extends ConsumerWidget {
  const MissedDaysCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklySummaryAsync = ref.watch(weeklySummaryProvider);
    return weeklySummaryAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (summary) {
        final missedDays = 7 - summary.completedDaysLast7Days;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.event_busy, color: Colors.red),
                    const SizedBox(width: 8),
                    Text('Missed Days', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  missedDays > 0 ? '$missedDays days missed this week.' : 'No missed days this week!',
                ),
                if (missedDays > 0) ...[
                  const SizedBox(height: 8),
                  const Text('Keep it up!'),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class BestStreakCard extends ConsumerWidget {
  const BestStreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklySummaryAsync = ref.watch(weeklySummaryProvider);
    return weeklySummaryAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (summary) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_fire_department, color: Colors.deepOrange),
                    const SizedBox(width: 8),
                    Text('Best Streak', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${summary.bestStreak} days',
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                ),
                const Text('Great job!'),
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/habit_repository.dart';
import '../../domain/models/habit_model.dart';
import '../../domain/models/user_habit_model.dart';
import '../../domain/models/completion_model.dart';
import '../../data/repositories/habit_repository_impl.dart';
import '../../../../shared/providers/tracked_user_provider.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepositoryImpl();
});

class WeeklySummary {
  final int totalActiveHabits;
  final int completionsLast7Days;
  final int completedToday;
  final int bestStreak;
  final int completedDaysLast7Days;

  const WeeklySummary({
    required this.totalActiveHabits,
    required this.completionsLast7Days,
    required this.completedToday,
    required this.bestStreak,
    required this.completedDaysLast7Days,
  });
}

final userHabitsProvider = FutureProvider<List<UserHabitModel>>((ref) async {
  final userId = ref.watch(trackedUserIdProvider);
  if (userId == null) return [];

  final repo = ref.read(habitRepositoryProvider);
  final result = await repo.getUserHabits(userId);
  return result.fold((_) => [], (items) => items);
});

final habitCompletionsProvider = FutureProvider.family<List<CompletionModel>, String>((ref, userHabitId) async {
  final repo = ref.read(habitRepositoryProvider);
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30));
  final result = await repo.getCompletions(userHabitId, startDate: from);
  return result.fold((_) => [], (items) => items);
});

final habitStreakProvider = FutureProvider.family<int, String>((ref, userHabitId) async {
  final repo = ref.read(habitRepositoryProvider);
  final result = await repo.calculateStreak(userHabitId);
  return result.fold((_) => 0, (v) => v);
});

final completionsProvider = FutureProvider<List<CompletionModel>>((ref) async {
  final userHabits = await ref.watch(userHabitsProvider.future);
  final repo = ref.read(habitRepositoryProvider);
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30));
  final all = <CompletionModel>[];
  for (final uh in userHabits) {
    final result = await repo.getCompletions(uh.id, startDate: from);
    final items = result.fold((_) => <CompletionModel>[], (list) => list);
    all.addAll(items);
  }
  return all;
});

final weeklySummaryProvider = FutureProvider<WeeklySummary>((ref) async {
  final userHabits = await ref.watch(userHabitsProvider.future);
  final activeHabits = userHabits.where((h) => h.isActive).toList();
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));

  int completionsLast7Days = 0;
  int completedToday = 0;
  int bestStreak = 0;
  final completedDaysSet = <DateTime>{};

  for (final uh in activeHabits) {
    final completions = await ref.watch(habitCompletionsProvider(uh.id).future);
    final streak = await ref.watch(habitStreakProvider(uh.id).future);
    if (streak > bestStreak) bestStreak = streak;

    for (final c in completions) {
      if (!c.completed) continue;
      if (c.date.isBefore(from)) continue;
      completionsLast7Days += 1;
      if (c.date.year == now.year && c.date.month == now.month && c.date.day == now.day) {
        completedToday += 1;
      }
      completedDaysSet.add(DateTime(c.date.year, c.date.month, c.date.day));
    }
  }

  return WeeklySummary(
    totalActiveHabits: activeHabits.length,
    completionsLast7Days: completionsLast7Days,
    completedToday: completedToday,
    bestStreak: bestStreak,
    completedDaysLast7Days: completedDaysSet.length,
  );
});

class HabitNotifier extends StateNotifier<HabitState> {
  final HabitRepository _repository;

  HabitNotifier(this._repository) : super(const HabitState.initial());

  Future<void> toggleHabitCompletion(String userHabitId) async {
    state = const HabitState.loading();
    try {
      await _repository.toggleHabitCompletion(userHabitId, DateTime.now());
      state = HabitState.success();
    } catch (e) {
      state = HabitState.error(e.toString());
    }
  }
}

enum HabitStatus { initial, loading, success, error }

class HabitState {
  final HabitStatus status;
  final String? error;

  const HabitState._({required this.status, this.error});

  const HabitState.initial() : status = HabitStatus.initial, error = null;
  const HabitState.loading() : status = HabitStatus.loading, error = null;
  const HabitState.success() : status = HabitStatus.success, error = null;
  const HabitState.error(String error) : status = HabitStatus.error, error = error;
}

final habitProvider = StateNotifierProvider<HabitNotifier, HabitState>((ref) {
  return HabitNotifier(ref.read(habitRepositoryProvider));
});

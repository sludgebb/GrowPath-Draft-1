import 'package:dartz/dartz.dart';
import '../models/habit_model.dart';
import '../models/user_habit_model.dart';
import '../models/completion_model.dart';

abstract class HabitRepository {
  Future<Either<String, List<UserHabitModel>>> getUserHabits(String userId);
  Future<Either<String, void>> createUserHabits(String userId, List<String> habitIds);
  Future<Either<String, CompletionModel>> toggleHabitCompletion(String userHabitId, DateTime date);
  Future<Either<String, List<CompletionModel>>> getCompletions(String userHabitId, {DateTime? startDate, DateTime? endDate});
  Future<Either<String, int>> calculateStreak(String userHabitId);
  Stream<List<CompletionModel>> watchCompletions(String userHabitId);
}

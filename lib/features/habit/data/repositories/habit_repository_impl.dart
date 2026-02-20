import 'package:dartz/dartz.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../domain/repositories/habit_repository.dart';
import '../../domain/models/habit_model.dart';
import '../../domain/models/user_habit_model.dart';
import '../../domain/models/completion_model.dart';
import '../habit_library.dart';

class HabitRepositoryImpl implements HabitRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Future<Either<String, List<UserHabitModel>>> getUserHabits(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('userHabits')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      final userHabits = snapshot.docs
          .map((doc) => UserHabitModel.fromMap(doc.data()))
          .toList();

      return Right(userHabits);
    } catch (e) {
      return Left('Failed to get user habits: $e');
    }
  }

  @override
  Future<Either<String, void>> createUserHabits(String userId, List<String> habitIds) async {
    try {
      final batch = _firestore.batch();
      
      for (final habitId in habitIds) {
        final userHabit = UserHabitModel(
          id: const Uuid().v4(),
          userId: userId,
          habitId: habitId,
          createdAt: DateTime.now(),
        );
        
        final docRef = _firestore.collection('userHabits').doc(userHabit.id);
        batch.set(docRef, userHabit.toMap());
      }
      
      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left('Failed to create user habits: $e');
    }
  }

  @override
  Future<Either<String, CompletionModel>> toggleHabitCompletion(String userHabitId, DateTime date) async {
    try {
      // Normalize date to start of day
      final normalizedDate = DateTime(date.year, date.month, date.day);
      
      final existingSnapshot = await _firestore
          .collection('completions')
          .where('userHabitId', isEqualTo: userHabitId)
          .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
          .limit(1)
          .get();

      if (existingSnapshot.docs.isNotEmpty) {
        // Toggle existing completion
        final existingCompletion = CompletionModel.fromMap(existingSnapshot.docs.first.data());
        final updatedCompletion = existingCompletion.copyWith(
          completed: !existingCompletion.completed,
          completedAt: DateTime.now(),
        );

        await _firestore
            .collection('completions')
            .doc(existingCompletion.id)
            .update(updatedCompletion.toMap());

        return Right(updatedCompletion);
      } else {
        // Create new completion
        final completion = CompletionModel(
          id: const Uuid().v4(),
          userHabitId: userHabitId,
          date: normalizedDate,
          completed: true,
          completedAt: DateTime.now(),
        );

        await _firestore
            .collection('completions')
            .doc(completion.id)
            .set(completion.toMap());

        return Right(completion);
      }
    } catch (e) {
      return Left('Failed to toggle habit completion: $e');
    }
  }

  @override
  Future<Either<String, List<CompletionModel>>> getCompletions(
    String userHabitId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore
          .collection('completions')
          .where('userHabitId', isEqualTo: userHabitId)
          .orderBy('date', descending: true);

      if (startDate != null) {
        query = query.where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final snapshot = await query.get();
      final completions = snapshot.docs
          .map((doc) => CompletionModel.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      return Right(completions);
    } catch (e) {
      return Left('Failed to get completions: $e');
    }
  }

  @override
  Future<Either<String, int>> calculateStreak(String userHabitId) async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));
      
      final result = await getCompletions(userHabitId, startDate: thirtyDaysAgo);
      
      return result.fold(
        (error) => Left(error),
        (completions) {
          final completedDates = completions
              .where((c) => c.completed)
              .map((c) => DateTime(c.date.year, c.date.month, c.date.day))
              .toSet();

          if (completedDates.isEmpty) return const Right(0);

          int streak = 0;
          var currentDate = DateTime(now.year, now.month, now.day);

          while (completedDates.contains(currentDate)) {
            streak++;
            currentDate = currentDate.subtract(const Duration(days: 1));
          }

          return Right(streak);
        },
      );
    } catch (e) {
      return Left('Failed to calculate streak: $e');
    }
  }

  @override
  Stream<List<CompletionModel>> watchCompletions(String userHabitId) {
    // TODO: Implement Firebase query
    // return _firestore
    //     .collection('completions')
    //     .where('userHabitId', isEqualTo: userHabitId)
    //     .orderBy('date', descending: true)
    //     .snapshots()
    //     .map((snapshot) => snapshot.docs
    //         .map((doc) => CompletionModel.fromMap(doc.data()))
    //         .toList());
    
    // Return empty stream for now
    return Stream.value([]);
  }

  @override
  Future<List<CompletionModel>> getHabitCompletions(String habitId) async {
    // TODO: Implement Firebase query
    // final query = _firestore
    //     .collection('completions')
    //     .where('habitId', isEqualTo: habitId)
    //     .orderBy('completedAt', descending: true);
    // final snapshot = await query.get();
    // return snapshot.docs.map((doc) => CompletionModel.fromMap(doc.data()!)).toList();
    
    // Return empty list for now
    return [];
  }
}

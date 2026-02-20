import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CompletionModel extends Equatable {
  final String id;
  final String userHabitId;
  final DateTime date;
  final bool completed;
  final String? mood;
  final String? note;
  final DateTime completedAt;

  const CompletionModel({
    required this.id,
    required this.userHabitId,
    required this.date,
    this.completed = false,
    this.mood,
    this.note,
    required this.completedAt,
  });

  factory CompletionModel.fromMap(Map<String, dynamic> map) {
    return CompletionModel(
      id: map['id'] ?? '',
      userHabitId: map['userHabitId'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      completed: map['completed'] ?? false,
      mood: map['mood'],
      note: map['note'],
      completedAt: (map['completedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userHabitId': userHabitId,
      'date': Timestamp.fromDate(date),
      'completed': completed,
      'mood': mood,
      'note': note,
      'completedAt': Timestamp.fromDate(completedAt),
    };
  }

  CompletionModel copyWith({
    String? id,
    String? userHabitId,
    DateTime? date,
    bool? completed,
    String? mood,
    String? note,
    DateTime? completedAt,
  }) {
    return CompletionModel(
      id: id ?? this.id,
      userHabitId: userHabitId ?? this.userHabitId,
      date: date ?? this.date,
      completed: completed ?? this.completed,
      mood: mood ?? this.mood,
      note: note ?? this.note,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  List<Object?> get props => [id, userHabitId, date, completed, mood, note, completedAt];
}

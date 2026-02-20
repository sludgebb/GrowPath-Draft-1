import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserHabitModel extends Equatable {
  final String id;
  final String userId;
  final String habitId;
  final String? scheduledTime;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? deactivatedAt;

  const UserHabitModel({
    required this.id,
    required this.userId,
    required this.habitId,
    this.scheduledTime,
    this.isActive = true,
    required this.createdAt,
    this.deactivatedAt,
  });

  factory UserHabitModel.fromMap(Map<String, dynamic> map) {
    return UserHabitModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      habitId: map['habitId'] ?? '',
      scheduledTime: map['scheduledTime'],
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      deactivatedAt: map['deactivatedAt'] != null 
          ? (map['deactivatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'habitId': habitId,
      'scheduledTime': scheduledTime,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'deactivatedAt': deactivatedAt != null 
          ? Timestamp.fromDate(deactivatedAt!)
          : null,
    };
  }

  UserHabitModel copyWith({
    String? id,
    String? userId,
    String? habitId,
    String? scheduledTime,
    bool? isActive,
    DateTime? createdAt,
    DateTime? deactivatedAt,
  }) {
    return UserHabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      habitId: habitId ?? this.habitId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      deactivatedAt: deactivatedAt ?? this.deactivatedAt,
    );
  }

  @override
  List<Object?> get props => [id, userId, habitId, scheduledTime, isActive, createdAt, deactivatedAt];
}

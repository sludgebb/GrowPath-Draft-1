import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { parent, kid }

class UserModel extends Equatable {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final int? age;
  final String? familyId;
  final Map<String, dynamic> privacySettings;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.age,
    this.familyId,
    this.privacySettings = const {},
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.toString() == 'UserRole.${map['role']}',
        orElse: () => UserRole.kid,
      ),
      age: map['age'],
      familyId: map['familyId'],
      privacySettings: Map<String, dynamic>.from(map['privacySettings'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role.toString().split('.').last,
      'age': age,
      'familyId': familyId,
      'privacySettings': privacySettings,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    int? age,
    String? familyId,
    Map<String, dynamic>? privacySettings,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      age: age ?? this.age,
      familyId: familyId ?? this.familyId,
      privacySettings: privacySettings ?? this.privacySettings,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, email, name, role, age, familyId, privacySettings, createdAt];
}

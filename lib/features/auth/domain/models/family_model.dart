import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyModel extends Equatable {
  final String id;
  final String parentId;
  final List<String> kidIds;
  final String name;
  final DateTime createdAt;

  const FamilyModel({
    required this.id,
    required this.parentId,
    required this.kidIds,
    required this.name,
    required this.createdAt,
  });

  factory FamilyModel.fromMap(Map<String, dynamic> map) {
    return FamilyModel(
      id: map['id'] ?? '',
      parentId: map['parentId'] ?? '',
      kidIds: List<String>.from(map['kidIds'] ?? []),
      name: map['name'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'parentId': parentId,
      'kidIds': kidIds,
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  FamilyModel copyWith({
    String? id,
    String? parentId,
    List<String>? kidIds,
    String? name,
    DateTime? createdAt,
  }) {
    return FamilyModel(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      kidIds: kidIds ?? this.kidIds,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, parentId, kidIds, name, createdAt];
}

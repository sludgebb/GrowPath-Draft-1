import 'package:equatable/equatable.dart';

enum HabitCategory {
  focus,
  emotions,
  communication,
  physical,
}

class HabitModel extends Equatable {
  final String id;
  final String title;
  final String description;
  final HabitCategory category;
  final String ageRange;
  final bool isPositive;
  final String icon;

  const HabitModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.ageRange,
    this.isPositive = true,
    required this.icon,
  });

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: HabitCategory.values.firstWhere(
        (e) => e.toString() == 'HabitCategory.${map['category']}',
        orElse: () => HabitCategory.focus,
      ),
      ageRange: map['ageRange'] ?? '8-16',
      isPositive: map['isPositive'] ?? true,
      icon: map['icon'] ?? '📚',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.toString().split('.').last,
      'ageRange': ageRange,
      'isPositive': isPositive,
      'icon': icon,
    };
  }

  HabitModel copyWith({
    String? id,
    String? title,
    String? description,
    HabitCategory? category,
    String? ageRange,
    bool? isPositive,
    String? icon,
  }) {
    return HabitModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      ageRange: ageRange ?? this.ageRange,
      isPositive: isPositive ?? this.isPositive,
      icon: icon ?? this.icon,
    );
  }

  @override
  List<Object?> get props => [id, title, description, category, ageRange, isPositive, icon];
}

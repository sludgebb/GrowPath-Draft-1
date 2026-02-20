import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../auth/domain/models/user_model.dart';
import '../auth/domain/models/family_model.dart';
import '../habit/domain/models/user_habit_model.dart';
import '../habit/domain/models/completion_model.dart';

class FirestoreSeedService {
  final FirebaseFirestore _firestore;

  FirestoreSeedService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> seedForParent({
    required UserModel parent,
  }) async {
    if (parent.role != UserRole.parent) {
      throw Exception('Only parent users can seed data');
    }

    final familyId = parent.familyId ?? const Uuid().v4();

    final family = FamilyModel(
      id: familyId,
      parentId: parent.id,
      kidIds: const [],
      name: 'Demo Family',
      createdAt: DateTime.now(),
    );

    await _firestore.collection('families').doc(familyId).set(family.toMap());
    await _firestore.collection('users').doc(parent.id).set(
      parent.copyWith(familyId: familyId).toMap(),
      SetOptions(merge: true),
    );

    final kidAId = const Uuid().v4();
    final kidBId = const Uuid().v4();

    final kidA = UserModel(
      id: kidAId,
      email: 'kidA@demo.local',
      name: 'Kid A',
      role: UserRole.kid,
      age: 10,
      familyId: familyId,
      createdAt: DateTime.now(),
    );

    final kidB = UserModel(
      id: kidBId,
      email: 'kidB@demo.local',
      name: 'Kid B',
      role: UserRole.kid,
      age: 12,
      familyId: familyId,
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(kidAId), kidA.toMap());
    batch.set(_firestore.collection('users').doc(kidBId), kidB.toMap());

    batch.update(_firestore.collection('families').doc(familyId), {
      'kidIds': [kidAId, kidBId],
    });

    final habitIds = <String>['habit-1', 'habit-5', 'habit-9'];

    final kidAUserHabits = habitIds
        .map(
          (hid) => UserHabitModel(
            id: const Uuid().v4(),
            userId: kidAId,
            habitId: hid,
            createdAt: DateTime.now(),
          ),
        )
        .toList();

    final kidBUserHabits = habitIds
        .map(
          (hid) => UserHabitModel(
            id: const Uuid().v4(),
            userId: kidBId,
            habitId: hid,
            createdAt: DateTime.now(),
          ),
        )
        .toList();

    for (final uh in [...kidAUserHabits, ...kidBUserHabits]) {
      batch.set(_firestore.collection('userHabits').doc(uh.id), uh.toMap());

      for (int i = 0; i < 7; i++) {
        final d = DateTime.now().subtract(Duration(days: i));
        final date = DateTime(d.year, d.month, d.day);
        final c = CompletionModel(
          id: const Uuid().v4(),
          userHabitId: uh.id,
          date: date,
          completed: i % 2 == 0,
          completedAt: DateTime.now(),
        );
        batch.set(_firestore.collection('completions').doc(c.id), c.toMap());
      }
    }

    await batch.commit();
  }
}

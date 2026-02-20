import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/domain/models/user_model.dart';

final activeKidIdProvider = StateProvider<String?>((ref) => null);

final trackedUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authProvider);
  final user = auth.user;
  if (user == null) return null;

  if (user.role == UserRole.kid) {
    return user.id;
  }

  return ref.watch(activeKidIdProvider);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';
import '../../domain/models/family_model.dart';
import '../../data/repositories/auth_repository_impl.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState.initial()) {
    _init();
  }

  void _init() {
    _repository.authStateChanges().listen((user) {
      state = user != null ? AuthState.authenticated(user) : const AuthState.unauthenticated();
    });
  }

  Future<void> signInWithEmail(String email, String password) async {
    state = const AuthState.loading();
    print('Attempting sign in with: $email'); // Debug
    
    try {
      final result = await _repository.signInWithEmail(email, password);
      result.fold(
        (error) => state = AuthState.error(error),
        (user) {
          print('Sign in successful for: ${user.name}'); // Debug
          state = AuthState.authenticated(user);
          
          // Manual navigation after successful login
          // TODO: Replace with proper router navigation
          print('Login successful - should navigate to ${user.role} dashboard');
        },
      );
    } catch (e) {
      print('Sign in error: $e'); // Debug
      state = AuthState.error('Unexpected error: $e');
    }
  }

  Future<void> signUp(String email, String password, String name, UserRole role) async {
    state = const AuthState.loading();
    final result = await _repository.signUpWithEmail(email, password, name, role);
    
    result.fold(
      (error) => state = AuthState.error(error),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = const AuthState.unauthenticated();
  }

  Future<FamilyModel?> createFamily(String familyName) async {
    final currentUser = state.whenOrNull(
      authenticated: (user) => user,
    );
    
    if (currentUser == null) return null;
    
    final result = await _repository.createFamily(currentUser.id, familyName);
    
    return result.fold(
      (error) {
        state = AuthState.error(error);
        return null;
      },
      (family) => family,
    );
  }

  Future<bool> addKidToFamily(String kidId) async {
    final currentUser = state.whenOrNull(
      authenticated: (user) => user,
    );
    
    if (currentUser == null || currentUser.familyId == null) return false;
    
    final result = await _repository.addKidToFamily(currentUser.familyId!, kidId);
    
    return result.fold(
      (error) {
        state = AuthState.error(error);
        return false;
      },
      (_) => true,
    );
  }
}

class AuthState {
  final bool isLoading;
  final UserModel? user;
  final String? error;

  const AuthState._({this.isLoading = false, this.user, this.error});

  const AuthState.initial() : this._();
  const AuthState.loading() : this._(isLoading: true);
  const AuthState.authenticated(UserModel user) : this._(user: user);
  const AuthState.unauthenticated() : this._();
  const AuthState.error(String error) : this._(error: error);

  T? maybeWhen<T>({
    T Function()? initial,
    T Function()? loading,
    T Function(UserModel user)? authenticated,
    T Function()? unauthenticated,
    T Function(String error)? error,
  }) {
    if (isLoading && loading != null) return loading();
    if (user != null && authenticated != null) return authenticated(user!);
    if (user == null && !isLoading && unauthenticated != null) return unauthenticated();
    if (this.error != null && error != null) return error(this.error!);
    if (initial != null) return initial();
    return null;
  }

  T? whenOrNull<T>({
    T Function(UserModel user)? authenticated,
  }) {
    if (user != null && authenticated != null) return authenticated(user!);
    return null;
  }
}

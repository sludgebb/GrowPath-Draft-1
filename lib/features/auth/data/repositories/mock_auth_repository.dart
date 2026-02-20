import 'package:dartz/dartz.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';
import '../../domain/models/family_model.dart';

class MockAuthRepository implements AuthRepository {
  UserModel? _currentUser;

  @override
  Future<Either<String, UserModel>> signInWithEmail(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    
    if (email == 'parent@growpath.demo' && password == 'demo123') {
      _currentUser = UserModel(
        id: 'parent-123',
        email: email,
        name: 'Sarah Parent',
        role: UserRole.parent,
        createdAt: DateTime.now(),
      );
      return Right(_currentUser!);
    } else if (email == 'kid@growpath.demo' && password == 'demo123') {
      _currentUser = UserModel(
        id: 'kid-123',
        email: email,
        name: 'Alex Kid',
        role: UserRole.kid,
        age: 12,
        familyId: 'family-123',
        createdAt: DateTime.now(),
      );
      return Right(_currentUser!);
    } else {
      return const Left('Invalid email or password');
    }
  }

  @override
  Future<Either<String, UserModel>> signUpWithEmail(String email, String password, String name, UserRole role) async {
    await Future.delayed(const Duration(seconds: 1));
    
    _currentUser = UserModel(
      id: role == UserRole.parent ? 'parent-123' : 'kid-123',
      email: email,
      name: name,
      role: role,
      age: role == UserRole.kid ? 12 : null,
      createdAt: DateTime.now(),
    );
    
    return Right(_currentUser!);
  }

  @override
  Future<Either<String, void>> signOut() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = null;
    return const Right(null);
  }

  @override
  Future<Either<String, UserModel>> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (_currentUser != null) {
      return Right(_currentUser!);
    } else {
      return const Left('No user logged in');
    }
  }

  @override
  Future<Either<String, FamilyModel>> createFamily(String parentId, String familyName) async {
    await Future.delayed(const Duration(seconds: 1));
    
    final family = FamilyModel(
      id: 'family-123',
      parentId: parentId,
      kidIds: ['kid-123'],
      name: familyName,
      createdAt: DateTime.now(),
    );
    
    return Right(family);
  }

  @override
  Future<Either<String, void>> addKidToFamily(String familyId, String kidId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const Right(null);
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return Stream.value(_currentUser);
  }
}

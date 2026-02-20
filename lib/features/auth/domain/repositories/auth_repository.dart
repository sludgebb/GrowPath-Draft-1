import 'package:dartz/dartz.dart';
import '../models/user_model.dart';
import '../models/family_model.dart';

abstract class AuthRepository {
  Future<Either<String, UserModel>> signInWithEmail(String email, String password);
  Future<Either<String, UserModel>> signUpWithEmail(String email, String password, String name, UserRole role);
  Future<Either<String, void>> signOut();
  Future<Either<String, UserModel>> getCurrentUser();
  Future<Either<String, FamilyModel>> createFamily(String parentId, String familyName);
  Future<Either<String, void>> addKidToFamily(String familyId, String kidId);
  Stream<UserModel?> authStateChanges();
}

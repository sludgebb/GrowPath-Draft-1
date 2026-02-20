import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/models/user_model.dart';
import '../../domain/models/family_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Future<Either<String, UserModel>> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final userDoc = await _firestore.collection('users').doc(credential.user!.uid).get();
      
      if (!userDoc.exists) {
        return const Left('User not found');
      }
      
      final user = UserModel.fromMap(userDoc.data()!);
      return Right(user);
    } on FirebaseAuthException catch (e) {
      return Left(e.message ?? 'Authentication failed');
    } catch (e) {
      return Left('An error occurred: $e');
    }
  }

  @override
  Future<Either<String, UserModel>> signUpWithEmail(String email, String password, String name, UserRole role) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      final user = UserModel(
        id: credential.user!.uid,
        email: email,
        name: name,
        role: role,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(credential.user!.uid).set(user.toMap());
      
      return Right(user);
    } on FirebaseAuthException catch (e) {
      return Left(e.message ?? 'Registration failed');
    } catch (e) {
      return Left('An error occurred: $e');
    }
  }

  @override
  Future<Either<String, void>> signOut() async {
    try {
      await _auth.signOut();
      return const Right(null);
    } catch (e) {
      return Left('Sign out failed: $e');
    }
  }

  @override
  Future<Either<String, UserModel>> getCurrentUser() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return const Left('No user logged in');
      }
      
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (!userDoc.exists) {
        return const Left('User not found');
      }
      
      final userModel = UserModel.fromMap(userDoc.data()!);
      return Right(userModel);
    } catch (e) {
      return Left('Failed to get current user: $e');
    }
  }

  @override
  Future<Either<String, FamilyModel>> createFamily(String parentId, String familyName) async {
    try {
      final family = FamilyModel(
        id: const Uuid().v4(),
        parentId: parentId,
        kidIds: const [],
        name: familyName,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('families').doc(family.id).set(family.toMap());
      
      // Update parent with family ID
      await _firestore.collection('users').doc(parentId).update({'familyId': family.id});
      
      return Right(family);
    } catch (e) {
      return Left('Failed to create family: $e');
    }
  }

  @override
  Future<Either<String, void>> addKidToFamily(String familyId, String kidId) async {
    try {
      await _firestore.collection('families').doc(familyId).update({
        'kidIds': FieldValue.arrayUnion([kidId])
      });
      
      await _firestore.collection('users').doc(kidId).update({'familyId': familyId});
      
      return const Right(null);
    } catch (e) {
      return Left('Failed to add kid to family: $e');
    }
  }

  @override
  Stream<UserModel?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (!userDoc.exists) return null;
      
      return UserModel.fromMap(userDoc.data()!);
    });
  }
}

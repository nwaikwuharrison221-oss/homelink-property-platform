import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Gets the currently signed-in user's ID.
  String? get currentUserId => _auth.currentUser?.uid;

  /// Starts the identity verification process.
  Future<void> startVerification({
    required String fullName,
    required String dateOfBirth,
    required String phoneNumber,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('No authenticated user found.');
    }

    await _firestore.collection('users').doc(uid).set(
      {
        'verificationFullName': fullName,
        'verificationDateOfBirth': dateOfBirth,
        'verificationPhone': phoneNumber,
        'identityVerificationStatus': 'in_progress',
        'identityVerificationStep': 'nin',
        'verificationStartedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Saves the result of the NIN verification.
  ///
  /// This does NOT store the user's raw NIN.
  Future<void> updateNinVerificationStatus({
    required String status,
    String? provider,
    String? reference,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('No authenticated user found.');
    }

    final data = <String, dynamic>{
      'identityVerificationStatus': status,
      'identityVerificationStep':
      status == 'verified' ? 'completed' : 'nin',
      'verificationProvider': provider,
      'verificationReference': reference,
    };

    if (status == 'verified') {
      data['verifiedAt'] = FieldValue.serverTimestamp();
    }

    await _firestore.collection('users').doc(uid).set(
      data,
      SetOptions(merge: true),
    );
  }

  /// Marks verification as pending.
  Future<void> setPending({
    String? provider,
    String? reference,
  }) async {
    await updateNinVerificationStatus(
      status: 'pending',
      provider: provider,
      reference: reference,
    );
  }

  /// Marks verification as rejected.
  Future<void> setRejected({
    String? provider,
    String? reference,
  }) async {
    await updateNinVerificationStatus(
      status: 'rejected',
      provider: provider,
      reference: reference,
    );
  }

  /// Marks verification as verified.
  Future<void> setVerified({
    String? provider,
    String? reference,
  }) async {
    await updateNinVerificationStatus(
      status: 'verified',
      provider: provider,
      reference: reference,
    );
  }
}
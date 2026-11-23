import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'personal_information_verification_screen.dart';
import 'nin_verification_screen.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final bool _isLoading = false;

  void _startVerification(String step) {
    if (step == 'nin') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const NinVerificationScreen(),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
          const PersonalInformationVerificationScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please log in to continue.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Identity Verification'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final data = snapshot.data?.data() ?? {};

          final status =
              data['identityVerificationStatus']?.toString() ?? 'not_started';

          final isVerified = status == 'verified';
          final isPending = status == 'pending';
          final isInProgress = status == 'in_progress';
          final isRejected = status == 'rejected';

          final verificationStep =
              data['identityVerificationStep']?.toString() ?? '';
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 10),

              // Header
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Icon(
                      isVerified
                          ? Icons.verified
                          : Icons.verified_user_outlined,
                      size: 70,
                      color: isVerified ? Colors.green : Colors.blue,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      isVerified
                          ? 'Identity Verified'
                          : 'Verify Your Identity',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isVerified
                          ? 'Your HomeLink identity has been verified.'
                          : 'Build trust with other HomeLink users by verifying your identity.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Status
              Card(
                child: ListTile(
                  leading: Icon(
                    isVerified
                        ? Icons.check_circle
                        : isPending
                        ? Icons.hourglass_top
                        : isRejected
                        ? Icons.cancel
                        : Icons.info_outline,
                    color: isVerified
                        ? Colors.green
                        : isPending
                        ? Colors.orange
                        : isRejected
                        ? Colors.red
                        : Colors.blue,
                  ),
                  title: const Text(
                    'Verification status',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    isVerified
                        ? 'Verified'
                        : isPending
                        ? 'Verification pending'
                        : isRejected
                        ? 'Verification rejected'
                        : 'Not started',
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // What will be verified
              const Text(
                'Verification Process',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              _verificationStep(
                icon: Icons.badge_outlined,
                title: 'Identity information',
                description:
                'Provide the information required to verify your identity.',
              ),

              _verificationStep(
                icon: Icons.credit_card,
                title: 'NIN verification',
                description:
                'Your National Identification Number will be verified through a secure verification service.',
              ),

              _verificationStep(
                icon: Icons.face,
                title: 'Face verification',
                description:
                'A face verification step may be used to confirm that the identity belongs to you.',
              ),

              _verificationStep(
                icon: Icons.lock_outline,
                title: 'Secure verification',
                description:
                'HomeLink will use appropriate security measures to protect verification information.',
              ),

              const SizedBox(height: 25),

              // Important notice
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.orange.shade200,
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.security,
                      color: Colors.orange,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'For security, HomeLink should not store raw NIN information directly unless a properly secured verification system is in place.',
                        style: TextStyle(
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Button
              if (!isVerified)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading || isPending
                        ? null
                        : () => _startVerification(
                      isInProgress ? verificationStep : '',
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.verified_user),
                    label: Text(
                      isPending
                          ? 'Verification Pending'
                          : isInProgress && verificationStep == 'nin'
                          ? 'Continue to NIN Verification'
                          : isRejected
                          ? 'Try Verification Again'
                          : 'Start Verification',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _verificationStep({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Icon(
            icon,
            color: Colors.blue,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(description),
      ),
    );
  }
}
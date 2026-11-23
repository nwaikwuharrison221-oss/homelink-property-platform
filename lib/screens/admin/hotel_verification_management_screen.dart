
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HotelVerificationManagementScreen extends StatelessWidget {
  const HotelVerificationManagementScreen({super.key});

  static const String adminUid =
      'mJW8tzx2pbeWkitp3sqrO9fNGqQ2';

  bool get isAdmin =>
      FirebaseAuth.instance.currentUser?.uid == adminUid;

  Future<void> reviewVerification({
    required BuildContext context,
    required String hotelId,
    required String status,
    String rejectionReason = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != adminUid) {
      return;
    }

    try {
      final firestore = FirebaseFirestore.instance;

      final verificationRef = firestore
          .collection('hotel_verifications')
          .doc(hotelId);

      final hotelRef = firestore
          .collection('properties')
          .doc(hotelId);

      await firestore.runTransaction((transaction) async {
        final verificationSnapshot =
        await transaction.get(verificationRef);

        final hotelSnapshot =
        await transaction.get(hotelRef);

        if (!verificationSnapshot.exists ||
            !hotelSnapshot.exists) {
          throw Exception('Hotel or verification record not found.');
        }

        final verificationData = verificationSnapshot.data()!;
        final hotelData = hotelSnapshot.data()!;

        if (verificationData['verificationStatus'] != 'pending') {
          throw Exception('This application has already been reviewed.');
        }

        if (verificationData['ownerId'] != hotelData['ownerId'] ||
            hotelData['category'] != 'Hotel/Lodge') {
          throw Exception('Hotel ownership verification failed.');
        }

        transaction.update(verificationRef, {
          'verificationStatus': status,
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': user.uid,
          'rejectionReason': rejectionReason,
        });

        transaction.update(hotelRef, {
          'verificationStatus': status,
          'verificationReviewedAt': FieldValue.serverTimestamp(),
          'verificationReviewedBy': user.uid,
          'verificationRejectionReason': rejectionReason,
        });
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'Hotel verification approved successfully.'
                : 'Hotel verification rejected.',
          ),
          backgroundColor:
          status == 'approved' ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Review failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<String?> requestRejectionReason(
      BuildContext context) async {
    final controller = TextEditingController();

    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Reject Hotel Verification'),
            content: TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason for rejection',
                hintText: 'Explain why this application is rejected',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;

                  Navigator.pop(
                    dialogContext,
                    controller.text.trim(),
                  );
                },
                child: const Text('Confirm Rejection'),
              ),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  void showApplicationDetails(
      BuildContext context,
      String hotelId,
      Map<String, dynamic> data,
      ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hotel Verification Details'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                detail('Hotel Name', data['hotelName']),
                detail('Hotel ID', hotelId),
                detail('Owner ID', data['ownerId']),
                detail('Owner Email', data['ownerEmail']),
                detail('Licence Reference', data['licenceReference']),
                detail('Identification Type', data['identificationType']),
                detail(
                  'Identification Number',
                  data['identificationNumber'],
                ),
                detail('Physical Address', data['physicalAddress']),
                detail(
                  'Declaration Accepted',
                  '${data['declarationAccepted']}',
                ),
                detail(
                  'Verification Status',
                  data['verificationStatus'],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget detail(String title, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText('${value ?? 'Not provided'}'),
        ],
      ),
    );
  }

  Widget verificationCard(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.hotel, color: Colors.blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    data['hotelName'] ?? 'Unnamed Hotel',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Owner: ${data['ownerEmail'] ?? 'Unknown'}'),
            const SizedBox(height: 5),
            Text(
              'Licence: ${data['licenceReference'] ?? 'Not provided'}',
            ),
            const SizedBox(height: 5),
            Text(
              'Address: ${data['physicalAddress'] ?? 'Not provided'}',
            ),
            const SizedBox(height: 12),
            const Chip(
              label: Text('Pending Review'),
              backgroundColor: Colors.orange,
            ),
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: () {
                showApplicationDetails(
                  context,
                  document.id,
                  data,
                );
              },
              icon: const Icon(Icons.visibility),
              label: const Text('View Full Details'),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Approve Hotel?'),
                          content: Text(
                            'Are you sure you want to approve '
                                '${data['hotelName']}?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Approve'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true && context.mounted) {
                        await reviewVerification(
                          context: context,
                          hotelId: document.id,
                          status: 'approved',
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final reason =
                      await requestRejectionReason(context);

                      if (reason != null && context.mounted) {
                        await reviewVerification(
                          context: context,
                          hotelId: document.id,
                          status: 'rejected',
                          rejectionReason: reason,
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel),
                    label: const Text('Reject'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Hotel Verification'),
        ),
        body: const Center(
          child: Text(
            'Access denied. Administrator privileges required.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hotel Verification Management'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('hotel_verifications')
            .where('verificationStatus', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading applications: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user,
                    size: 65,
                    color: Colors.green,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No pending hotel verification applications.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${documents.length} Pending Application(s)',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...documents.map(
                    (document) => verificationCard(context, document),
              ),
            ],
          );
        },
      ),
    );
  }
}

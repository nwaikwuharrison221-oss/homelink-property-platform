
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HotelVerificationScreen extends StatefulWidget {
  final String hotelId;

  const HotelVerificationScreen({
    super.key,
    required this.hotelId,
  });

  @override
  State<HotelVerificationScreen> createState() =>
      _HotelVerificationScreenState();
}

class _HotelVerificationScreenState
    extends State<HotelVerificationScreen> {
  final _formKey = GlobalKey<FormState>();

  final licenceController = TextEditingController();
  final idTypeController = TextEditingController();
  final idNumberController = TextEditingController();
  final addressController = TextEditingController();

  bool declarationAccepted = false;
  bool isSubmitting = false;

  @override
  void dispose() {
    licenceController.dispose();
    idTypeController.dispose();
    idNumberController.dispose();
    addressController.dispose();
    super.dispose();
  }


  Future<void> submitVerification() async {
    if (!_formKey.currentState!.validate()) return;

    if (!declarationAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the verification declaration.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() => isSubmitting = true);

    try {
      final firestore = FirebaseFirestore.instance;

      final hotelRef = firestore
          .collection('properties')
          .doc(widget.hotelId);

      final hotelSnapshot = await hotelRef.get();

      if (!hotelSnapshot.exists) {
        throw Exception('Hotel listing not found.');
      }

      final hotelData = hotelSnapshot.data()!;

      if (hotelData['ownerId'] != user.uid ||
          hotelData['category'] != 'Hotel/Lodge') {
        throw Exception(
          'You are not authorized to submit this hotel.',
        );
      }

      if (hotelData['verificationStatus'] == 'approved') {
        throw Exception('This hotel has already been verified.');
      }

      final verificationRef = firestore
          .collection('hotel_verifications')
          .doc(widget.hotelId);

      final batch = firestore.batch();

      // Store private verification information separately.
      batch.set(verificationRef, {
        'hotelId': widget.hotelId,
        'hotelName': hotelData['title'] ?? '',
        'ownerId': user.uid,
        'ownerEmail': user.email ?? '',
        'licenceReference': licenceController.text.trim(),
        'identificationType': idTypeController.text.trim(),
        'identificationNumber': idNumberController.text.trim(),
        'physicalAddress': addressController.text.trim(),
        'declarationAccepted': true,
        'verificationStatus': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
        'reviewedAt': null,
        'reviewedBy': null,
        'rejectionReason': '',
      });

      // Keep only non-sensitive verification status on the hotel listing.
      batch.update(hotelRef, {
        'verificationStatus': 'pending',
        'verificationSubmittedAt': FieldValue.serverTimestamp(),
        'verificationReviewedAt': null,
        'verificationReviewedBy': null,
        'verificationRejectionReason': '',
      });

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hotel verification submitted successfully.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submission failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hotel Verification'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Verify Your Hotel',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Provide your hotel registration and ownership '
                    'information. Supporting document uploads will '
                    'be added in a later update.',
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: licenceController,
                decoration: const InputDecoration(
                  labelText: 'Hotel licence or registration reference',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Licence reference is required'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: idTypeController,
                decoration: const InputDecoration(
                  labelText: 'Identification type',
                  hintText: 'e.g. National ID, Driver Licence',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Identification type is required'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: idNumberController,
                decoration: const InputDecoration(
                  labelText: 'Identification number',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Identification number is required'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Physical hotel address',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Physical address is required'
                    : null,
              ),
              const SizedBox(height: 20),

              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: declarationAccepted,
                onChanged: (value) {
                  setState(() {
                    declarationAccepted = value ?? false;
                  });
                },
                title: const Text(
                  'I confirm that the information provided is '
                      'accurate and that I am authorized to represent '
                      'this hotel.',
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed:
                  isSubmitting ? null : submitVerification,
                  child: isSubmitting
                      ? const CircularProgressIndicator()
                      : const Text('Submit for Verification'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

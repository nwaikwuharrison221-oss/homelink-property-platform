import 'package:flutter/material.dart';

import 'nin_verification_screen.dart';
import '../../services/verification_service.dart';

class PersonalInformationVerificationScreen extends StatefulWidget {
  const PersonalInformationVerificationScreen({super.key});

  @override
  State<PersonalInformationVerificationScreen> createState() =>
      _PersonalInformationVerificationScreenState();
}

class _PersonalInformationVerificationScreenState
    extends State<PersonalInformationVerificationScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _fullNameController =
  TextEditingController();

  final TextEditingController _dateOfBirthController =
  TextEditingController();

  final TextEditingController _phoneController =
  TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _dateOfBirthController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _selectDateOfBirth() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(1995),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) return;

    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    setState(() {
      _dateOfBirthController.text =
      '${selectedDate.year}-$month-$day';
    });
  }

  Future<void> _submitInformation() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

try {
final verificationService = VerificationService();

await verificationService.startVerification(
fullName: _fullNameController.text.trim(),
dateOfBirth: _dateOfBirthController.text.trim(),
phoneNumber: _phoneController.text.trim(),
);

if (!mounted) return;

Navigator.pushReplacement(
context,
MaterialPageRoute(
builder: (_) => const NinVerificationScreen(),
),
);
} catch (e) {
if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(
'Unable to save information: $e',
),
),
);
} finally {
  if (mounted) {
    setState(() {
      _isSaving = false;
    });
  }
}
  } // End of _submitInformation()

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal Information'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 55,
                    color: Colors.blue,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Personal Information',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Enter your information exactly as it appears on your identity document.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            TextFormField(
              controller: _fullNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                hintText: 'Enter your full name',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your full name';
                }

                if (value.trim().length < 3) {
                  return 'Please enter your complete name';
                }

                return null;
              },
            ),

            const SizedBox(height: 18),

            TextFormField(
              controller: _dateOfBirthController,
              readOnly: true,
              onTap: _selectDateOfBirth,
              decoration: const InputDecoration(
                labelText: 'Date of birth',
                hintText: 'Select your date of birth',
                prefixIcon: Icon(Icons.calendar_month),
                suffixIcon: Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please select your date of birth';
                }

                return null;
              },
            ),

            const SizedBox(height: 18),

            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: 'Enter your phone number',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your phone number';
                }

                if (value.trim().length < 10) {
                  return 'Please enter a valid phone number';
                }

                return null;
              },
            ),

            const SizedBox(height: 25),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your information will be used for identity verification. Do not enter your NIN on this screen.',
                      style: TextStyle(
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                _isSaving ? null : _submitInformation,
                icon: _isSaving
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.arrow_forward),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : 'Continue Verification',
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
        ),
      ),
    );
  }
}
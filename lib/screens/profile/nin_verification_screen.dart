import 'package:flutter/material.dart';

class NinVerificationScreen extends StatefulWidget {
  const NinVerificationScreen({super.key});

  @override
  State<NinVerificationScreen> createState() =>
      _NinVerificationScreenState();
}

class _NinVerificationScreenState
    extends State<NinVerificationScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _ninController =
  TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _ninController.dispose();
    super.dispose();
  }

  Future<void> _verifyNin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('NIN Verification'),
          content: const Text(
            'Your NIN has passed the format check.\n\n'
                'HomeLink is ready for secure NIN verification, '
                'but the official verification service has not yet '
                'been connected.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NIN Verification'),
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
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 60,
                    color: Colors.blue,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'NIN Verification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Verify your identity using your National Identification Number.',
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
              controller: _ninController,
              keyboardType: TextInputType.number,
              maxLength: 11,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'NIN',
                hintText: 'Enter your 11-digit NIN',
                prefixIcon: Icon(Icons.badge),
                border: OutlineInputBorder(),
                counterText: '',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your NIN';
                }

                if (!RegExp(r'^\d{11}$').hasMatch(value.trim())) {
                  return 'NIN must contain exactly 11 digits';
                }

                return null;
              },
            ),

            const SizedBox(height: 15),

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
                      'Your NIN is sensitive identity information. HomeLink will use a secure verification service and should not store your raw NIN unnecessarily.',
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
                _isSubmitting ? null : _verifyNin,
                icon: _isSubmitting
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
                  _isSubmitting
                      ? 'Verifying...'
                      : 'Verify NIN',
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

            const SizedBox(height: 15),

            const Text(
              'Your NIN will only be used for identity verification.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
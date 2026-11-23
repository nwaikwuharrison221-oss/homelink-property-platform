
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PropertyManagementScreen extends StatelessWidget {
  final String status;

  const PropertyManagementScreen({
    super.key,
    this.status = 'pending',
  });

  String get screenTitle {
    switch (status) {
      case 'approved':
        return 'Approved Properties';
      case 'rejected':
        return 'Rejected Properties';
      default:
        return 'Pending Properties';
    }
  }

  Future<void> updateApproval(
      BuildContext context,
      String propertyId,
      String newStatus,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('properties')
          .doc(propertyId)
          .update({
        'approvalStatus': newStatus,
        'approvalUpdatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Property $newStatus successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update property: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(screenTitle),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('properties')
            .where('approvalStatus', isEqualTo: status)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load property submissions.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final properties = snapshot.data?.docs ?? [];

          if (properties.isEmpty) {
            return Center(
              child: Text('No $status properties found.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: properties.length,
            itemBuilder: (context, index) {
              final document = properties[index];
              final data = document.data();

              final title = data['title']?.toString() ?? 'Untitled';
              final category =
                  data['category']?.toString() ?? 'Property';
              final location = data['location']?.toString() ?? '';
              final owner = data['ownerName']?.toString() ?? 'Unknown owner';
              final price = data['price'] ?? 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Category: $category'),
                      Text('Location: $location'),
                      Text('Owner: $owner'),
                      Text('Price: ₦$price'),
                      const SizedBox(height: 16),

                      if (status == 'pending')
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => updateApproval(
                                  context,
                                  document.id,
                                  'rejected',
                                ),
                                child: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => updateApproval(
                                  context,
                                  document.id,
                                  'approved',
                                ),
                                child: const Text('Approve'),
                              ),
                            ),
                          ],
                        ),

                      if (status == 'approved')
                        const Text('This property is approved.'),

                      if (status == 'rejected')
                        const Text('This property has been rejected.'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Not specified';

    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'approved':
      case 'paid':
      case 'completed':
        return Colors.green;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget _statusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 20,
        bottom: 12,
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _buildHotelBookings(String userId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('hotel_bookings')
          .where('tenantId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyMessage('Unable to load hotel bookings.');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final bookings = snapshot.data?.docs ?? [];

        bookings.sort((a, b) {
          final aDate = a.data()['createdAt'] as Timestamp?;
          final bDate = b.data()['createdAt'] as Timestamp?;

          return (bDate?.millisecondsSinceEpoch ?? 0)
              .compareTo(aDate?.millisecondsSinceEpoch ?? 0);
        });

        if (bookings.isEmpty) {
          return _emptyMessage('You have no hotel bookings yet.');
        }

        return Column(
          children: bookings.map((booking) {
            final data = booking.data();

            final title =
                data['propertyTitle']?.toString() ?? 'Hotel';

            final location =
                data['propertyLocation']?.toString() ?? '';

            final status =
                data['status']?.toString() ?? 'Pending';

            final checkIn = data['checkIn'] as Timestamp?;
            final checkOut = data['checkOut'] as Timestamp?;

            final nights = data['nights'] ?? 0;
            final totalPrice = data['totalPrice'] ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(15),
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
                    const SizedBox(height: 5),
                    Text(location),
                    const Divider(height: 24),
                    Text('Booking reference: ${booking.id}'),
                    Text('Check-in: ${_formatDate(checkIn)}'),
                    Text('Check-out: ${_formatDate(checkOut)}'),
                    Text('Nights: $nights'),
                    Text(
                      'Total: ₦${totalPrice.toString()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _statusBadge(status),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildInspectionRequests(String userId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('inspection_requests')
          .where('tenantId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyMessage(
            'Unable to load inspection requests.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final requests = snapshot.data?.docs ?? [];

        requests.sort((a, b) {
          final aDate = a.data()['createdAt'] as Timestamp?;
          final bDate = b.data()['createdAt'] as Timestamp?;

          return (bDate?.millisecondsSinceEpoch ?? 0)
              .compareTo(aDate?.millisecondsSinceEpoch ?? 0);
        });

        if (requests.isEmpty) {
          return _emptyMessage(
            'You have no property inspection requests yet.',
          );
        }

        return Column(
          children: requests.map((request) {
            final data = request.data();

            final title =
                data['propertyTitle']?.toString() ?? 'Property';

            final status =
                data['status']?.toString() ?? 'Pending';

            final createdAt = data['createdAt'] as Timestamp?;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Request date: ${_formatDate(createdAt)}',
                    ),
                    const SizedBox(height: 12),
                    _statusBadge(status),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please log in to view your bookings.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionTitle(
          'Hotel Bookings',
          Icons.hotel,
        ),

        _buildHotelBookings(user.uid),

        _sectionTitle(
          'Property Inspections',
          Icons.calendar_month,
        ),

        _buildInspectionRequests(user.uid),

        const SizedBox(height: 25),
      ],
    );
  }
}

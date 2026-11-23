import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../notifications_screen.dart';

class HotelBookingsManagementScreen extends StatelessWidget {
  const HotelBookingsManagementScreen({super.key});


  Future<void> _updateBookingStatus(
      BuildContext context,
      String bookingId,
      String status,
      ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      if (status != 'ApprovedAwaitingPayment' &&
          status != 'Rejected') {
        throw Exception('Invalid booking status.');
      }

      final firestore = FirebaseFirestore.instance;

      final bookingRef =
      firestore.collection('hotel_bookings').doc(bookingId);

      final bookingSnapshot = await bookingRef.get();

      if (!bookingSnapshot.exists) {
        throw Exception('Booking not found.');
      }

      final booking = bookingSnapshot.data()!;

      if (booking['landlordId'] != user.uid) {
        throw Exception(
          'You are not authorized to manage this booking.',
        );
      }

      if (booking['status'] != 'Pending') {
        throw Exception('This booking has already been processed.');
      }

      // Check room conflicts before approving.
      if (status == 'ApprovedAwaitingPayment') {
        final roomId = booking['roomId'] as String?;
        final checkIn = booking['checkIn'] as Timestamp?;
        final checkOut = booking['checkOut'] as Timestamp?;

        if (roomId == null || checkIn == null || checkOut == null) {
          throw Exception(
            'This booking is missing its room or date information.',
          );
        }

        final existingBookings = await firestore
            .collection('hotel_bookings')
            .where('roomId', isEqualTo: roomId)
            .where('landlordId', isEqualTo: user.uid)
            .get();

        final hasConflict = existingBookings.docs.any((doc) {
          if (doc.id == bookingId) return false;

          final otherBooking = doc.data();
          final otherStatus = otherBooking['status'];

          if (otherStatus != 'ApprovedAwaitingPayment' &&
              otherStatus != 'Confirmed') {
            return false;
          }

          final otherCheckIn =
          otherBooking['checkIn'] as Timestamp?;
          final otherCheckOut =
          otherBooking['checkOut'] as Timestamp?;

          if (otherCheckIn == null || otherCheckOut == null) {
            return false;
          }

          return checkIn.compareTo(otherCheckOut) < 0 &&
              checkOut.compareTo(otherCheckIn) > 0;
        });

        if (hasConflict) {
          throw Exception(
            'This room already has a booking for overlapping dates.',
          );
        }
      }

      // Update the booking first.
      await bookingRef.update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Notify the tenant after the booking update succeeds.
      String notificationError = '';

      try {
        final tenantId = booking['tenantId']?.toString() ?? '';

        if (tenantId.isEmpty) {
          throw Exception('Tenant ID is missing.');
        }

        await NotificationService().createNotification(
          userId: tenantId,
          title: status == 'ApprovedAwaitingPayment'
              ? 'Hotel Booking Approved'
              : 'Hotel Booking Rejected',
          message: status == 'ApprovedAwaitingPayment'
              ? 'Your booking at ${booking['propertyTitle'] ?? 'the hotel'} has been approved. Please proceed with payment.'
              : 'Your booking at ${booking['propertyTitle'] ?? 'the hotel'} was rejected.',
          type: status == 'ApprovedAwaitingPayment'
              ? 'hotel_booking_approved'
              : 'hotel_booking_rejected',
          relatedId: bookingId,
        );
      } catch (error) {
        notificationError = error.toString();
        debugPrint('Notification error: $error');
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationError.isEmpty
                ? status == 'ApprovedAwaitingPayment'
                ? 'Booking approved. Tenant notified. Awaiting payment.'
                : 'Booking rejected. Tenant notified.'
                : 'Booking updated, but notification failed: $notificationError',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update booking: $e'),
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
          child: Text('Please log in to view hotel bookings.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hotel Booking Requests'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('hotel_bookings')
            .where('landlordId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load hotel booking requests.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final bookings = snapshot.data?.docs ?? [];

          if (bookings.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No hotel booking requests yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          bookings.sort((a, b) {
            final aDate = a.data()['createdAt'] as Timestamp?;
            final bDate = b.data()['createdAt'] as Timestamp?;

            return (bDate?.millisecondsSinceEpoch ?? 0)
                .compareTo(aDate?.millisecondsSinceEpoch ?? 0);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final data = booking.data();

              final title =
                  data['propertyTitle']?.toString() ?? 'Hotel';
              final location =
                  data['propertyLocation']?.toString() ?? '';
              final status =
                  data['status']?.toString() ?? 'Pending';
              final nights = data['nights'] as int? ?? 0;
              final totalPrice = data['totalPrice'] as int? ?? 0;
              final tenantId =
                  data['tenantId']?.toString() ?? '';
              final roomId = data['roomId']?.toString() ?? '';

              final checkIn = data['checkIn'] as Timestamp?;
              final checkOut = data['checkOut'] as Timestamp?;

              String formatDate(Timestamp? timestamp) {
                if (timestamp == null) return 'Not specified';

                final date = timestamp.toDate();
                final day = date.day.toString().padLeft(2, '0');
                final month = date.month.toString().padLeft(2, '0');

                return '$day/$month/${date.year}';
              }

              final bookingReference = booking.id;

              final isPending = status == 'Pending';

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(location),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.confirmation_number_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SelectableText(
                              'Booking Reference: $bookingReference',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text('Room ID: $roomId'),
                      Text('Check-in: ${formatDate(checkIn)}'),
                      Text('Check-out: ${formatDate(checkOut)}'),
                      Text('Nights: $nights'),
                      Text(
                        'Total: ₦${totalPrice.toString()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'Confirmed'
                              ? Colors.green.shade100
                              : status == 'Rejected'
                              ? Colors.red.shade100
                              : Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              status == 'Confirmed'
                                  ? Icons.check_circle
                                  : status == 'Rejected'
                                  ? Icons.cancel
                                  : Icons.pending_actions,
                              size: 18,
                              color: status == 'Confirmed'
                                  ? Colors.green.shade800
                                  : status == 'Rejected'
                                  ? Colors.red.shade800
                                  : Colors.orange.shade800,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Booking status: $status',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: status == 'Confirmed'
                                    ? Colors.green.shade800
                                    : status == 'Rejected'
                                    ? Colors.red.shade800
                                    : Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tenant ID: $tenantId',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      if (isPending) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _updateBookingStatus(
                                      context,
                                      booking.id,
                                      'Rejected',
                                    ),
                                child: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () =>
                                    _updateBookingStatus(
                                      context,
                                      booking.id,
                                      'ApprovedAwaitingPayment',
                                    ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Confirm'),
                              ),
                            ),
                          ],
                        ),
                      ],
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

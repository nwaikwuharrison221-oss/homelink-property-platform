
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/property.dart';
import '../../models/hotel_room.dart';

class HotelBookingScreen extends StatefulWidget {
  final Property property;

  const HotelBookingScreen({
    super.key,
    required this.property,
  });

  @override
  State<HotelBookingScreen> createState() =>
      _HotelBookingScreenState();
}

class _HotelBookingScreenState extends State<HotelBookingScreen> {
  DateTime? checkIn;
  DateTime? checkOut;

  bool isSubmitting = false;
  HotelRoom? selectedRoom;

  int get nights {
    if (checkIn == null || checkOut == null) return 0;
    return checkOut!.difference(checkIn!).inDays;
  }

  int get totalPrice => nights * (selectedRoom?.pricePerNight ?? 0);

  String formatDate(DateTime? date) {
    if (date == null) return 'Select date';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> selectDate({required bool isCheckIn}) async {
    final today = DateUtils.dateOnly(DateTime.now());

    final firstDate = isCheckIn
        ? today
        : (checkIn?.add(const Duration(days: 1)) ?? today);

    final initialDate = isCheckIn
        ? (checkIn ?? today)
        : (checkOut ??
        (checkIn?.add(const Duration(days: 1)) ??
            today.add(const Duration(days: 1))));

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate)
          ? firstDate
          : initialDate,
      firstDate: firstDate,
      lastDate: today.add(const Duration(days: 365)),
      helpText: isCheckIn ? 'Select check-in date' : 'Select check-out date',
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isCheckIn) {
        checkIn = selected;

        if (checkOut == null ||
            !checkOut!.isAfter(selected)) {
          checkOut = null;
        }
      } else {
        checkOut = selected;
      }
    });
  }

  Future<void> submitBooking() async {
    if (checkIn == null || checkOut == null || nights <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select valid check-in and check-out dates.'),
        ),
      );
      return;
    }
    if (selectedRoom == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an available room.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to request a room booking.'),
        ),
      );
      return;
    }

    if (user.uid == widget.property.ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot book your own property.'),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final booking = await FirebaseFirestore.instance
          .collection('hotel_bookings')
          .add({
        'propertyId': widget.property.id,
        'roomId': selectedRoom!.id,
        'propertyTitle': widget.property.title,
        'propertyLocation': widget.property.location,
        'tenantId': user.uid,
        'landlordId': widget.property.ownerId,
        'checkIn': Timestamp.fromDate(checkIn!),
        'checkOut': Timestamp.fromDate(checkOut!),
        'nights': nights,
        'pricePerNight': selectedRoom?.pricePerNight ?? 0,
        'totalPrice': totalPrice,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Booking Request Sent'),
          content: Text(
            'Your request has been submitted.\n\n'
                'Booking reference: ${booking.id}\n'
                'Nights: $nights\n'
                'Total: ₦${totalPrice.toString()}\n\n'
                'Your reservation is pending confirmation by the landlord.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      debugPrint('HomeLink hotel booking error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not submit booking request: $e'),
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
        title: const Text('Book a Room'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.property.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.grey),
              const SizedBox(width: 5),
              Expanded(child: Text(widget.property.location)),
            ],
          ),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('hotel_rooms')
                .where('hotelId', isEqualTo: widget.property.id)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Could not load rooms. Please check your connection.',
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final rooms = (snapshot.data?.docs ?? [])
                  .map(
                    (doc) => HotelRoom.fromFirestore(
                  doc.id,
                  doc.data(),
                ),
              )
                  .where((room) => room.available)
                  .toList();

              if (rooms.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No available rooms have been added to this hotel yet.',
                  ),
                );
              }

              // Select the first available room by default.
              if (selectedRoom == null ||
                  !rooms.any((room) => room.id == selectedRoom!.id)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      selectedRoom = rooms.first;
                    });
                  }
                });
              }

              return RadioGroup<String>(
                groupValue: selectedRoom?.id,
                onChanged: (roomId) {
                  if (roomId == null) return;

                  setState(() {
                    selectedRoom = rooms.firstWhere(
                          (item) => item.id == roomId,
                    );
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select a room',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...rooms.map((room) {
                      return Card(
                        child: RadioListTile<String>(
                          value: room.id,
                          title: Text(
                            'Room ${room.roomNumber} · ${room.roomType}',
                          ),
                          subtitle: Text(
                            '₦${room.pricePerNight.toString().replaceAllMapped(
                              RegExp(r'\B(?=(\d{3})+(?!\d))'),
                                  (match) => ',',
                            )} per night',
                          ),
                          secondary: const Icon(Icons.bed),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),

          const Text(
            'Check-in',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),


const Text(
            'Check-in',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: isSubmitting
                ? null
                : () => selectDate(isCheckIn: true),
            icon: const Icon(Icons.calendar_today),
            label: Text(formatDate(checkIn)),
          ),

          const SizedBox(height: 20),

          const Text(
            'Check-out',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: isSubmitting
                ? null
                : () => selectDate(isCheckIn: false),
            icon: const Icon(Icons.event_available),
            label: Text(formatDate(checkOut)),
          ),

          const SizedBox(height: 28),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Booking Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Number of nights: $nights'),
                  const SizedBox(height: 8),
                  Text(
                    'Price per night: ₦${(selectedRoom?.pricePerNight ?? 0).toString().replaceAllMapped(
                      RegExp(r'\B(?=(\d{3})+(?!\d))'),
                          (match) => ',',
                    )}',
                  ),
                  const Divider(height: 24),
                  Text(
                    'Total: ₦${totalPrice.toString().replaceAllMapped(
                      RegExp(r'\B(?=(\d{3})+(?!\d))'),
                          (match) => ',',
                    )}',
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: isSubmitting ? null : submitBooking,
              icon: isSubmitting
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : const Icon(Icons.hotel),
              label: Text(
                isSubmitting ? 'Submitting...' : 'Request Booking',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your request is subject to landlord confirmation. '
                'No payment is collected on this screen.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

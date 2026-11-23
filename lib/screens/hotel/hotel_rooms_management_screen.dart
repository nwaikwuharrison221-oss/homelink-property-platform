import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/hotel_room.dart';
import '../../services/firestore_service.dart';
import 'hotel_bookings_management_screen.dart';
import 'hotel_verification_screen.dart';

class HotelRoomsManagementScreen extends StatefulWidget {
  final String hotelId;
  final String hotelName;

  const HotelRoomsManagementScreen({
    super.key,
    required this.hotelId,
    required this.hotelName,
  });

  @override
  State<HotelRoomsManagementScreen> createState() =>
      _HotelRoomsManagementScreenState();
}

class _HotelRoomsManagementScreenState
    extends State<HotelRoomsManagementScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  final TextEditingController _roomNumberController =
  TextEditingController();
  final TextEditingController _priceController =
  TextEditingController();
  final TextEditingController _descriptionController =
  TextEditingController();

  String _roomType = 'Standard';
  bool _isSaving = false;

  final List<String> _roomTypes = [
    'Standard',
    'Deluxe',
    'Executive',
    'Suite',
    'Family',
  ];

  @override
  void dispose() {
    _roomNumberController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ADD A ROOM
  Future<void> _addRoom() async {
    final roomNumber = _roomNumberController.text.trim();
    final price = int.tryParse(_priceController.text.trim());
    final description = _descriptionController.text.trim();

    if (roomNumber.isEmpty || price == null || price <= 0) {
      _showMessage(
        'Enter a room number and a valid price greater than zero.',
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _firestoreService.addHotelRoom(
        hotelId: widget.hotelId,
        roomNumber: roomNumber,
        roomType: _roomType,
        pricePerNight: price,
        description: description,
      );

      if (!mounted) return;

      _roomNumberController.clear();
      _priceController.clear();
      _descriptionController.clear();

      setState(() => _roomType = 'Standard');

      _showMessage('Hotel room saved successfully.');
    } on FirebaseException catch (error) {
      _showMessage(
        'Could not save room: ${error.message ?? error.code}',
      );
    } catch (error) {
      _showMessage('Could not save room: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // EDIT A ROOM
  Future<void> _editRoom(HotelRoom room) async {
    final roomNumberController = TextEditingController(
      text: room.roomNumber,
    );

    final priceController = TextEditingController(
      text: room.pricePerNight.toString(),
    );

    final descriptionController = TextEditingController(
      text: room.description,
    );

    String selectedRoomType = _roomTypes.contains(room.roomType)
        ? room.roomType
        : 'Standard';

    bool isUpdating = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Hotel Room'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: roomNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Room number',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRoomType,
                      decoration: const InputDecoration(
                        labelText: 'Room category',
                        border: OutlineInputBorder(),
                      ),
                      items: _roomTypes.map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedRoomType = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Price per night (₦)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Room description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isUpdating
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isUpdating
                      ? null
                      : () async {
                    final roomNumber =
                    roomNumberController.text.trim();
                    final price = int.tryParse(
                      priceController.text.trim(),
                    );
                    final description =
                    descriptionController.text.trim();

                    if (roomNumber.isEmpty ||
                        price == null ||
                        price <= 0) {
                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Enter a room number and a valid price.',
                          ),
                        ),
                      );
                      return;
                    }

                    setDialogState(() => isUpdating = true);

                    try {
                      await _firestoreService.updateHotelRoom(
                        roomId: room.id,
                        roomNumber: roomNumber,
                        roomType: selectedRoomType,
                        pricePerNight: price,
                        description: description,
                      );

                      if (!dialogContext.mounted) return;

                      Navigator.of(dialogContext).pop();

                      _showMessage(
                        'Room updated successfully.',
                      );
                    } catch (error) {
                      setDialogState(
                            () => isUpdating = false,
                      );

                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(
                        SnackBar(
                          content: Text(
                            'Could not update room: $error',
                          ),
                        ),
                      );
                    }
                  },
                  child: isUpdating
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    roomNumberController.dispose();
    priceController.dispose();
    descriptionController.dispose();
  }

  // DELETE A ROOM
  Future<void> _deleteRoom(HotelRoom room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Room?'),
          content: Text(
            'Are you sure you want to delete Room ${room.roomNumber}? '
                'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _firestoreService.deleteHotelRoom(room.id);

      _showMessage('Room deleted successfully.');
    } catch (error) {
      _showMessage('Could not delete room: $error');
    }
  }

  // CHANGE ROOM AVAILABILITY
  Future<void> _toggleAvailability(HotelRoom room) async {
    final newAvailability = !room.available;

    try {
      await FirebaseFirestore.instance
          .collection('hotel_rooms')
          .doc(room.id)
          .update({
        'available': newAvailability,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _showMessage(
        newAvailability
            ? 'Room marked as available.'
            : 'Room marked as unavailable.',
      );
    } catch (error) {
      _showMessage(
        'Could not update room availability: $error',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.hotelName} — Rooms'),
        actions: [
          IconButton(
            icon: const Icon(Icons.verified_user),
            tooltip: 'Verify Hotel',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => HotelVerificationScreen(
                    hotelId: widget.hotelId,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Manage Hotel Bookings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HotelBookingsManagementScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ADD ROOM FORM
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add a hotel room',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _roomNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Room number',
                      hintText: 'e.g. 101',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _roomType,
                    decoration: const InputDecoration(
                      labelText: 'Room category',
                      border: OutlineInputBorder(),
                    ),
                    items: _roomTypes.map((type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _roomType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price per night (₦)',
                      hintText: 'e.g. 20000',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Room description',
                      hintText: 'Describe the room and its facilities',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _addRoom,
                      icon: _isSaving
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(Icons.add),
                      label: Text(
                        _isSaving ? 'Saving...' : 'Save Room',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Existing rooms',
            style: Theme.of(context).textTheme.titleLarge,
          ),

          const SizedBox(height: 8),

          // LIVE FIRESTORE ROOM LIST
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestoreService.getHotelRooms(widget.hotelId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Could not load rooms. Check your Firestore '
                        'permissions and connection.',
                  ),
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final documents = snapshot.data?.docs ?? [];

              if (documents.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No rooms have been added yet.',
                  ),
                );
              }

              return Column(
                children: documents.map((document) {
                  final room = HotelRoom.fromFirestore(
                    document.id,
                    document.data(),
                  );

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: CircleAvatar(
                        backgroundColor: room.available
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        child: Icon(
                          Icons.bed,
                          color: room.available
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                        ),
                      ),
                      title: Text(
                        'Room ${room.roomNumber} · ${room.roomType}',
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '₦${room.pricePerNight} per night',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              room.description.isEmpty
                                  ? 'No description'
                                  : room.description,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              room.available
                                  ? 'Available'
                                  : 'Unavailable',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: room.available
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      isThreeLine: false,
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Manage room',
                        onSelected: (action) {
                          switch (action) {
                            case 'edit':
                              _editRoom(room);
                              break;
                            case 'availability':
                              _toggleAvailability(room);
                              break;
                            case 'delete':
                              _deleteRoom(room);
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem<String>(
                            value: 'edit',
                            child: ListTile(
                              leading: Icon(Icons.edit),
                              title: Text('Edit room'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'availability',
                            child: ListTile(
                              leading: Icon(
                                room.available
                                    ? Icons.block
                                    : Icons.check_circle,
                              ),
                              title: Text(
                                room.available
                                    ? 'Mark unavailable'
                                    : 'Mark available',
                              ),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          const PopupMenuItem<String>(
                            value: 'delete',
                            child: ListTile(
                              leading: Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              title: Text('Delete room'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
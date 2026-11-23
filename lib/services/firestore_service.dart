import 'package:cloud_firestore/cloud_firestore.dart';
import 'notification_service.dart';
import 'package:flutter/foundation.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Properties Collection
  CollectionReference get properties =>
      _firestore.collection('properties');
  // Individual hotel rooms
  CollectionReference<Map<String, dynamic>> get hotelRooms =>
      _firestore.collection('hotel_rooms');


  Future<void> addHotelRoom({
    required String hotelId,
    required String roomNumber,
    required String roomType,
    required int pricePerNight,
    List<String> images = const [],
    String description = '',
  }) async {
    final normalizedRoomNumber = roomNumber.trim();

    // Check whether this room number already exists in this hotel.
    final existingRoom = await hotelRooms
        .where('hotelId', isEqualTo: hotelId)
        .where(
      'roomNumber',
      isEqualTo: normalizedRoomNumber,
    )
        .limit(1)
        .get();

    if (existingRoom.docs.isNotEmpty) {
      throw Exception(
        'Room $normalizedRoomNumber already exists in this hotel.',
      );
    }

    // Save the room only if the room number is not already registered.
    await hotelRooms.add({
      'hotelId': hotelId,
      'roomNumber': normalizedRoomNumber,
      'roomType': roomType,
      'pricePerNight': pricePerNight,
      'images': images,
      'description': description,
      'available': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getHotelRooms(
      String hotelId,
      ) {
    return hotelRooms
        .where('hotelId', isEqualTo: hotelId)
        .snapshots();
  }

// Update an existing hotel room.
  Future<void> updateHotelRoom({
    required String roomId,
    required String roomNumber,
    required String roomType,
    required int pricePerNight,
    required String description,
  }) async {
    await hotelRooms.doc(roomId).update({
      'roomNumber': roomNumber,
      'roomType': roomType,
      'pricePerNight': pricePerNight,
      'description': description,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

// Delete an existing hotel room.
  Future<void> deleteHotelRoom(String roomId) async {
    await hotelRooms.doc(roomId).delete();
  }


  /// Users Collection
  CollectionReference get users =>
      _firestore.collection('users');

  /// Favorites Collection
  CollectionReference get favorites =>
      _firestore.collection('favorites');

  /// Add Property
  Future<DocumentReference> addProperty(
      Map<String, dynamic> propertyData) async {
    return await properties.add(propertyData);
  }

  /// Update Property
  Future<void> updateProperty(
      String propertyId,
      Map<String, dynamic> propertyData) async {
    await properties.doc(propertyId).update(propertyData);
  }

  /// Delete Property
  Future<void> deleteProperty(String propertyId) async {
    await properties.doc(propertyId).delete();
  }

  /// Get All Properties
  Stream<QuerySnapshot> getProperties() {
    return properties.snapshots();
  }

  /// Get One Property
  Future<DocumentSnapshot> getProperty(String propertyId) async {
    return await properties.doc(propertyId).get();
  }

  /// Get properties belonging to one landlord
  Stream<QuerySnapshot> getMyProperties(String ownerId) {
    return properties
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

  /// Add Property to Favorites
  Future<void> addToFavorites({
    required String userId,
    required String propertyId,
  }) async {
    await favorites.doc("${userId}_$propertyId").set({
      "userId": userId,
      "propertyId": propertyId,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  /// Remove Property from Favorites
  Future<void> removeFromFavorites({
    required String userId,
    required String propertyId,
  }) async {
    await favorites.doc("${userId}_$propertyId").delete();
  }

  /// Get User Favorites
  Stream<QuerySnapshot> getFavorites(String userId) {
    return favorites
        .where("userId", isEqualTo: userId)
        .snapshots();
  }

  /// Book Inspection
  Future<void> bookInspection({
    required String propertyId,
    required String tenantId,
    required String landlordId,
    required String propertyTitle,
  }) async {
    await inspectionRequests.add({
      "propertyId": propertyId,
      "tenantId": tenantId,
      "landlordId": landlordId,
      "propertyTitle": propertyTitle,
      "status": "Pending",
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  /// Inspection Requests Collection
  CollectionReference get inspectionRequests =>
      _firestore.collection('inspection_requests');

  /// Get Property by ID
  Future<DocumentSnapshot> getPropertyById(String propertyId) async {
    return await properties.doc(propertyId).get();
  }

  /// Get Inspection Requests for a Landlord
  Stream<QuerySnapshot> getInspectionRequests(String landlordId) {
    return inspectionRequests
        .where("landlordId", isEqualTo: landlordId)
        .orderBy("createdAt", descending: true)
        .snapshots();
  }


  /// Update inspection status and notify the tenant.
  Future<void> updateInspectionStatus({
    required String requestId,
    required String status,
  }) async {
    if (status != 'Approved' && status != 'Rejected') {
      throw ArgumentError(
        'Status must be Approved or Rejected.',
      );
    }

    final requestRef = inspectionRequests.doc(requestId);
    final requestSnapshot = await requestRef.get();

    if (!requestSnapshot.exists) {
      throw Exception('Inspection request not found.');
    }

    final requestData =
    requestSnapshot.data() as Map<String, dynamic>?;

    if (requestData == null) {
      throw Exception('Inspection request data is missing.');
    }

    final currentStatus = requestData['status']?.toString();

    if (currentStatus != 'Pending') {
      throw Exception(
        'This inspection request has already been processed.',
      );
    }

    final tenantId = requestData['tenantId']?.toString() ?? '';
    final propertyTitle =
        requestData['propertyTitle']?.toString() ?? 'your property';

    if (tenantId.isEmpty) {
      throw Exception('The inspection request has no tenant ID.');
    }

    // Update the inspection request first.
    await requestRef.update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Create a notification for the tenant.
    // A notification failure must not undo the status update.
    try {
      await NotificationService().createNotification(
        userId: tenantId,
        title: 'Inspection Request $status',
        message: 'Your inspection request for "$propertyTitle" '
            'has been ${status.toLowerCase()}.',
        type: 'inspection_$status'.toLowerCase(),
        relatedId: requestId,
      );
    } catch (error) {
      debugPrint('Inspection notification failed: $error');
    }
  }


  /// Check if Property is Favorite
  Stream<bool> isFavorite({
    required String userId,
    required String propertyId,
  }) {
    return favorites
        .doc("${userId}_$propertyId")
        .snapshots()
        .map((doc) => doc.exists);
  }
}
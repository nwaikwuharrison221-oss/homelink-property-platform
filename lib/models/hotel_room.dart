
class HotelRoom {
  final String id;
  final String hotelId;
  final String roomNumber;
  final String roomType;
  final int pricePerNight;
  final List<String> images;
  final String description;
  final bool available;

  const HotelRoom({
    required this.id,
    required this.hotelId,
    required this.roomNumber,
    required this.roomType,
    required this.pricePerNight,
    this.images = const [],
    this.description = '',
    this.available = true,
  });

  factory HotelRoom.fromFirestore(
      String id,
      Map<String, dynamic> data,
      ) {
    return HotelRoom(
      id: id,
      hotelId: data['hotelId'] ?? '',
      roomNumber: data['roomNumber'] ?? '',
      roomType: data['roomType'] ?? 'Standard',
      pricePerNight: (data['pricePerNight'] as num?)?.toInt() ?? 0,
      images: (data['images'] as List<dynamic>?)
          ?.map((image) => image.toString())
          .toList() ??
          [],
      description: data['description'] ?? '',
      available: data['available'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'hotelId': hotelId,
      'roomNumber': roomNumber,
      'roomType': roomType,
      'pricePerNight': pricePerNight,
      'images': images,
      'description': description,
      'available': available,
    };
  }
}

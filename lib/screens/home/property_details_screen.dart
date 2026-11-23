import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../property/edit_property_screen.dart';
import '../../models/property.dart';
import '../../services/firestore_service.dart';
import '../../services/chat_service.dart';
import 'chat_screen.dart';
import '../../utils/price_formatter.dart';
import '../../utils/price_in_words.dart';
import 'hotel_booking_screen.dart';
import '../hotel/hotel_rooms_management_screen.dart';

class PropertyDetailsScreen extends StatelessWidget {
  final Property property;

  const PropertyDetailsScreen({
    super.key,
    required this.property,
  });


  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 280,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEAF3FF),
            Color(0xFFD5E6FA),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.home_work_outlined,
            size: 64,
            color: Color(0xFF268FE8),
          ),
          const SizedBox(height: 12),
          const Text(
            'HomeLink',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1769AA),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Property photo coming soon',
            style: TextStyle(
              fontSize: 13,
              color: Colors.blueGrey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final user = FirebaseAuth.instance.currentUser;
    final firestoreService = FirestoreService();
    final chatService = ChatService();
    final bool isOwner = currentUserId == property.ownerId;

    debugPrint("Current User ID: $currentUserId");
    debugPrint("Property Owner ID: ${property.ownerId}");
    debugPrint("Is Owner: $isOwner");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Property Details"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [


            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
              child: property.images.isNotEmpty &&
                  property.images.first.trim().isNotEmpty
                  ? Image.network(
                property.images.first,
                width: double.infinity,
                height: 280,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildImagePlaceholder();
                },
              )
                  : _buildImagePlaceholder(),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                        PriceFormatter.format(
                          property.price,
                          period: property.category == 'Hotel/Lodge'
                              ? 'Night'
                              : 'Year',
                        )
                    ),
                  ),

                  const SizedBox(height: 8),


                  Text(
                    PriceInWords.convert(
                      property.price,
                      period: property.category == 'Hotel/Lodge'
                          ? 'Night'
                          : 'Year',
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),


                  const SizedBox(height: 15),

                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.grey),
                      const SizedBox(width: 5),
                      Text(property.location),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [

                      Expanded(
                        child: Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.bed,
                                  color: Colors.blue,
                                  size: 35,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  "${property.bedrooms}",
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text("Bedrooms"),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 15),

                      Expanded(
                        child: Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.bathtub,
                                  color: Colors.blue,
                                  size: 35,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  "${property.bathrooms}",
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text("Bathrooms"),
                              ],
                            ),
                          ),
                        ),
                      ),

                    ],
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    "Description",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            property.description,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 15),

                      StreamBuilder<QuerySnapshot>(
                        stream: firestoreService.getFavorites(currentUserId),
                        builder: (context, snapshot) {
                          final favoriteDocuments = snapshot.data?.docs ?? [];

                          final matchingFavorites = favoriteDocuments.where((document) {
                            final data = document.data() as Map<String, dynamic>;
                            return data['propertyId'] == property.id;
                          }).toList();

                          final favoriteDocument = matchingFavorites.isEmpty
                              ? null
                              : matchingFavorites.first;

                          final bool isFavorite = favoriteDocument != null;

                          return CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.red.shade50,
                            child: IconButton(
                              tooltip: isFavorite
                                  ? "Remove from favorites"
                                  : "Add to favorites",
                              onPressed: snapshot.connectionState == ConnectionState.waiting
                                  ? null
                                  : () async {
                                if (isFavorite) {
                                  await favoriteDocument.reference.delete();
                                } else {
                                  await firestoreService.addToFavorites(
                                    userId: currentUserId,
                                    propertyId: property.id,
                                  );
                                }

                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isFavorite
                                            ? "Removed from favorites"
                                            : "Added to favorites ❤️",
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: Icon(
                                isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: Colors.red,
                              ),
                            ),
                          );
                        },
                      ),

                    ],
                  ),

                  const SizedBox(height: 35),

                  if (isOwner) ...[

                    if (property.category == 'Hotel/Lodge') ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HotelRoomsManagementScreen(
                                  hotelId: property.id,
                                  hotelName: property.title,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.meeting_room),
                          label: const Text('Manage Rooms'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                    ],


                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditPropertyScreen(
                                property: property,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text("Edit Property"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.delete),
                        label: const Text("Delete Property"),
                        onPressed: () async {

                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text("Delete Property"),
                              content: const Text(
                                "Are you sure you want to delete this property?",
                              ),
                              actions: [

                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text("Cancel"),
                                ),

                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text("Delete"),
                                ),

                              ],
                            ),
                          );

                          if (confirm == true) {

                            await FirebaseFirestore.instance
                                .collection("properties")
                                .doc(property.id)
                                .delete();

                            if (context.mounted) {
                              Navigator.pop(context);
                            }

                          }

                        },
                      ),
                    ),

                  ] else ...[

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(

                        onPressed: () async {
                          if (property.category == 'Hotel/Lodge') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HotelBookingScreen(
                                  property: property,
                                ),
                              ),
                            );
                          } else {
                            try {
                              await firestoreService.bookInspection(
                                propertyId: property.id,
                                tenantId: currentUserId,
                                landlordId: property.ownerId,
                                propertyTitle: property.title,
                              );

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Inspection request sent successfully!'),
                                ),
                              );
                            } catch (e) {
                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not send inspection request: $e'),
                                ),
                              );
                            }
                          }
                        },

                        icon: Icon(
                          property.category == "Hotel/Lodge"
                              ? Icons.hotel
                              : Icons.calendar_month,
                        ),
                        label: Text(
                          property.category == "Hotel/Lodge"
                              ? "Book Room"
                              : "Book Inspection",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 5,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          if (user == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Please log in to contact the owner."),
                              ),
                            );
                            return;
                          }

                          try {
                            final chatId = await chatService.createOrGetChat(
                              landlordId: property.ownerId,
                              tenantId: user.uid,
                              propertyId: property.id,
                              propertyTitle: property.title,
                            );

                            if (!context.mounted) return;

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  chatId: chatId,
                                  receiverId: property.ownerId,
                                  title: property.title,
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Unable to contact owner: $e"),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.phone),
                        label: const Text(
                          "Contact Owner",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          side: const BorderSide(
                            color: Colors.blue,
                            width: 2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),

                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
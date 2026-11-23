import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../property/add_property_screen.dart';
import '../../main.dart';
import '../../models/property.dart';
import '../../widgets/category_card.dart';
import '../../widgets/property_card.dart';
import 'inspection_requests_screen.dart';
import 'package:homelink/screens/notifications_screen.dart';
import '../../widgets/live_date_time.dart';
import 'dart:async';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  String searchQuery = "";
  String selectedCategory = "";

  int? selectedBedrooms;
  int? selectedBathrooms;
  int? maxPrice;

  String selectedSort = "Recommended";

  String? userRole;
  bool isLoadingRole = true;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _roleSubscription;

  @override
  void initState() {
    super.initState();
    getUserRole();
  }

  void getUserRole() {
    final user = FirebaseAuth.instance.currentUser;

    debugPrint('HOMELINK ACTIVE ROLE: $userRole');

    if (user == null) {
      setState(() {
        userRole = 'tenant';
        isLoadingRole = false;
      });
      return;
    }

    _roleSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen(
          (doc) {
        if (!mounted) return;

        final data = doc.data();

        final role = data?['activeRole'] ??
            data?['role'] ??
            'tenant';

        setState(() {
          userRole = role.toString().toLowerCase();
          isLoadingRole = false;
        });
      },
      onError: (error) {
        debugPrint('Error listening to user role: $error');

        if (!mounted) return;

        setState(() {
          userRole = 'tenant';
          isLoadingRole = false;
        });
      },
    );
  }

  @override
  void dispose() {
    _roleSubscription?.cancel();
    super.dispose();
  }


  Widget _buildCategory(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedCategory =
            selectedCategory == title ? '' : title;
          });
        },
        child: CategoryCard(
          icon: icon,
          title: title,
          isSelected: selectedCategory == title,
        ),
      ),
    );
  }

  Future<void> _sendTestNotification() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return;

    try {
      await NotificationService().createNotification(
        userId: currentUser.uid,
        title: 'HomeLink Test',
        message: 'Your notification system is working successfully!',
        type: 'test',
        relatedId: 'test_001',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent successfully!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification failed: $error')),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final propertiesQuery = FirebaseFirestore.instance
        .collection('properties')
        .where('approvalStatus', isEqualTo: 'approved')
        .where('available', isEqualTo: true);

    isLoadingRole || userRole == null
        ? Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
        : userRole == 'hotel_owner'
        ? propertiesQuery
        .where('category', isEqualTo: 'Hotel/Lodge')
        .where('verificationStatus', isEqualTo: 'approved')
        .snapshots()
        : propertiesQuery.snapshots();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text("HomeLink"),
        centerTitle: true,
        actions: [

          if (user?.uid == 'mJW8tzx2pbeWkitp3sqrO9fNGqQ2')
            IconButton(
              tooltip: 'Send test notification',
              icon: const Icon(Icons.science_outlined),
              onPressed: _sendTestNotification,
            ),

          if (user != null)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              key: ValueKey(userRole ?? 'loading'),
              stream: FirebaseFirestore.instance
                  .collection('notifications')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final unreadCount = snapshot.data?.docs.where(
                      (doc) => doc.data()['isRead'] != true,
                ).length ??
                    0;

                return IconButton(
                  tooltip: 'Notifications',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationsScreen(
                          userId: user.uid,
                        ),
                      ),
                    );
                  },
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.notifications_outlined),
                      if (unreadCount > 0)
                        Positioned(
                          right: -6,
                          top: -5,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 17,
                              minHeight: 17,
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),

          if (userRole == "landlord" ||
              userRole == "agent" ||
              userRole == "admin")
            IconButton(
              icon: const Icon(Icons.assignment),
              tooltip: "Inspection Requests",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => InspectionRequestsScreen()),
                );
              },
            ),

          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      floatingActionButton: isLoadingRole
          ? null
          : (userRole == "landlord" ||
                userRole == "agent" ||
                userRole == "admin")
          ? FloatingActionButton(
              backgroundColor: Colors.blue,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddPropertyScreen()),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            StreamBuilder<DateTime>(
              initialData: DateTime.now(),
              stream: Stream.periodic(
                const Duration(minutes: 1),
                    (_) => DateTime.now(),
              ),
              builder: (context, snapshot) {
                final hour = (snapshot.data ?? DateTime.now()).hour;

                final greeting = hour < 12
                    ? "Good Morning ☀️"
                    : hour < 17
                    ? "Good Afternoon 🌤️"
                    : "Good Evening 🌙";

                return Text(
                  greeting,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 5),

            Text(user?.email ?? "", style: const TextStyle(color: Colors.grey)),

            const SizedBox(height: 10),

            const LiveDateTime(),

            const SizedBox(height: 25),
            
            Row(
              children: [
                Expanded(
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value.toLowerCase();
                      });
                    },
                    onSubmitted: (value) {
                      setState(() {
                        searchQuery = value.toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: "Search properties, location...",
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setState(() {
                                  searchQuery = "";
                                });
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                IconButton(
                  icon: const Icon(Icons.filter_list),
                  tooltip: "Filter",
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(25),
                        ),
                      ),
                      builder: (context) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Filter Properties",
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 20),

                              const Text("Sort By"),

                              DropdownButton<String>(
                                value: selectedSort,
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(
                                    value: "Recommended",
                                    child: Text("Recommended"),
                                  ),
                                  DropdownMenuItem(
                                    value: "Price Low to High",
                                    child: Text("Price: Low to High"),
                                  ),
                                  DropdownMenuItem(
                                    value: "Price High to Low",
                                    child: Text("Price: High to Low"),
                                  ),
                                  DropdownMenuItem(
                                    value: "Most Bedrooms",
                                    child: Text("Most Bedrooms"),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;

                                  setState(() {
                                    selectedSort = value;
                                  });
                                },
                              ),

                              const SizedBox(height: 20),

                              const Text("Bedrooms"),

                              DropdownButton<int>(
                                value: selectedBedrooms,
                                hint: const Text("Any"),
                                isExpanded: true,
                                items: [1, 2, 3, 4, 5]
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e,
                                        child: Text("$e Bedroom"),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    selectedBedrooms = value;
                                  });
                                },
                              ),

                              const SizedBox(height: 20),

                              const Text("Bathrooms"),

                              DropdownButton<int>(
                                value: selectedBathrooms,
                                hint: const Text("Any"),
                                isExpanded: true,
                                items: [1, 2, 3, 4, 5]
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e,
                                        child: Text("$e Bathroom"),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    selectedBathrooms = value;
                                  });
                                },
                              ),

                              const SizedBox(height: 20),

                              const Text("Maximum Price"),

                              DropdownButton<int>(
                                value: maxPrice,
                                hint: const Text("No Limit"),
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(
                                    value: 100000,
                                    child: Text("₦100,000"),
                                  ),
                                  DropdownMenuItem(
                                    value: 250000,
                                    child: Text("₦250,000"),
                                  ),
                                  DropdownMenuItem(
                                    value: 500000,
                                    child: Text("₦500,000"),
                                  ),
                                  DropdownMenuItem(
                                    value: 1000000,
                                    child: Text("₦1,000,000"),
                                  ),
                                  DropdownMenuItem(
                                    value: 2000000,
                                    child: Text("₦2,000,000"),
                                  ),
                                  DropdownMenuItem(
                                    value: 5000000,
                                    child: Text("₦5,000,000"),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    maxPrice = value;
                                  });
                                },
                              ),

                              const SizedBox(height: 20),

                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        setState(() {
                                          selectedSort = "Recommended";
                                          selectedBedrooms = null;
                                          selectedBathrooms = null;
                                          maxPrice = null;
                                        });

                                        Navigator.pop(context);
                                      },
                                      child: const Text("Reset"),
                                    ),
                                  ),

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                      },
                                      child: const Text("Apply Filter"),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 15),


            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: userRole == 'hotel_owner'
                    ? [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedCategory =
                        selectedCategory == 'Hotel/Lodge'
                            ? ''
                            : 'Hotel/Lodge';
                      });
                    },
                    child: CategoryCard(
                      icon: Icons.hotel,
                      title: 'Hotel/Lodge',
                      isSelected: selectedCategory == 'Hotel/Lodge',
                    ),
                  ),
                ]
                    : [
                  _buildCategory(
                    Icons.apartment,
                    'Apartment',
                  ),
                  _buildCategory(
                    Icons.house,
                    'Duplex',
                  ),
                  _buildCategory(
                    Icons.hotel,
                    'Hotel/Lodge',
                  ),
                  _buildCategory(
                    Icons.home,
                    'Self Contain',
                  ),
                  _buildCategory(
                    Icons.store,
                    'Shop',
                  ),
                  _buildCategory(
                    Icons.business,
                    'Office',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              "Featured Properties",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('properties')
                  .where('approvalStatus', isEqualTo: 'approved')
                  .where('available', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Text("Something went wrong");
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Text("No properties found");
                }


                debugPrint(
                  "HOMELINK FIRESTORE DOCUMENTS: ${
                      snapshot.data!.docs.map((doc) {
                        final data = doc.data();

                        return {
                          'id': doc.id,
                          'title': data['title'],
                          'category': data['category'],
                          'available': data['available'],
                        };
                      }).toList()
                  }",
                );


                final properties = snapshot.data!.docs
                    .map(
                      (doc) => Property.fromFirestore(
                    doc.id,
                    doc.data(),
                  ),
                )
                    .where((property) {
                  if (!property.available) {
                    return false;
                  }

                      final matchesSearch =
                          searchQuery.isEmpty ||
                          property.title.toLowerCase().contains(searchQuery) ||
                          property.location.toLowerCase().contains(
                            searchQuery,
                          ) ||
                          property.category.toLowerCase().contains(
                            searchQuery,
                          ) ||
                          property.description.toLowerCase().contains(
                            searchQuery,
                          ) ||
                          property.price.toString().contains(searchQuery) ||
                          property.bedrooms.toString().contains(searchQuery) ||
                          property.bathrooms.toString().contains(searchQuery);


                      final matchesCategory =
                          selectedCategory.isEmpty ||
                              (selectedCategory == "Hotel/Lodge"
                                  ? ["Hotel/Lodge", "Hotel", "Lodge"].contains(
                                property.category.trim(),
                              )
                                  : property.category.trim() == selectedCategory);

                      final matchesBedrooms =
                          selectedBedrooms == null ||
                          property.bedrooms == selectedBedrooms;

                      final matchesBathrooms =
                          selectedBathrooms == null ||
                          property.bathrooms == selectedBathrooms;

                      final matchesPrice =
                          maxPrice == null || property.price <= maxPrice!;

                      return matchesSearch &&
                          matchesCategory &&
                          matchesBedrooms &&
                          matchesBathrooms &&
                          matchesPrice;
                    })
                    .toList();

                switch (selectedSort) {
                  case "Price Low to High":
                    properties.sort((a, b) => a.price.compareTo(b.price));
                    break;

                  case "Price High to Low":
                    properties.sort((a, b) => b.price.compareTo(a.price));
                    break;

                  case "Most Bedrooms":
                    properties.sort((a, b) => b.bedrooms.compareTo(a.bedrooms));
                    break;

                  default:
                    break;
                }

                if (properties.isEmpty) {
                  return const Center(
                    child: Text("No available properties found"),
                  );
                }

                return Column(
                  children: properties.map((property) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: PropertyCard(property: property),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

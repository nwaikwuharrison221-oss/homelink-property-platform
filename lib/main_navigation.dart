
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/home/home_screen.dart';
import 'screens/property/my_properties_screen.dart';
import 'screens/home/favorites_screen.dart';
import 'screens/home/my_bookings_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/hotel/hotel_bookings_management_screen.dart';
import 'screens/home/inspection_requests_screen.dart';

import 'screens/admin/admin_dashboard_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  bool _isAdminAccount = false;

  List<String> _userRoles = ['tenant'];
  String _activeRole = 'tenant';
  bool _isLoadingRoles = true;
  bool _isSwitchingRole = false;

  @override
  void initState() {
    super.initState();
    _loadUserRoles();
  }

  // LOAD USER ROLES FROM FIRESTORE
  Future<void> _loadUserRoles() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _userRoles = ['tenant'];
          _activeRole = 'tenant';
          _isLoadingRoles = false;
        });
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (!doc.exists || data == null) {
        throw Exception('HomeLink user profile not found.');
      }

      final storedRoles = data['roles'];

      final roles = storedRoles is List
          ? storedRoles
          .map((item) => item.toString().trim().toLowerCase())
          .where((item) => item.isNotEmpty)
          .toSet()
          .toList()
          : <String>[];

      if (roles.isEmpty) {
        final legacyRole =
            data['role']?.toString().trim().toLowerCase() ?? 'tenant';

        roles.add(legacyRole);
      }

      final savedActiveRole =
          data['activeRole']?.toString().trim().toLowerCase() ?? '';

      final activeRole = roles.contains(savedActiveRole)
          ? savedActiveRole
          : roles.first;

      if (!mounted) return;

      setState(() {
        _userRoles = roles;
        _activeRole = activeRole;
        _isAdminAccount =
            user.uid == 'mJW8tzx2pbeWkitp3sqrO9fNGqQ2';
        _isLoadingRoles = false;
      });
    } catch (e) {
      debugPrint('Error loading HomeLink roles: $e');

      if (!mounted) return;

      setState(() {
        _userRoles = ['tenant'];
        _activeRole = 'tenant';
        _isLoadingRoles = false;
      });
    }
  }

  // SWITCH BETWEEN APPROVED ROLES
  Future<void> _switchRole(String newRole) async {
    if (!_userRoles.contains(newRole) ||
        newRole == _activeRole ||
        _isSwitchingRole) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() {
      _isSwitchingRole = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'activeRole': newRole,
      });

      if (!mounted) return;

      setState(() {
        _activeRole = newRole;
        _selectedIndex = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Switched to ${newRole.replaceAll('_', ' ')} mode',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Role switching error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to switch role. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSwitchingRole = false;
        });
      }
    }
  }

  // DISPLAY ROLE NAMES
  String _formatRole(String role) {
    return role
        .split('_')
        .map(
          (word) =>
      word.isEmpty ? word : word[0].toUpperCase() + word.substring(1),
    )
        .join(' ');
  }

  // ROLE SWITCHING CONTROL
  Widget _buildRoleSwitcher() {
    if (_userRoles.length <= 1) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      enabled: !_isSwitchingRole,
      tooltip: 'Switch account role',
      onSelected: _switchRole,
      itemBuilder: (context) {
        return _userRoles.map((role) {
          return PopupMenuItem<String>(
            value: role,
            child: Row(
              children: [
                if (role == _activeRole)
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                  )
                else
                  const Icon(Icons.person_outline),
                const SizedBox(width: 10),
                Text(_formatRole(role)),
              ],
            ),
          );
        }).toList();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.swap_horiz),
            const SizedBox(width: 5),
            Text(_formatRole(_activeRole)),
          ],
        ),
      ),
    );
  }

  // BUILD NAVIGATION PAGES
  List<Widget> get _pages {
    List<Widget> pages;

    switch (_activeRole) {
      case 'tenant':
        pages = [
          const HomeScreen(),
          FavoritesScreen(),
          MessagesScreen(),
          const MyBookingsScreen(),
          const ProfileScreen(),
        ];
        break;

      case 'landlord':
      case 'agent':
        pages = [
          const HomeScreen(),
          const MyPropertiesScreen(),
          MessagesScreen(),
          InspectionRequestsScreen(),
          const ProfileScreen(),
        ];
        break;

      case 'hotel_owner':
        pages = [
          const HomeScreen(),
          FavoritesScreen(),
          MessagesScreen(),
          const HotelBookingsManagementScreen(),
          const ProfileScreen(),
        ];
        break;

      case 'admin':
        pages = [
          const HomeScreen(),
          FavoritesScreen(),
          MessagesScreen(),
          const HotelBookingsManagementScreen(),
          const ProfileScreen(),
        ];
        break;

      default:
        pages = [
          const HomeScreen(),
          FavoritesScreen(),
          MessagesScreen(),
          const HotelBookingsManagementScreen(),
          const ProfileScreen(),
        ];
    }

    if (_isAdminAccount) {
      pages.add(const AdminDashboardScreen());
    }

    return pages;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRoles) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('HomeLink'),
        centerTitle: false,
        actions: [
          _buildRoleSwitcher(),
        ],
      ),

      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),


      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: [
          if (_activeRole == 'landlord' || _activeRole == 'agent') ...[
            const BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.business),
              label: 'My Properties',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.chat),
              label: 'Messages',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month),
              label: 'Inspections',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ] else if (_activeRole == 'hotel_owner') ...[
            const BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.favorite),
              label: 'Favorites',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.chat),
              label: 'Messages',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.hotel),
              label: 'Hotel Bookings',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ] else ...[
            const BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.favorite),
              label: 'Favorites',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.chat),
              label: 'Messages',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month),
              label: 'Bookings',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],

          if (_isAdminAccount)
            const BottomNavigationBarItem(
              icon: Icon(Icons.admin_panel_settings),
              label: 'Admin',
            ),
        ],
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'user_management_screen.dart';
import 'property_management_screen.dart';
import 'hotel_verification_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Welcome, HomeLink Administrator',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Manage users, properties, hotels and platform activities.',
          ),
          const SizedBox(height: 20),

          ExpansionPanelList.radio(
            children: [
              ExpansionPanelRadio(
                value: 1,
                canTapOnHeader: true,
                headerBuilder: (context, isExpanded) {
                  return const ListTile(
                    leading: Icon(Icons.people),
                    title: Text('User Management'),
                  );
                },
                body: ListTile(
                  title: const Text('Manage Users'),
                  subtitle: const Text('Review and manage HomeLink users'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UserManagementScreen(),
                      ),
                    );
                  },
                ),
              ),

              ExpansionPanelRadio(
                value: 2,
                canTapOnHeader: true,
                headerBuilder: (context, isExpanded) {
                  return const ListTile(
                    leading: Icon(Icons.home_work),
                    title: Text('Property Management'),
                  );
                },
                body: Column(
                  children: [
                    _propertyOption(
                      context,
                      'Pending Properties',
                      'pending',
                    ),
                    _propertyOption(
                      context,
                      'Approved Properties',
                      'approved',
                    ),
                    _propertyOption(
                      context,
                      'Rejected Properties',
                      'rejected',
                    ),
                  ],
                ),
              ),

              ExpansionPanelRadio(
                value: 3,
                canTapOnHeader: true,
                headerBuilder: (context, isExpanded) {
                  return const ListTile(
                    leading: Icon(Icons.hotel),
                    title: Text('Hotel Verification'),
                  );
                },
                body: ListTile(
                  leading: const Icon(
                    Icons.verified_user,
                    color: Colors.blue,
                  ),
                  title: const Text('Manage Hotel Verification'),
                  subtitle: const Text(
                    'Review, approve or reject hotel applications.',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const HotelVerificationManagementScreen(),
                      ),
                    );
                  },
                ),
              ),

              ExpansionPanelRadio(
                value: 4,
                canTapOnHeader: true,
                headerBuilder: (context, isExpanded) {
                  return const ListTile(
                    leading: Icon(Icons.payments),
                    title: Text('Payments & Commission'),
                  );
                },
                body: const ListTile(
                  title: Text('Payment management'),
                  subtitle: Text('Payment monitoring will be added here.'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _propertyOption(
      BuildContext context,
      String title,
      String status,
      ) {
    return ListTile(
      leading: const Icon(Icons.arrow_right),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PropertyManagementScreen(status: status),
          ),
        );
      },
    );
  }
}

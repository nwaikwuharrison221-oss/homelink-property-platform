
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState
    extends State<UserManagementScreen> {

  String selectedFilter = 'pending';

  String formatRole(String role) {
    return role
        .split('_')
        .map((word) =>
    word.isEmpty
        ? word
        : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child:DropdownButtonFormField<String>(
              initialValue: selectedFilter,
              decoration: const InputDecoration(
                labelText: 'Application status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('Pending Applications'),
                ),
                DropdownMenuItem(
                  value: 'approved',
                  child: Text('Approved Applications'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('Rejected Applications'),
                ),
                DropdownMenuItem(
                  value: 'all',
                  child: Text('All Applications'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedFilter = value;
                  });
                }
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load users.'),
                  );
                }

                final users = snapshot.data?.docs ?? [];

                final filteredUsers = users.where((doc) {
                  final data = doc.data();
                  final status =
                      data['roleApprovalStatus']?.toString() ??
                          'not_applicable';

                  if (selectedFilter == 'all') {
                    return true;
                  }

                  return status == selectedFilter;
                }).toList();

                if (filteredUsers.isEmpty) {
                  return const Center(
                    child: Text('No applications found.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final doc = filteredUsers[index];
                    final data = doc.data();

                    final name =
                        data['fullName'] ?? 'Unknown User';
                    final email =
                        data['email'] ?? 'No email';
                    final requestedRole =
                        data['requestedRole'] ?? 'tenant';
                    final status =
                        data['roleApprovalStatus'] ??
                            'not_applicable';

                    final isPending = status == 'pending';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.toString(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(email.toString()),
                            const SizedBox(height: 8),
                            Text(
                              'Requested role: ${formatRole(requestedRole.toString())}',
                            ),
                            Text('Status: ${formatRole(status.toString())}'),

                            if (isPending) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Approval action will be connected next.',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Rejection action will be connected next.',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Reject'),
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
          ),
        ],
      ),
    );
  }
}

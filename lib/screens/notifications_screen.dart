
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get notifications =>
      _firestore.collection('notifications');

  // Create an in-app notification for a user.
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String relatedId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('You must be signed in to create a notification.');
    }

    await notifications.add({
      'userId': userId,
      'createdBy': currentUser.uid,
      'title': title,
      'message': message,
      'type': type,
      'relatedId': relatedId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Stream notifications belonging to a specific user.
  Stream<QuerySnapshot<Map<String, dynamic>>> getNotifications(
      String userId,
      ) {
    return notifications
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  // Mark a notification as read.
  Future<void> markAsRead(String notificationId) async {
    await notifications.doc(notificationId).update({
      'isRead': true,
    });
  }
}


class NotificationsScreen extends StatelessWidget {
  final String userId;

  const NotificationsScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final notificationService = NotificationService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: notificationService.getNotifications(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load notifications.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final notifications = snapshot.data?.docs ?? [];

          if (notifications.isEmpty) {
            return const Center(
              child: Text('You have no notifications yet.'),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final document = notifications[index];
              final data = document.data();
              final isRead = data['isRead'] == true;

              return ListTile(
                leading: Icon(
                  isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: isRead ? Colors.grey : Colors.blue,
                ),
                title: Text(
                  data['title'] ?? 'Notification',
                  style: TextStyle(
                    fontWeight:
                    isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                subtitle: Text(data['message'] ?? ''),
                trailing: isRead
                    ? null
                    : const Icon(
                  Icons.circle,
                  size: 10,
                  color: Colors.blue,
                ),
                onTap: () async {
                  if (!isRead) {
                    await notificationService.markAsRead(document.id);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}


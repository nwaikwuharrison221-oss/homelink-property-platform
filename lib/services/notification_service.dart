
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get notifications =>
      _firestore.collection('notifications');

  /// Create an in-app notification for a user.
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String relatedId,
  }) async {
    await notifications.add({
      'userId': userId,
      'title': title,
      'message': message,
      'type': type,
      'relatedId': relatedId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stream notifications belonging to a specific user.
  Stream<QuerySnapshot<Map<String, dynamic>>> getNotifications(
      String userId,
      ) {
    return notifications
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  /// Mark a notification as read.
  Future<void> markAsRead(String notificationId) async {
    await notifications.doc(notificationId).update({
      'isRead': true,
    });
  }
}

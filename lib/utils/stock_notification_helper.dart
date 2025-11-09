import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Helper function to notify all admin users when a product goes out of stock
Future<void> notifyAdminOutOfStock({
  required String productId,
  required String productName,
}) async {
  try {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    // 1. Get all admin users
    final QuerySnapshot adminUsers = await firestore
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .get();

    // 2. Create a notification for each admin user
    final batch = firestore.batch();
    for (var adminDoc in adminUsers.docs) {
      final adminId = adminDoc.id;
      final notificationRef = firestore.collection('notifications').doc();

      batch.set(notificationRef, {
        'userId': adminId,
        'title': 'Product Out of Stock',
        'body': '$productName is now out of stock. Please restock this item.',
        'productId': productId,
        'productName': productName,
        'type':
            'out_of_stock', // Add a type field to distinguish notification types
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    }

    // 3. Commit all notifications at once
    await batch.commit();
  } catch (e) {
    // Log error but don't throw - we don't want to break the order flow
    debugPrint('Error notifying admin about out of stock: $e');
  }
}

/// Helper function to notify all admin users when a user adds an out-of-stock item to wishlist
Future<void> notifyAdminWishlistOutOfStock({
  required String productId,
  required String productName,
  required String userId,
}) async {
  try {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    // 1. Get all admin users
    final QuerySnapshot adminUsers = await firestore
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .get();

    // 2. Get user email for the notification (optional, for better context)
    String userEmail = 'a user';
    try {
      final userDoc = await firestore.collection('users').doc(userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        userEmail = userDoc.data()!['email'] as String? ?? 'a user';
      }
    } catch (e) {
      debugPrint('Error fetching user email: $e');
    }

    // 3. Create a notification for each admin user
    final batch = firestore.batch();
    for (var adminDoc in adminUsers.docs) {
      final adminId = adminDoc.id;
      final notificationRef = firestore.collection('notifications').doc();

      batch.set(notificationRef, {
        'userId': adminId,
        'title': 'Product Restock Request',
        'body':
            '$userEmail added "$productName" to their wishlist, but it\'s out of stock. Please restock this item.',
        'productId': productId,
        'productName': productName,
        'type':
            'wishlist_out_of_stock', // Add a type field to distinguish notification types
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    }

    // 4. Commit all notifications at once
    await batch.commit();
  } catch (e) {
    // Log error but don't throw - we don't want to break the wishlist flow
    debugPrint('Error notifying admin about wishlist out of stock: $e');
  }
}

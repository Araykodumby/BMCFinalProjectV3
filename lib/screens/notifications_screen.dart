import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For formatting the date

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _useFallbackQuery = false;

  // Mark a single notification as read when user taps on it
  Future<void> _markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: _user == null
          ? const Center(child: Text('Please log in.'))
          : StreamBuilder<QuerySnapshot>(
              // 5. Get ALL notifications for this user, newest first
              // Try with orderBy first, fallback to simple query if index is missing
              stream: _useFallbackQuery
                  ? _firestore
                      .collection('notifications')
                      .where('userId', isEqualTo: _user!.uid)
                      .snapshots(includeMetadataChanges: false)
                  : _firestore
                  .collection('notifications')
                  .where('userId', isEqualTo: _user!.uid)
                  .orderBy('createdAt', descending: true)
                      .snapshots(includeMetadataChanges: false),
              
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                // Handle errors - if index is missing, use fallback query
                if (snapshot.hasError) {
                  debugPrint('Error loading notifications: ${snapshot.error}');
                  // If error is about missing index and we haven't tried fallback yet
                  if (!_useFallbackQuery && snapshot.error.toString().contains('index')) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      setState(() {
                        _useFallbackQuery = true;
                      });
                    });
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error loading notifications: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _useFallbackQuery = false; // Reset and retry
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('You have no notifications.'));
                }

                final docs = snapshot.data!.docs;
                
                // Sort by createdAt if using fallback query (no orderBy)
                final sortedDocs = _useFallbackQuery
                    ? () {
                        final list = List.from(docs);
                        list.sort((a, b) {
                          final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                          final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                          if (aTime == null && bTime == null) return 0;
                          if (aTime == null) return 1;
                          if (bTime == null) return -1;
                          return bTime.compareTo(aTime); // Descending order
                        });
                        return list;
                      }()
                    : docs;

                return ListView.builder(
                  itemCount: sortedDocs.length,
                  itemBuilder: (context, index) {
                    final doc = sortedDocs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final notificationId = doc.id;
                    final timestamp = (data['createdAt'] as Timestamp?);
                    final formattedDate = timestamp != null
                        ? DateFormat('MM/dd/yy hh:mm a').format(timestamp.toDate())
                        : '';
                    
                    // Check if this notification is unread
                    final bool isUnread = data['isRead'] == false;

                    return ListTile(
                      // Show a "new" icon if it's unread
                      leading: isUnread
                          ? const Icon(Icons.circle, color: Colors.deepPurple, size: 12)
                          : const Icon(Icons.circle_outlined, color: Colors.grey, size: 12),
                      title: Text(
                        data['title'] ?? 'No Title',
                        style: TextStyle(
                          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        '${data['body'] ?? ''}\n$formattedDate',
                      ),
                      isThreeLine: true,
                      // Mark as read when user taps on the notification
                      onTap: () {
                        if (isUnread) {
                          _markNotificationAsRead(notificationId);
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




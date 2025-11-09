import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  // 1. Get an instance of Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Track which orders are expanded
  final Set<String> _expandedOrders = <String>{};

  // 2. This is the function that updates the status in Firestore
  // 1. MODIFY this function to accept userId
  Future<void> _updateOrderStatus(String orderId, String newStatus, String userId) async {
    try {
      // 3. Find the document and update the 'status' field
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
      });

      // 3. --- ADD THIS NEW LOGIC ---
      //    Create a new notification document
      final shortOrderId = orderId.length > 8 ? '${orderId.substring(0, 8)}...' : orderId;
      await _firestore.collection('notifications').add({
        'userId': userId, // 4. The user this notification is for
        'title': 'Order Status Updated',
        'body': 'Your order (ID: $shortOrderId) status has been updated to "$newStatus".',
        'orderId': orderId,
        'type': 'order_status_update',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false, // 5. Mark it as unread
      });
      // --- END OF NEW LOGIC ---

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order status updated!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    }
  }

  // 4. This function shows the update dialog
  // 1. MODIFY this function to accept userId
  void _showStatusDialog(String orderId, String currentStatus, String userId) {
    showDialog(
      context: context, // This is the main screen's context
      // 1. RENAME this variable to 'dialogContext'
      builder: (BuildContext dialogContext) {
        // 5. A list of all possible statuses
        const statuses = ['Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];

        return AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min, // Make the dialog small
            children: statuses.map((status) {
              // 6. Create a button for each status
              return ListTile(
                title: Text(status),
                // 7. Show a checkmark next to the current status
                trailing: currentStatus == status ? const Icon(Icons.check) : null,
                onTap: () {
                  // 8. When tapped:
                  // 2. PASS userId to our update function
                  _updateOrderStatus(orderId, status, userId); // Call update
                  // 2. FIX: Use 'dialogContext' to pop
                  Navigator.of(dialogContext).pop(); // Close the dialog
                },
              );
            }).toList(),
          ),
          actions: <Widget>[
            TextButton(
              // 3. FIX: Use 'dialogContext' to pop here too
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
      ),
      // 1. Use a StreamBuilder to get all orders
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        // 2. This is our query
        stream: _firestore
            .collection('orders')
            .orderBy('createdAt', descending: true) // Newest first
            .snapshots(),
        builder: (BuildContext context, AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
          // 3. Handle all states: loading, error, empty
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No orders found.'));
          }

          // 4. We have the orders!
          final orders = snapshot.data!.docs;

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (BuildContext context, int index) {
              final order = orders[index];
              final orderData = order.data();

              // --- NULL-SAFE DATA HANDLING ---
              // This prevents crashes if data is missing
              final Timestamp? timestamp = orderData['createdAt'] as Timestamp?;
              final String formattedDate = timestamp != null
                  ? DateFormat('MM/dd/yyyy hh:mm a').format(timestamp.toDate())
                  : 'No date';

              final String status = orderData['status'] as String? ?? 'Unknown';
              final double totalPrice = (orderData['totalPrice'] as num? ?? 0.0).toDouble();
              final String formattedTotal = '₱${totalPrice.toStringAsFixed(2)}';
              final String userId = orderData['userId'] as String? ?? 'Unknown User';
              // --- END OF NULL-SAFE DATA HANDLING ---
              
              // Get items from order
              final List<dynamic> items = orderData['items'] as List<dynamic>? ?? [];
              final bool isExpanded = _expandedOrders.contains(order.id);
              
              // Status color
              Color statusColor = Colors.grey;
              if (status == 'Pending') {
                statusColor = Colors.orange;
              } else if (status == 'Processing') {
                statusColor = Colors.blue;
              } else if (status == 'Shipped') {
                statusColor = Colors.deepPurple;
              } else if (status == 'Delivered') {
                statusColor = Colors.green;
              } else if (status == 'Cancelled') {
                statusColor = Colors.red;
              }

              // 7. Build a Card for each order
              return Card(
                margin: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    ListTile(
                  title: Text(
                    'Order ID: ${order.id.length > 8 ? '${order.id.substring(0, 8)}...' : order.id}', // Show shortened doc ID
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  subtitle: Text(
                    'User: $userId\n'
                    'Total: $formattedTotal | Date: $formattedDate',
                  ),
                  isThreeLine: true,
                  // 8. Show the status with a colored chip
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Chip(
                    label: Text(
                      status,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                            backgroundColor: statusColor,
                          ),
                          IconButton(
                            icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                            onPressed: () {
                              setState(() {
                                if (isExpanded) {
                                  _expandedOrders.remove(order.id);
                                } else {
                                  _expandedOrders.add(order.id);
                                }
                              });
                            },
                            tooltip: isExpanded ? 'Hide items' : 'Show items',
                          ),
                        ],
                  ),
                  // 9. On tap, show our update dialog
                  // 3. PASS userId from the order data to our dialog
                  onTap: () {
                    _showStatusDialog(order.id, status, userId);
                  },
                    ),
                    // Expandable items section
                    if (isExpanded)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            const Text(
                              'Ordered Items:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            ...items.map((item) {
                              final itemMap = item as Map<String, dynamic>;
                              final String itemName = itemMap['name'] as String? ?? 'Unknown';
                              final double itemPrice = (itemMap['price'] as num? ?? 0.0).toDouble();
                              final int quantity = itemMap['quantity'] as int? ?? 0;
                              final String imageUrl = itemMap['imageUrl'] as String? ?? '';
                              
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  children: [
                                    // Product image
                                    imageUrl.isNotEmpty
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.network(
                                              imageUrl,
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.cover,
                                              loadingBuilder: (context, child, loadingProgress) {
                                                if (loadingProgress == null) {
                                                  return child;
                                                }
                                                return SizedBox(
                                                  width: 60,
                                                  height: 60,
                                                  child: Center(
                                                    child: CircularProgressIndicator(
                                                      value: loadingProgress.expectedTotalBytes != null
                                                          ? loadingProgress.cumulativeBytesLoaded /
                                                              loadingProgress.expectedTotalBytes!
                                                          : null,
                                                    ),
                                                  ),
                                                );
                                              },
                                              errorBuilder: (context, error, stackTrace) {
                                                return Container(
                                                  width: 60,
                                                  height: 60,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[300],
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Icon(
                                                    Icons.image_not_supported,
                                                    color: Colors.grey[600],
                                                  ),
                                                );
                                              },
                                            ),
                                          )
                                        : Container(
                                            width: 60,
                                            height: 60,
                                            decoration: BoxDecoration(
                                              color: Colors.grey[300],
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Icon(
                                              Icons.image_not_supported,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                    const SizedBox(width: 12),
                                    // Product details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            itemName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Qty: $quantity × ₱${itemPrice.toStringAsFixed(2)} = ₱${(itemPrice * quantity).toStringAsFixed(2)}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}


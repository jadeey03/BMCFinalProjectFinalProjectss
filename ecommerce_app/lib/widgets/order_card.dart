import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class OrderCard extends StatelessWidget {
  final Map<String, dynamic> orderData;

  const OrderCard({super.key, required this.orderData});

  @override
  Widget build(BuildContext context) {
    final Timestamp? timestamp = orderData['createdAt'];
    String formattedDate;

    if (timestamp != null) {
      formattedDate = DateFormat('MM/dd/yyyy - hh:mm a').format(timestamp.toDate());
    } else {
      formattedDate = 'Date not available';
    }

    // --- Start of Fix ---
    // 1. Get the price, handling both int and double from Firestore/API.
    final num totalPrice = orderData['totalPrice'] ?? 0; // Use 'num' to accept both int and double
    // 2. Convert to double and format it for display
    final String formattedPrice = totalPrice.toDouble().toStringAsFixed(2);
    // --- End of Fix ---

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: ListTile(
          // Use the safe formattedPrice variable here
          title: Text(
            'Total: ₱$formattedPrice',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          subtitle: Text(
            'Items: ${orderData['itemCount']}\n'
                'Status: ${orderData['status']}',
          ),
          trailing: Text(
            formattedDate,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}
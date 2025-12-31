import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CheckoutScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double totalAmount;

  const CheckoutScreen({
    super.key,
    required this.cartItems,
    required this.totalAmount,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _addressController = TextEditingController(text: '125 Lorem Ipsum');
  String _selectedPaymentMethod = 'card_2222';
  bool _isProcessing = false;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _sendOrderMessageToChat(String orderId) async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;


    await FirebaseFirestore.instance
        .collection('conversations')
        .doc(user.uid)
        .set({
      'userId': user.uid,
      'userName': user.displayName ?? user.email ?? 'Unknown User',
      'lastMessage': '🛍️ New order placed',
      'timestamp': FieldValue.serverTimestamp(),
      'unreadByAdmin': FieldValue.increment(1),
      'unreadByUser': 0,
    }, SetOptions(merge: true));


    await FirebaseFirestore.instance
        .collection('conversations')
        .doc(user.uid)
        .collection('messages')
        .add({
      'text': '🛍️ New order placed',
      'isAdmin': false,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      'orderRelated': true,
      'orderData': {
        'orderId': orderId,
        'items': widget.cartItems.map((item) => {
          'name': item['name'],
          'quantity': item['quantity'],
          'price': item['price'],
          'image': item['image'],
          'imageUrl': item['imageUrl'] ?? '',
        }).toList(),
        'totalAmount': widget.totalAmount,
        'deliveryAddress': _addressController.text,
        'paymentMethod': _selectedPaymentMethod,
      },
    });

    print('Order message sent to chat successfully');
  } catch (e) {
    print('Error sending order message to chat: $e');
  }
}

  Future<void> _placeOrder() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      // Get current timestamp
      final now = Timestamp.now();

      // Create order document
      final orderData = {
        'userId': user.uid,
        'userEmail': user.email ?? 'No email',
        'userName': user.displayName ?? user.email ?? 'Unknown User',
        'items': widget.cartItems.map((item) => {
          'productId': item['id'] ?? '',
          'name': item['name'] ?? 'Unknown',
          'price': item['price'] ?? 0,
          'quantity': item['quantity'] ?? 1,
          'image': item['image'] ?? '',
          'imageUrl': item['imageUrl'] ?? '',
        }).toList(),
        'totalAmount': widget.totalAmount,
        'deliveryAddress': _addressController.text,
        'paymentMethod': _selectedPaymentMethod,
        'status': 'confirmation', // Initial status
        'orderDate': FieldValue.serverTimestamp(),
        'statusHistory': [
          {
            'status': 'confirmation',
            'timestamp': now, // Use regular Timestamp instead of serverTimestamp
            'note': 'Order placed successfully'
          }
        ],
      };

      // Add to Firestore and get document reference
      final docRef = await FirebaseFirestore.instance.collection('orders').add(orderData);

      // Send order message to chat
      await _sendOrderMessageToChat(docRef.id);

      if (!mounted) return;

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Order Successful'),
          content: const Text('Your order has been placed successfully!'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to previous screen
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error placing order: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout', style: TextStyle(fontSize: 16)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Delivery Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('HOME ADDRESS', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.all(8),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            _buildPaymentOption('📧', 'test@gmail.com', 'email', false),
            const SizedBox(height: 8),
            _buildPaymentOption('💳', '**** **** 2222 4444', 'card_2222', true),
            const SizedBox(height: 8),
            _buildPaymentOption('💳', '**** **** 1111 2222', 'card_1111', false),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Amount:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('₱${widget.totalAmount.toStringAsFixed(2)}', 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.pink)),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _placeOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  disabledBackgroundColor: Colors.grey,
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Place Order', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String icon, String text, String methodId, bool defaultSelected) {
    final selected = _selectedPaymentMethod == methodId;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = methodId;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? Colors.green.shade50 : Colors.grey.shade100,
          border: Border.all(color: selected ? Colors.green : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Text(text),
            const Spacer(),
            if (selected) const Icon(Icons.check_circle, color: Colors.green),
          ],
        ),
      ),
    );
  }
}
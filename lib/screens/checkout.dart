import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final TextEditingController _addressController = TextEditingController();
  bool _isProcessing = false;
  bool _isLoadingAddress = true;
  
  // Payment type: 'full' or 'partial' (pay rest on delivery)
  String _paymentType = 'partial';
  
  static const double COMMITMENT_FEE = 75.0;
  static const double SHIPPING_FEE = 150.0;

  @override
  void initState() {
    super.initState();
    _loadUserAddress();
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadUserAddress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _isLoadingAddress = false;
          _addressController.text = '125 Lorem Ipsum'; // Fallback
        });
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data();
        final addressData = data?['address'] as Map<String, dynamic>?;
        
        if (addressData != null && addressData['completeAddress'] != null) {
          setState(() {
            _addressController.text = addressData['completeAddress'];
            _isLoadingAddress = false;
          });
        } else {
          // No address saved, show placeholder
          setState(() {
            _addressController.text = 'Please add your delivery address';
            _isLoadingAddress = false;
          });
        }
      } else {
        setState(() {
          _addressController.text = 'Please add your delivery address';
          _isLoadingAddress = false;
        });
      }
    } catch (e) {
      print('Error loading address: $e');
      setState(() {
        _addressController.text = 'Error loading address';
        _isLoadingAddress = false;
      });
    }
  }

  // Calculate amounts based on payment type
  double get subtotal => widget.totalAmount;
  double get shippingFee => SHIPPING_FEE;
  double get totalOrderAmount => subtotal + shippingFee;
  
  // For partial payment (commitment fee only now)
  double get amountToPayNow => _paymentType == 'full' 
      ? totalOrderAmount 
      : COMMITMENT_FEE;
  
  double get remainingBalance => _paymentType == 'full' 
      ? 0 
      : totalOrderAmount - COMMITMENT_FEE;

  Future<void> _sendOrderMessageToChat(String orderId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Create/update conversation with order data for admin to detect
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
        'hasNewOrder': false,
        'pendingOrderId': orderId,
      }, SetOptions(merge: true));

      // Send order message with all data for admin to see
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
        'orderId': orderId,
        'instructionsSent': true,
        'orderData': {
          'orderId': orderId,
          'items': widget.cartItems.map((item) => {
            'name': item['name'],
            'price': item['price'],
            'quantity': item['quantity'],
            'image': item['image'] ?? '',
            'imageUrl': item['imageUrl'] ?? '',
          }).toList(),
          'totalAmount': totalOrderAmount,
          'subtotal': subtotal,
          'shippingFee': shippingFee,
          'paymentType': _paymentType,
          'commitmentFee': _paymentType == 'partial' ? COMMITMENT_FEE : 0,
          'amountPaidNow': amountToPayNow,
          'remainingBalance': remainingBalance,
          'deliveryAddress': _addressController.text,
          'paymentMethod': 'GCash QRPH',
          'status': 'confirmation',
        },
      });

      // Build items list for payment message
      final itemsList = widget.cartItems.map((item) => 
        '• ${item['name']} x${item['quantity']} - ₱${((item['price'] as num) * (item['quantity'] as num)).toStringAsFixed(0)}'
      ).join('\n');

      // Build payment instructions message
      String paymentMessage = '''💳 PAYMENT INSTRUCTIONS

📱 GCash Number: 09974987333
👤 Account Name: Gerleen G.
💰 Amount to Pay Now: ₱${amountToPayNow.toStringAsFixed(0)}

━━━━━━━━━━━━━━━
📦 Order Summary:
$itemsList

📍 Delivery: ${_addressController.text}
━━━━━━━━━━━━━━━''';

      if (_paymentType == 'partial') {
        paymentMessage += '''


💡 COMMITMENT FEE PAYMENT
You chose to pay ₱${COMMITMENT_FEE.toStringAsFixed(0)} commitment fee now.

✅ This ₱${COMMITMENT_FEE.toStringAsFixed(0)} will be DEDUCTED from your total when you pay upon delivery.

📊 Payment Breakdown:
• Total Order: ₱${totalOrderAmount.toStringAsFixed(0)}
• Commitment Fee (Now): ₱${COMMITMENT_FEE.toStringAsFixed(0)}
• Balance on Delivery: ₱${remainingBalance.toStringAsFixed(0)}''';
      }

      paymentMessage += '''


━━━━━━━━━━━━━━━
⚠️ IMPORTANT:
After payment, please send a screenshot of your payment receipt here to verify your order.

Thank you for shopping with KUBO! 🛍️''';

      // Send automatic payment instructions message (as admin)
      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(user.uid)
          .collection('messages')
          .add({
        'senderId': 'admin',
        'text': paymentMessage,
        'timestamp': FieldValue.serverTimestamp(),
        'isAdmin': true,
        'read': false,
        'autoReply': true,
      });

      // Update conversation last message
      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(user.uid)
          .set({
        'lastMessage': '💳 Payment instructions sent',
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('Order and payment instructions sent to chat successfully');
    } catch (e) {
      print('Error sending order message to chat: $e');
    }
  }

  Future<void> _placeOrder() async {
    if (_isProcessing) return;

    // Validate address
    if (_addressController.text.trim().isEmpty || 
        _addressController.text == 'Please add your delivery address' ||
        _addressController.text == 'Error loading address') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a valid delivery address in your profile'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      final now = Timestamp.now();
      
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
        'subtotal': subtotal,
        'shippingFee': shippingFee,
        'totalAmount': totalOrderAmount,
        'paymentType': _paymentType,
        'commitmentFee': _paymentType == 'partial' ? COMMITMENT_FEE : 0,
        'amountPaidNow': amountToPayNow,
        'remainingBalance': remainingBalance,
        'deliveryAddress': _addressController.text,
        'paymentMethod': 'GCash QRPH',
        'status': 'confirmation',
        'paymentStatus': 'pending',
        'paymentProofUploaded': false,
        'orderDate': FieldValue.serverTimestamp(),
        'statusHistory': [
          {
            'status': 'confirmation',
            'timestamp': now,
            'note': _paymentType == 'full' 
                ? 'Order placed, awaiting full payment confirmation'
                : 'Order placed, awaiting commitment fee payment'
          }
        ],
      };

      final docRef = await FirebaseFirestore.instance
          .collection('orders')
          .add(orderData);
      
      final orderId = docRef.id;

      // Send order details to chat for admin
      await _sendOrderMessageToChat(orderId);

      if (!mounted) return;

      // Pop back to MainScreen and signal to switch to Chat tab
      Navigator.of(context).pop('goToChat');

    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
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
      body: _isLoadingAddress
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Delivery Address
                    const Text('Delivery Address', 
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('HOME ADDRESS', 
                                style: TextStyle(fontWeight: FontWeight.bold)),
                              TextButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please update your address in Profile > Delivery Address'),
                                      duration: Duration(seconds: 3),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text('Edit'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              _addressController.text,
                              style: TextStyle(
                                fontSize: 14,
                                color: _addressController.text == 'Please add your delivery address' ||
                                       _addressController.text == 'Error loading address'
                                    ? Colors.red
                                    : Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Payment Type Selection
                    const Text('How would you like to pay?', 
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    
                    // Pay Fully Option
                    _buildPaymentTypeOption(
                      title: 'Pay Fully Now',
                      subtitle: 'Pay the entire amount upfront',
                      icon: Icons.payments,
                      value: 'full',
                      color: Colors.green,
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Pay Rest on Delivery Option
                    _buildPaymentTypeOption(
                      title: 'Pay Rest on Delivery',
                      subtitle: 'Pay commitment fee now, rest upon delivery',
                      icon: Icons.local_shipping,
                      value: 'partial',
                      color: Colors.orange,
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Commitment Fee Info (only shows when partial is selected)
                    if (_paymentType == 'partial')
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Commitment Fee',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '💰 A ₱75 commitment fee is required to reserve your order.',
                              style: TextStyle(fontSize: 13, height: 1.5),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '✅ This fee will be DEDUCTED from your total amount when you pay the remaining balance upon delivery.',
                              style: TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Order:', style: TextStyle(fontSize: 13)),
                                  Text('₱${totalOrderAmount.toStringAsFixed(2)}', 
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Less Commitment Fee:', style: TextStyle(fontSize: 13)),
                                  Text('-₱${COMMITMENT_FEE.toStringAsFixed(2)}', 
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Pay on Delivery:', 
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                  Text('₱${remainingBalance.toStringAsFixed(2)}', 
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    const SizedBox(height: 20),
                    
                    // Payment Details
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.qr_code_2, color: Colors.blue, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Payment Details',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildInfoRow('GCash Number:', '09974987333'),
                          _buildInfoRow('Account Name:', 'Gerleen G.'),
                          const Divider(height: 24),
                          const Text(
                            '📸 Payment Proof Required',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'After making your payment, please take a screenshot of your payment receipt and send it via chat.',
                            style: TextStyle(fontSize: 12, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Price Breakdown
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        children: [
                          _buildPriceRow('Subtotal', subtotal),
                          const SizedBox(height: 8),
                          _buildPriceRow('Shipping Fee', shippingFee),
                          const Divider(height: 24, thickness: 1),
                          _buildPriceRow('Total Order', totalOrderAmount),
                          if (_paymentType == 'partial') ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Commitment Fee Deduction', 
                                  style: TextStyle(fontSize: 13, color: Colors.green)),
                                Text('-₱${COMMITMENT_FEE.toStringAsFixed(2)}', 
                                  style: const TextStyle(fontSize: 13, color: Colors.green, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                          const Divider(height: 24, thickness: 1.5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _paymentType == 'full' ? 'Total to Pay:' : 'Pay Now (Commitment):',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '₱${amountToPayNow.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22,
                                  color: _paymentType == 'full' ? Colors.pink : Colors.orange,
                                ),
                              ),
                            ],
                          ),
                          if (_paymentType == 'partial') ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '💵 Pay on Delivery:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '₱${remainingBalance.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Checkout Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isProcessing ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _paymentType == 'full' ? Colors.green : Colors.orange,
                          disabledBackgroundColor: Colors.grey,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                            : Text(
                                _paymentType == 'full' 
                                    ? 'Pay ₱${totalOrderAmount.toStringAsFixed(0)} Now'
                                    : 'Pay ₱${COMMITMENT_FEE.toStringAsFixed(0)} Commitment Fee',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPaymentTypeOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    required Color color,
  }) {
    final isSelected = _paymentType == value;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _paymentType = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.white,
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? color.withOpacity(0.2) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? color : Colors.grey,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: color, size: 24)
            else
              Icon(Icons.radio_button_unchecked, color: Colors.grey.shade400, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14),
        ),
        Text(
          '₱${amount.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
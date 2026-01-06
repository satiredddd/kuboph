import 'package:flutter/material.dart';
import '../models/product.dart';
import 'checkout.dart';

class CartPage extends StatelessWidget {
  final List<Product> cart;
  final Function(String, int) onUpdateQuantity; 
  final Function(String) onRemoveFromCart;
  final VoidCallback? onGoToChat;

  const CartPage({
    super.key,
    required this.cart,
    required this.onUpdateQuantity,
    required this.onRemoveFromCart,
    this.onGoToChat,
  });

  @override
  Widget build(BuildContext context) {
    if (cart.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🛒', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text('Your cart is empty', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      );
    }

    final subtotal = cart.fold<double>(0, (sum, item) => sum + (item.price * item.quantity));
    const shipping = 120.0;
    final total = subtotal + shipping;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: cart.length,
            itemBuilder: (context, index) {
              final item = cart[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      item.image.startsWith('assets/') 
                        ? Image.asset(item.image, width: 60, height: 60, fit: BoxFit.cover)
                        : Text(item.image, style: const TextStyle(fontSize: 40)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(item.company, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => onUpdateQuantity(item.id, -1),
                                  iconSize: 20,
                                ),
                                Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => onUpdateQuantity(item.id, 1),
                                  iconSize: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => onRemoveFromCart(item.id),
                          ),
                          Text('₱${item.price * item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Subtotal'),
                  Text('₱${subtotal.toStringAsFixed(2)}'),
                ]),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Shipping'),
                  Text('₱${shipping.toStringAsFixed(2)}'),
                ]),
                const Divider(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('₱${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                // Navigate to checkout and handle result
                final result = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CheckoutScreen(
                      cartItems: cart.map((product) => {
                        'id': product.id.toString(),
                        'name': product.name,
                        'price': product.price,
                        'quantity': product.quantity,
                        'image': product.image,
                        'imageUrl': product.imageUrl ?? '',
                      }).toList(),
                      totalAmount: total, // Total includes shipping
                    ),
                  ),
                );
                
                // If checkout completed and returned 'goToChat', switch to chat tab
                if (result == 'goToChat' && onGoToChat != null) {
                  onGoToChat!();
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Checkout', style: TextStyle(color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }
}
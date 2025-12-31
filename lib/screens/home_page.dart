import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product.dart';
import 'product_detail.dart';

class HomePage extends StatefulWidget {
  final List<Product> products;
  final Function(Product) onAddToCart;

  const HomePage({
    super.key,
    required this.products,
    required this.onAddToCart,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedCategoryId = 0; // 0 = All
  Map<String, dynamic>? customerData; // Customer's own data for header
  bool isLoadingCustomer = true;

  @override
  void initState() {
    super.initState();
    _loadCustomerData();
  }

  // Load the logged-in customer's data (for top header)
  Future<void> _loadCustomerData() async {
    setState(() {
      isLoadingCustomer = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists && mounted) {
          setState(() {
            customerData = userDoc.data();
            isLoadingCustomer = false;
          });
        } else if (mounted) {
          setState(() {
            customerData = {
              'displayName': user.displayName ?? user.email?.split('@')[0] ?? 'User',
              'email': user.email ?? '',
              'profilePicture': user.photoURL ?? '',
            };
            isLoadingCustomer = false;
          });
        }
      } else if (mounted) {
        setState(() {
          isLoadingCustomer = false;
        });
      }
    } catch (e) {
      print('Error loading customer data: $e');
      if (mounted) {
        setState(() {
          isLoadingCustomer = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredProducts = selectedCategoryId == 0
        ? widget.products
        : widget.products.where((p) => p.categoryId == selectedCategoryId).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildUserHeader(), // Customer's header
          _buildCategories(),
          if (widget.products.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No products available',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Add products from the admin panel',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else if (filteredProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40.0),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.search_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'No products in this category',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try selecting a different category',
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            const SizedBox(height: 16),
            _buildProductSection(context, 'All Products', filteredProducts),
            if (filteredProducts.length > 4)
              _buildProductSection(
                context,
                'Recently Added',
                filteredProducts.take(4).toList(),
              ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  // Top header shows CUSTOMER's info
  Widget _buildUserHeader() {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = customerData?['displayName']?.toString() ?? 
                       user?.displayName ?? 
                       user?.email?.split('@')[0] ?? 
                       'User';

    return Container(
      color: const Color(0xFF8B7355),
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // Customer Profile Picture
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                color: Colors.white,
              ),
              child: ClipOval(
                child: isLoadingCustomer
                    ? const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF8B7355),
                          ),
                        ),
                      )
                    : (customerData?['profilePicture'] != null && 
                       customerData!['profilePicture'].toString().isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: customerData!['profilePicture'],
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[300],
                              child: const Icon(Icons.person, color: Colors.grey),
                            ),
                          )
                        : Container(
                            color: Colors.grey[300],
                            child: Center(
                              child: Text(
                                displayName.substring(0, 1).toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF8B7355),
                                ),
                              ),
                            ),
                          ),
              ),
            ),
            const SizedBox(width: 12),
            // Customer Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello,',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    isLoadingCustomer ? 'Loading...' : displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Refresh button
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () {
                _loadCustomerData();
              },
              tooltip: 'Refresh',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    final categories = [
      {'id': 0, 'name': 'All', 'icon': '🏠'},
      {'id': 1, 'name': 'Chair', 'icon': '🪑'},
      {'id': 2, 'name': 'Table', 'icon': '🪵'},
      {'id': 3, 'name': 'Sofa', 'icon': '🛋️'},
      {'id': 4, 'name': 'Cabinet', 'icon': '🚪'},
      {'id': 5, 'name': 'Bed', 'icon': '🛏️'},
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CATEGORIES',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = selectedCategoryId == category['id'];
                
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedCategoryId = category['id'] as int;
                      });
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF8B7355)
                                  : Colors.grey.shade300,
                              width: isSelected ? 3 : 2,
                            ),
                            color: isSelected
                                ? const Color(0xFF8B7355).withOpacity(0.1)
                                : Colors.transparent,
                          ),
                          child: Center(
                            child: Text(
                              category['icon'] as String,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          category['name'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? const Color(0xFF8B7355) : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductSection(
    BuildContext context,
    String title,
    List<Product> productList,
  ) {
    if (productList.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (productList.length > 4)
                TextButton(
                  onPressed: () {},
                  child: const Text('View All'),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: productList.length,
            itemBuilder: (context, index) {
              return _buildProductCard(context, productList[index], index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, Product product, int index) {
    final gradients = [
      [const Color(0xFF8B7355), const Color(0xFF5D4E37)],
      [const Color(0xFF4A4A4A), const Color(0xFF2C2C2C)],
      [const Color(0xFF6B8E23), const Color(0xFF556B2F)],
      [const Color(0xFF8B4513), const Color(0xFF654321)],
    ];
    final gradient = gradients[index % gradients.length];

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(
              product: product,
              onAddToCart: () => widget.onAddToCart(product),
            ),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: _buildProductImage(product),
            ),
            const SizedBox(height: 8),
            Text(
              product.company,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
            Text(
              product.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 12),
                Text(
                  ' ${product.rating}',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '₱${product.price.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (product.stock < 6)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Only ${product.stock} left',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(Product product) {
    if (product.imageUrl != null && 
        product.imageUrl!.isNotEmpty && 
        Uri.tryParse(product.imageUrl!) != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: product.imageUrl!,
          height: 110,
          width: 110,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            height: 110,
            width: 110,
            color: Colors.white.withOpacity(0.1),
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          ),
          errorWidget: (context, url, error) {
            return Text(
              product.image.startsWith('assets/') ? '📦' : product.image,
              style: const TextStyle(fontSize: 48),
            );
          },
        ),
      );
    }
    
    if (product.image.startsWith('assets/')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          product.image,
          height: 60,
          width: 60,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Text('📦', style: TextStyle(fontSize: 48));
          },
        ),
      );
    }
    
    return Text(
      product.image,
      style: const TextStyle(fontSize: 48),
    );
  }
}
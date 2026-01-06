import 'package:flutter/material.dart';
import 'dart:async';
import '../models/product.dart';
import '../services/firebase_product_service.dart';
import '../screens/home_page.dart';
import '../screens/cart_page.dart';
import '../screens/ar_page.dart';
import '../screens/chat_page.dart';
import '../screens/profile_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  List<Product> _products = [];
  final List<Product> _cart = [];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<List<Product>>? _productsSubscription;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _productsSubscription?.cancel();
    super.dispose();
  }

  /// Load products from Firebase with real-time updates
  void _loadProducts() {
    try {
      print('Setting up Firebase real-time listener...');
      
      _productsSubscription = FirebaseProductService.getProductsStream().listen(
        (products) {
          print('Received ${products.length} products from Firebase');
          
          if (mounted) {
            setState(() {
              _products = products;
              _isLoading = false;
              _errorMessage = null;
            });
          }
        },
        onError: (error) {
          print('Error in products stream: $error');
          
          if (mounted) {
            setState(() {
              _errorMessage = error.toString();
              _isLoading = false;
            });
            
            _showSnackBar('Error loading products: $error', isError: true);
          }
        },
      );
    } catch (e) {
      print('Error setting up Firebase listener: $e');
      
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// Manual refresh
  Future<void> _refreshProducts() async {
    try {
      print('Manually refreshing products...');
      final products = await FirebaseProductService.fetchProducts();
      
      if (mounted) {
        setState(() {
          _products = products;
          _errorMessage = null;
        });
        
        _showSnackBar('Products refreshed successfully');
      }
    } catch (e) {
      print('Error refreshing products: $e');
      _showSnackBar('Failed to refresh: $e', isError: true);
    }
  }

  /// Add product to cart
  void _addToCart(Product product) {
    if (product.stock <= 0) {
      _showSnackBar('${product.name} is out of stock', isError: true);
      return;
    }

    setState(() {
      final existingIndex = _cart.indexWhere((item) => item.id == product.id);
      
      if (existingIndex >= 0) {
        if (_cart[existingIndex].quantity < product.stock) {
          _cart[existingIndex].quantity++;
        } else {
          _showSnackBar('Cannot add more - only ${product.stock} in stock', isError: true);
          return;
        }
      } else {
        _cart.add(Product.fromProduct(product, quantity: 1));
      }
    });

    _showSnackBar('${product.name} added to cart');
  }

  /// Update cart item quantity
  void _updateQuantity(String productId, int change) {
    setState(() {
      final index = _cart.indexWhere((item) => item.id == productId);
      if (index >= 0) {
        final newQuantity = _cart[index].quantity + change;
        
        if (newQuantity <= 0) {
          final productName = _cart[index].name;
          _cart.removeAt(index);
          _showSnackBar('$productName removed from cart');
        } else if (newQuantity <= _cart[index].stock) {
          _cart[index].quantity = newQuantity;
        } else {
          _showSnackBar('Cannot add more - only ${_cart[index].stock} in stock', isError: true);
        }
      }
    });
  }

  /// Remove item from cart
  void _removeFromCart(String productId) {
    setState(() {
      final product = _cart.firstWhere((item) => item.id == productId);
      _cart.removeWhere((item) => item.id == productId);
      _showSnackBar('${product.name} removed from cart');
    });
  }

  /// Show snackbar message
  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : null,
          duration: Duration(seconds: isError ? 3 : 2),
          action: isError
              ? SnackBarAction(
                  label: 'OK',
                  textColor: Colors.white,
                  onPressed: () {},
                )
              : null,
        ),
      );
    }
  }

  /// Navigate to AR view for a specific product
  void _openARView(Product? product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ARPage(
          modelUrl: null, // You can add modelUrl field to Product model later
        ),
      ),
    );
  }

  /// Handle bottom navigation bar tap
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(44), // Smaller height (default is 56)
        child: AppBar(
          title: Text(
            _getAppBarTitle(),
            style: const TextStyle(fontSize: 16), // Smaller font
          ),
          backgroundColor: const Color(0xFFEAE4D5),
          foregroundColor: Colors.black,
          elevation: 0,
          actions: _buildAppBarActions(),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.view_in_ar_outlined),
            activeIcon: Icon(Icons.view_in_ar),
            label: 'AR View',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Cart',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF8B7355),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        onTap: _onItemTapped,
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Kubo PH';
      case 1:
        return 'AR View';
      case 2:
        return 'Cart (${_cart.length})';
      case 3:
        return 'Support Chat';
      case 4:
        return 'Profile';
      default:
        return 'Kubo PH';
    }
  }

  List<Widget> _buildAppBarActions() {
    // Don't show actions on Chat and Profile pages
    if (_selectedIndex == 3 || _selectedIndex == 4) {
      return [];
    }

    return [
      // Cart badge (show on all pages except cart)
      if (_selectedIndex != 2)
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.shopping_cart_outlined),
              iconSize: 20, // Smaller icon
              onPressed: () => setState(() => _selectedIndex = 2),
            ),
            if (_cart.isNotEmpty)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    '${_cart.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      // Refresh button (only on home page)
      if (_selectedIndex == 0 && !_isLoading)
        IconButton(
          icon: const Icon(Icons.refresh),
          iconSize: 20, // Smaller icon
          onPressed: _refreshProducts,
        ),
    ];
  }

  Widget _buildBody() {
    // Show loading only on home page initial load
    if (_isLoading && _products.isEmpty && _selectedIndex == 0) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B7355)),
            ),
            SizedBox(height: 16),
            Text('Loading products from Firebase...'),
          ],
        ),
      );
    }

    // Show error only on home page
    if (_errorMessage != null && _products.isEmpty && _selectedIndex == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 64,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              const Text(
                'Connection Error',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });
                  _loadProducts();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry Connection'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B7355),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show selected page
    switch (_selectedIndex) {
      case 0: // Home
        return RefreshIndicator(
          onRefresh: _refreshProducts,
          color: const Color(0xFF8B7355),
          child: HomePage(
            products: _products,
            onAddToCart: _addToCart,
          ),
        );
      case 1: // AR View
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.view_in_ar,
                size: 80,
                color: Color(0xFF8B7355),
              ),
              const SizedBox(height: 24),
              const Text(
                'AR View',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'View products in your space using augmented reality',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => _openARView(null), // Open AR without specific product
                icon: const Icon(Icons.camera_alt),
                label: const Text('Start AR Experience'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B7355),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        );
      case 2: // Cart
        return CartPage(
          cart: _cart,
          onUpdateQuantity: (id, change) => _updateQuantity(id.toString(), change),
          onRemoveFromCart: (id) => _removeFromCart(id.toString()),
          onGoToChat: () {
            // Clear cart and switch to chat tab after successful checkout
            setState(() {
              _cart.clear();
              _selectedIndex = 3; // Chat tab
            });
          },
        );
      case 3: // Chat
        return const ChatPage();
      case 4: // Profile
        return const ProfilePage();
      default:
        return const SizedBox.shrink();
    }
  }
}
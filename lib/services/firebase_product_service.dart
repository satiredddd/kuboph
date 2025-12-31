import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class FirebaseProductService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'products';

  /// Get real-time stream of all products
  static Stream<List<Product>> getProductsStream() {
    return _firestore
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        try {
          return Product.fromFirestore(doc.id, doc.data());
        } catch (e) {
          print('Error parsing product ${doc.id}: $e');
          return null;
        }
      }).whereType<Product>().toList();
    });
  }

  /// Get products by category (real-time)
  static Stream<List<Product>> getProductsByCategoryStream(int categoryId) {
    return _firestore
        .collection(_collectionName)
        .where('categoryId', isEqualTo: categoryId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        try {
          return Product.fromFirestore(doc.id, doc.data());
        } catch (e) {
          print('Error parsing product ${doc.id}: $e');
          return null;
        }
      }).whereType<Product>().toList();
    });
  }

  /// Fetch all products once (no real-time updates)
  static Future<List<Product>> fetchProducts() async {
    try {
      print('Fetching products from Firebase...');
      
      final snapshot = await _firestore
          .collection(_collectionName)
          .orderBy('createdAt', descending: true)
          .get();

      final products = snapshot.docs.map((doc) {
        try {
          return Product.fromFirestore(doc.id, doc.data());
        } catch (e) {
          print('Error parsing product ${doc.id}: $e');
          return null;
        }
      }).whereType<Product>().toList();

      print('Successfully loaded ${products.length} products from Firebase');
      return products;
    } catch (e) {
      print('Error fetching products: $e');
      
      if (e.toString().contains('PERMISSION_DENIED')) {
        throw Exception('Permission denied. Check Firebase security rules.');
      } else if (e.toString().contains('UNAVAILABLE')) {
        throw Exception('Firebase is unavailable. Check internet connection.');
      }
      
      throw Exception('Failed to load products: $e');
    }
  }

  /// Fetch single product by ID
  static Future<Product?> fetchProductById(String id) async {
    try {
      final doc = await _firestore.collection(_collectionName).doc(id).get();
      
      if (doc.exists && doc.data() != null) {
        return Product.fromFirestore(doc.id, doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error fetching product $id: $e');
      return null;
    }
  }

  /// Add new product (Admin only)
  static Future<String> addProduct(Product product) async {
    try {
      final docRef = await _firestore
          .collection(_collectionName)
          .add(product.toFirestore());
      
      print('Product added with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('Error adding product: $e');
      throw Exception('Failed to add product: $e');
    }
  }

  /// Update existing product (Admin only)
  static Future<void> updateProduct(String id, Product product) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(id)
          .update(product.toFirestore());
      
      print('Product $id updated successfully');
    } catch (e) {
      print('Error updating product: $e');
      throw Exception('Failed to update product: $e');
    }
  }

  /// Delete product (Admin only)
  static Future<void> deleteProduct(String id) async {
    try {
      await _firestore.collection(_collectionName).doc(id).delete();
      print('Product $id deleted successfully');
    } catch (e) {
      print('Error deleting product: $e');
      throw Exception('Failed to delete product: $e');
    }
  }

  /// Search products by name or company
  static Future<List<Product>> searchProducts(String query) async {
    try {
      final snapshot = await _firestore.collection(_collectionName).get();
      
      final products = snapshot.docs
          .map((doc) => Product.fromFirestore(doc.id, doc.data()))
          .where((product) =>
              product.name.toLowerCase().contains(query.toLowerCase()) ||
              product.company.toLowerCase().contains(query.toLowerCase()))
          .toList();
      
      return products;
    } catch (e) {
      print('Error searching products: $e');
      return [];
    }
  }

  /// Get low stock products (stock < 5)
  static Future<List<Product>> getLowStockProducts() async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('stock', isLessThan: 5)
          .get();

      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc.id, doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching low stock products: $e');
      return [];
    }
  }
}
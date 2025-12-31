class Product {
  final String id; // Changed to String for Firestore doc ID
  final String name;
  final String company;
  final double price;
  final String image; // Emoji fallback
  final String? imageUrl; // Cloudinary URL
  final String? imagePath; // Cloudinary public_id
  final double rating;
  final int stock;
  int quantity; // For cart

  final int categoryId;
  final String? material;
  final String? dimensions;
  final String? warranty;
  final List<String>? colors;
  final String? description;
  final String? createdAt;
  final String? updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.company,
    required this.price,
    required this.image,
    this.imageUrl,
    this.imagePath,
    required this.rating,
    required this.stock,
    this.quantity = 0,
    required this.categoryId,
    this.material,
    this.dimensions,
    this.warranty,
    this.colors,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  /// Create Product from Firestore document
  factory Product.fromFirestore(String docId, Map<String, dynamic> data) {
    return Product(
      id: docId,
      name: data['name'] ?? '',
      company: data['company'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      image: data['image'] ?? '📦',
      imageUrl: data['imageUrl'],
      imagePath: data['imagePath'],
      rating: (data['rating'] ?? 0).toDouble(),
      stock: data['stock'] ?? 0,
      quantity: data['quantity'] ?? 0,
      categoryId: data['categoryId'] ?? 1,
      material: data['material'],
      dimensions: data['dimensions'],
      warranty: data['warranty'],
      colors: data['colors'] != null 
          ? List<String>.from(data['colors']) 
          : null,
      description: data['description'],
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  /// Convert Product to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'company': company,
      'price': price,
      'image': image,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'rating': rating,
      'stock': stock,
      'categoryId': categoryId,
      'material': material,
      'dimensions': dimensions,
      'warranty': warranty,
      'colors': colors,
      'description': description,
      'createdAt': createdAt ?? DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  /// Create a copy with updated quantity (for cart)
  factory Product.fromProduct(Product product, {required int quantity}) {
    return Product(
      id: product.id,
      name: product.name,
      company: product.company,
      price: product.price,
      image: product.image,
      imageUrl: product.imageUrl,
      imagePath: product.imagePath,
      rating: product.rating,
      stock: product.stock,
      quantity: quantity,
      categoryId: product.categoryId,
      material: product.material,
      dimensions: product.dimensions,
      warranty: product.warranty,
      colors: product.colors,
      description: product.description,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
  }

  /// Create a copy with modifications
  Product copyWith({
    String? id,
    String? name,
    String? company,
    double? price,
    String? image,
    String? imageUrl,
    String? imagePath,
    double? rating,
    int? stock,
    int? quantity,
    int? categoryId,
    String? material,
    String? dimensions,
    String? warranty,
    List<String>? colors,
    String? description,
    String? createdAt,
    String? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      company: company ?? this.company,
      price: price ?? this.price,
      image: image ?? this.image,
      imageUrl: imageUrl ?? this.imageUrl,
      imagePath: imagePath ?? this.imagePath,
      rating: rating ?? this.rating,
      stock: stock ?? this.stock,
      quantity: quantity ?? this.quantity,
      categoryId: categoryId ?? this.categoryId,
      material: material ?? this.material,
      dimensions: dimensions ?? this.dimensions,
      warranty: warranty ?? this.warranty,
      colors: colors ?? this.colors,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
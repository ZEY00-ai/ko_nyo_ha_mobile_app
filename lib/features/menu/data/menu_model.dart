class MenuModel {
  final String? id;
  final String name;
  final String description;
  final String category;
  final String jenis;
  final String? categoryDetail;
  final int price;
  final double? originalPrice;
  final String? imageUrl;
  final double? rating;
  final int? reviewCount;
  final String? badge;
  final bool isAvailable;

  const MenuModel({
    this.id,
    required this.name,
    this.description = '',
    required this.category,
    this.jenis = '',
    this.categoryDetail,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    this.rating,
    this.reviewCount,
    this.badge,
    this.isAvailable = true,
  });

  // Mengubah data dari Supabase menjadi object MenuModel
  factory MenuModel.fromJson(Map<String, dynamic> json) {
    final rawAvail = json['is_available'];
    final isAvailable =
        rawAvail == null ? true : (rawAvail == true || rawAvail == 1);

    return MenuModel(
      id: json['id']?.toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      jenis: (json['jenis'] ?? '').toString(),
      categoryDetail: json['category_detail']?.toString(),
      price: (json['price'] as num?)?.toInt() ?? 0,
      originalPrice: (json['original_price'] as num?)?.toDouble(),
      imageUrl: json['image_url']?.toString(),
      rating: (json['rating'] as num?)?.toDouble(),
      reviewCount: (json['review_count'] as num?)?.toInt(),
      badge: json['badge']?.toString(),
      isAvailable: isAvailable,
    );
  }

  // Mengubah object MenuModel menjadi data untuk Supabase
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'jenis': jenis,
      'price': price,
      'image_url': imageUrl,
      'is_available': isAvailable,
    };
  }

  // Membuat salinan menu dengan perubahan tertentu
  MenuModel copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    String? jenis,
    String? categoryDetail,
    int? price,
    double? originalPrice,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    String? badge,
    bool? isAvailable,
  }) {
    return MenuModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      jenis: jenis ?? this.jenis,
      categoryDetail: categoryDetail ?? this.categoryDetail,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      badge: badge ?? this.badge,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  // Tabel belum punya kolom hpp, jadi HPP diestimasi 42% dari harga.
  int get effectiveHpp => (price * 0.42).round();

  int get profit => price - effectiveHpp;

  double get margin => price <= 0 ? 0 : profit / price * 100;
}

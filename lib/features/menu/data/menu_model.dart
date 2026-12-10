class MenuModel {
  final int? id;
  final String? externalId;
  final String name;
  final String description;
  final double price;
  final double? originalPrice;
  final String? imageUrl;
  final String category;
  final String? jenis;
  final String? categoryDetail;
  final double? rating;
  final int? reviewCount;
  final String? badge;
  final bool isAvailable;

  const MenuModel({
    this.id,
    this.externalId,
    required this.name,
    required this.description,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    required this.category,
    this.jenis,
    this.categoryDetail,
    this.rating,
    this.reviewCount,
    this.badge,
    this.isAvailable = true,
  });

  // Mengubah data dari Supabase menjadi object MenuModel
  factory MenuModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : (rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? ''));
    final rawAvail = json['is_available'];
    final isAvailable =
        rawAvail == null ? true : (rawAvail == true || rawAvail == 1);

    return MenuModel(
      id: parsedId,
      externalId: rawId?.toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (json['original_price'] as num?)?.toDouble(),
      imageUrl: json['image_url']?.toString(),
      category: (json['category'] ?? '').toString(),
      jenis: json['jenis']?.toString(),
      categoryDetail: json['category_detail']?.toString(),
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
      'description': description,
      'price': price,
      'image_url': imageUrl,
      'category': category,
      'is_available': isAvailable,
    };
  }

  // Membuat salinan menu dengan perubahan tertentu
  MenuModel copyWith({
    int? id,
    String? externalId,
    String? name,
    String? description,
    double? price,
    double? originalPrice,
    String? imageUrl,
    String? category,
    String? jenis,
    String? categoryDetail,
    double? rating,
    int? reviewCount,
    String? badge,
    bool? isAvailable,
  }) {
    return MenuModel(
      id: id ?? this.id,
      externalId: externalId ?? this.externalId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      jenis: jenis ?? this.jenis,
      categoryDetail: categoryDetail ?? this.categoryDetail,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      badge: badge ?? this.badge,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}

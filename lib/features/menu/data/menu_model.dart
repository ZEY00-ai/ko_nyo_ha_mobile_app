class MenuModel {
  final String? id;
  final String name;
  final String category;
  final String jenis;
  final int price;
  final String? imageUrl;
  final bool isAvailable;

  const MenuModel({
    this.id,
    required this.name,
    required this.category,
    this.jenis = '',
    required this.price,
    this.imageUrl,
    this.isAvailable = true,
  });

  // Mengubah data dari Supabase menjadi object MenuModel
  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: json['id'] as String?,
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      jenis: json['jenis'] ?? '',
      price: (json['price'] as num).toInt(),
      imageUrl: json['image_url'],
      isAvailable: json['is_available'] ?? true,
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
    String? category,
    String? jenis,
    int? price,
    String? imageUrl,
    bool? isAvailable,
  }) {
    return MenuModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      jenis: jenis ?? this.jenis,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  // Tabel belum punya kolom hpp, jadi HPP diestimasi 42% dari harga.
  int get effectiveHpp => (price * 0.42).round();

  int get profit => price - effectiveHpp;

  double get margin => price <= 0 ? 0 : profit / price * 100;
}

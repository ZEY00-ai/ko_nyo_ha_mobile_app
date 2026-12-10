import 'menu_model.dart';

/// Data menu fallback lokal untuk mode offline atau saat tabel Supabase kosong.
class MenuFallbackData {
  MenuFallbackData._();

  static const List<MenuModel> defaultMenus = [
    MenuModel(
      externalId: 'm1',
      name: 'Nasi Bakar Cumi Pedas',
      category: 'makanan',
      categoryDetail: 'Makanan Berat',
      price: 28000,
      originalPrice: 32000,
      description:
          'Nasi pulen gurih rempah, cumi cabe ijo pedas nampol, berbalut daun pisang bakar.',
      imageUrl:
          'https://images.unsplash.com/photo-1604908177453-7462950a6a3b?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 140,
      badge: 'Terlaris',
    ),
    MenuModel(
      externalId: 'm2',
      name: 'Ayam Geprek Sambal Korek',
      category: 'makanan',
      categoryDetail: 'Makanan Berat',
      price: 25000,
      description:
          'Ayam krispi renyah diulek dengan cabai rawit segar bawang putih khas KoNyoHa.',
      imageUrl:
          'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 98,
      badge: 'Level 1-5',
    ),
    MenuModel(
      externalId: 'm3',
      name: 'Tahu Bakso Goreng (Isi 4)',
      category: 'makanan',
      categoryDetail: 'Camilan',
      price: 16000,
      description:
          'Tahu cokelat isi daging sapi tebal gurih, digoreng krispi dengan cocolan sambal kecap pedas.',
      imageUrl:
          'https://images.unsplash.com/photo-1541529086526-db283c563270?w=500&auto=format&fit=crop&q=60',
      rating: 4.7,
      reviewCount: 64,
    ),
    MenuModel(
      externalId: 'm4',
      name: 'Es Kopi Susu KONYOHA',
      category: 'minuman',
      categoryDetail: 'Minuman Kopi',
      price: 18000,
      originalPrice: 22000,
      description:
          'Racikan espresso robusta-arabika creamy dengan gula aren murni organik khas kedai.',
      imageUrl:
          'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=500&auto=format&fit=crop&q=60',
      rating: 4.9,
      reviewCount: 210,
      badge: 'Signature',
    ),
    MenuModel(
      externalId: 'm5',
      name: 'Es Cincau Pandan Wangi',
      category: 'minuman',
      categoryDetail: 'Minuman Segar',
      price: 14000,
      description:
          'Cincau lembut segar dengan sirup pandan wangi alami dan santan kelapa gurih.',
      imageUrl:
          'https://images.unsplash.com/photo-1556881286-fc6915169721?w=500&auto=format&fit=crop&q=60',
      rating: 4.8,
      reviewCount: 52,
    ),
    MenuModel(
      externalId: 'm6',
      name: 'Roti Bakar Kaya Butter',
      category: 'makanan',
      categoryDetail: 'Camilan',
      price: 16000,
      description:
          'Roti tebal panggang renyah berpadu selai srikaya wangi dan lelehan salted butter melimpah.',
      imageUrl:
          'https://images.unsplash.com/photo-1584776296944-ab6fb57b0bdd?w=500&auto=format&fit=crop&q=60',
      rating: 4.7,
      reviewCount: 45,
    ),
  ];
}

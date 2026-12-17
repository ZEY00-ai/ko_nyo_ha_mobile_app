import 'package:supabase_flutter/supabase_flutter.dart';

import 'menu_model.dart';
import '../../../core/constants/supabase_constants.dart';

class MenuRepository {
  final SupabaseClient? _customClient;

  MenuRepository({SupabaseClient? client}) : _customClient = client;

  SupabaseClient get _client => _customClient ?? Supabase.instance.client;

  // Mengambil seluruh menu dari Supabase
  Future<List<MenuModel>> getMenus() async {
    final response = await _client
        .from(SupabaseConstants.menusTable)
        .select()
        .order('name', ascending: true);

    return response.map((item) => MenuModel.fromJson(item)).toList();
  }

  // Menambahkan menu baru
  Future<MenuModel> addMenu(MenuModel menu) async {
    final response = await _client
        .from(SupabaseConstants.menusTable)
        .insert(menu.toJson())
        .select()
        .single();

    return MenuModel.fromJson(response);
  }

  // Mengubah data menu
  Future<MenuModel> updateMenu(MenuModel menu) async {
    if (menu.id == null) {
      throw Exception('ID menu tidak boleh kosong');
    }

    final response = await _client
        .from(SupabaseConstants.menusTable)
        .update(menu.toJson())
        .eq('id', menu.id!)
        .select()
        .single();

    return MenuModel.fromJson(response);
  }

  // Mengubah status ketersediaan menu (switch cepat)
  Future<MenuModel> updateAvailability(int id, bool isAvailable) async {
    final response = await _client
        .from(SupabaseConstants.menusTable)
        .update({'is_available': isAvailable})
        .eq('id', id)
        .select()
        .single();

    return MenuModel.fromJson(response);
  }

  // Menghapus menu
  Future<void> deleteMenu(String id) async {
    await _client.from(SupabaseConstants.menusTable).delete().eq('id', id);
  }

  // Filter menu berdasarkan kategori dan pencarian
  Future<List<MenuModel>> filterMenus({
    String? category,
    String? keyword,
    bool availableOnly = false,
  }) async {
    var query = _client.from(SupabaseConstants.menusTable).select();

    if (category != null &&
        category.isNotEmpty &&
        category.toLowerCase() != 'semua') {
      query = query.eq('category', category);
    }

    if (availableOnly) {
      query = query.eq('is_available', true);
    }

    final response = await query.order('name');

    final menus = response.map((item) => MenuModel.fromJson(item)).toList();

    if (keyword == null || keyword.trim().isEmpty) {
      return menus;
    }

    final search = keyword.toLowerCase().trim();

    return menus.where((menu) {
      return menu.name.toLowerCase().contains(search) ||
          menu.jenis.toLowerCase().contains(search) ||
          menu.category.toLowerCase().contains(search);
    }).toList();
  }
}

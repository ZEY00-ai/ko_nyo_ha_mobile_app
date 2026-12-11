import 'package:flutter/foundation.dart';

import '../../data/menu_model.dart';
import '../../data/menu_repository.dart';

class MenuProvider extends ChangeNotifier {
  final MenuRepository _repository = MenuRepository();

  List<MenuModel> _menus = [];
  List<MenuModel> _filteredMenus = [];

  bool _isLoading = false;
  String? _error;

  // Mengambil daftar menu terfilter
  List<MenuModel> get menus => _filteredMenus;

  // Mengambil seluruh daftar menu
  List<MenuModel> get allMenus => _menus;

  bool get isLoading => _isLoading;

  String? get error => _error;

  // Mengambil data menu
  Future<void> fetchMenus() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _menus = await _repository.getMenus();
      _filteredMenus = List.from(_menus);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Filter menu untuk pengunjung
  Future<void> filterMenus({
    String? category,
    String? keyword,
    bool availableOnly = true,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _filteredMenus = await _repository.filterMenus(
        category: category,
        keyword: keyword,
        availableOnly: availableOnly,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Menambahkan menu (pemilik) -> otomatis refresh
  Future<bool> addMenu(MenuModel menu) async {
    try {
      _error = null;
      await _repository.addMenu(menu);
      await fetchMenus();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Mengubah menu (pemilik) -> otomatis refresh
  Future<bool> updateMenu(MenuModel menu) async {
    try {
      _error = null;
      await _repository.updateMenu(menu);
      await fetchMenus();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Switch cepat status is_available dari daftar menu -> otomatis refresh
  Future<bool> toggleAvailability(MenuModel menu, bool isAvailable) async {
    if (menu.id == null) return false;

    final index = _menus.indexWhere((m) => m.id == menu.id);
    final previous = index != -1 ? _menus[index] : menu;

    // Optimistic update agar switch langsung responsif di UI
    if (index != -1) {
      _menus[index] = previous.copyWith(isAvailable: isAvailable);
      notifyListeners();
    }

    try {
      _error = null;
      await _repository.updateAvailability(menu.id!, isAvailable);
      await fetchMenus();
      return true;
    } catch (e) {
      if (index != -1) {
        _menus[index] = previous;
      }
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Menghapus menu (pemilik) -> otomatis refresh
  Future<bool> deleteMenu(int id) async {
    try {
      _error = null;
      await _repository.deleteMenu(id);
      await fetchMenus();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Membersihkan pesan error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';

import '../../data/menu_fallback_data.dart';
import '../../data/menu_model.dart';
import '../../data/menu_repository.dart';
import '../widgets/menu_card.dart';

//provider
class MenuProvider extends ChangeNotifier {
  final MenuRepository _repository;

  MenuProvider({MenuRepository? repository})
    : _repository = repository ?? MenuRepository();

  List<MenuModel> _menus = [];
  List<MenuModel> _filteredMenus = [];

  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  bool _isOfflineMode = false;
  String? _error;
  String? _offlineMessage;

  // Mengambil daftar menu terfilter
  List<MenuModel> get menus => _filteredMenus;

  // Mengambil seluruh daftar menu
  List<MenuModel> get allMenus => _menus;

  // Konversi seluruh menu untuk tampilan katalog pengunjung
  List<MenuItemData> get catalogItems =>
      _menus.map(MenuItemData.fromMenuModel).toList();

  bool get isLoading => _isLoading;

  bool get hasLoadedOnce => _hasLoadedOnce;

  bool get isOfflineMode => _isOfflineMode;

  String? get error => _error;

  String? get offlineMessage => _offlineMessage;

  // Mengambil data menu dari repository dengan fallback mode offline
  Future<void> fetchMenus() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final remoteMenus = await _repository.getMenus();
      if (remoteMenus.isNotEmpty) {
        _menus = remoteMenus;
        _filteredMenus = List.from(_menus);
        _isOfflineMode = false;
        _offlineMessage = null;
      } else {
        _menus = List.from(MenuFallbackData.defaultMenus);
        _filteredMenus = List.from(_menus);
        _isOfflineMode = true;
        _offlineMessage =
            'Menampilkan menu default karena data server masih kosong.';
      }
    } catch (e) {
      _error = e.toString();
      _menus = List.from(MenuFallbackData.defaultMenus);
      _filteredMenus = List.from(_menus);
      _isOfflineMode = true;
      _offlineMessage =
          'Mode Offline: Gagal terhubung ke server, menampilkan menu default.';
    } finally {
      _hasLoadedOnce = true;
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
      _isOfflineMode = false;
      _offlineMessage = null;
    } catch (e) {
      _error = e.toString();
      _isOfflineMode = true;
      _offlineMessage =
          'Mode Offline: Pencarian menggunakan data katalog default.';

      final source = _menus.isNotEmpty
          ? _menus
          : MenuFallbackData.defaultMenus;
      final search = (keyword ?? '').toLowerCase().trim();
      final catFilter = (category ?? '').toLowerCase().trim();

      _filteredMenus = source.where((menu) {
        final matchCat =
            catFilter.isEmpty ||
            catFilter == 'semua' ||
            menu.category.toLowerCase() == catFilter;
        final matchAvail = !availableOnly || menu.isAvailable;
        final matchKey =
            search.isEmpty ||
            menu.name.toLowerCase().contains(search) ||
            menu.description.toLowerCase().contains(search) ||
            menu.category.toLowerCase().contains(search);
        return matchCat && matchAvail && matchKey;
      }).toList();
    } finally {
      _hasLoadedOnce = true;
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

  // Menghapus menu (pemilik)
  Future<bool> deleteMenu(String id) async {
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

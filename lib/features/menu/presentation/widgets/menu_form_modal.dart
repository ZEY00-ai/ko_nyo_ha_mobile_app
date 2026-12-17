import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ko_nyo_ha_mobile_app/core/constants/app_constants.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/data/menu_model.dart';

class MenuFormModal extends StatefulWidget {
  final MenuModel? menu;

  const MenuFormModal({super.key, this.menu});

  static Future<MenuModel?> show(BuildContext context, {MenuModel? menu}) {
    return showModalBottomSheet<MenuModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MenuFormModal(menu: menu),
    );
  }

  @override
  State<MenuFormModal> createState() => _MenuFormModalState();
}

class _MenuFormModalState extends State<MenuFormModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _imageUrlController;

  late String _selectedCategory;
  late bool _isAvailable;
  String _previewUrl = '';

  bool get _isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    final m = widget.menu;
    _nameController = TextEditingController(text: m?.name ?? '');
    _descriptionController = TextEditingController(text: m?.description ?? '');
    _priceController = TextEditingController(
      text: m != null ? m.price.toString() : '',
    );
    _imageUrlController = TextEditingController(text: m?.imageUrl ?? '');
    _previewUrl = (m?.imageUrl ?? '').trim();

    final currentCat = m?.category.toLowerCase();
    _selectedCategory = AppConstants.categories.contains(currentCat)
        ? currentCat!
        : AppConstants.categories.first;
    _isAvailable = m?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  bool _isValidHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  String _formatCategoryLabel(String raw) {
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final trimmedUrl = _imageUrlController.text.trim();
    final result = MenuModel(
      id: widget.menu?.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      price: int.parse(_priceController.text.trim()),
      imageUrl: trimmedUrl.isEmpty ? null : trimmedUrl,
      category: _selectedCategory,
      jenis: widget.menu?.jenis ?? '',
      isAvailable: _isAvailable,
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEdit ? 'Edit Menu & Harga' : 'Tambah Menu Baru',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryMaroon,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Preview gambar real-time + fallback icon
              _buildImagePreview(),
              const SizedBox(height: 14),

              // Nama menu
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Menu *',
                  hintText: 'Contoh: Kopi Susu Gula Aren',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama menu tidak boleh kosong';
                  }
                  if (v.trim().length < 2) {
                    return 'Nama menu minimal 2 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Kategori sesuai AppConstants.categories
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Kategori *'),
                items: AppConstants.categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(_formatCategoryLabel(c)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedCategory = v);
                },
                validator: (v) {
                  if (v == null || !AppConstants.categories.contains(v)) {
                    return 'Pilih kategori yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Deskripsi menu
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Menu',
                  hintText: 'Keterangan singkat menu (opsional)',
                ),
              ),
              const SizedBox(height: 12),

              // Harga positif
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Harga Jual *',
                  prefixText: 'Rp ',
                  hintText: '15000',
                ),
                validator: (v) {
                  final raw = (v ?? '').trim();
                  if (raw.isEmpty) return 'Harga wajib diisi';
                  final parsed = int.tryParse(raw);
                  if (parsed == null || parsed <= 0) {
                    return 'Harga harus lebih besar dari Rp 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // URL gambar + update preview langsung
              TextFormField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                onChanged: (v) => setState(() => _previewUrl = v.trim()),
                decoration: InputDecoration(
                  labelText: 'URL Gambar (opsional)',
                  hintText: 'https://contoh.com/foto-menu.jpg',
                  suffixIcon: _previewUrl.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus URL',
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _imageUrlController.clear();
                            setState(() => _previewUrl = '');
                          },
                        )
                      : null,
                ),
                validator: (v) {
                  final raw = (v ?? '').trim();
                  if (raw.isEmpty) return null;
                  if (!_isValidHttpUrl(raw)) {
                    return 'Format URL harus diawali http:// atau https://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),

              // Status ketersediaan
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Tersedia di Kasir',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  _isAvailable
                      ? 'Menu tampil dan dapat dipesan pengunjung'
                      : 'Menu ditandai habis / tidak tersedia',
                  style: const TextStyle(fontSize: 12),
                ),
                value: _isAvailable,
                activeThumbColor: AppTheme.primaryMaroon,
                onChanged: (v) => setState(() => _isAvailable = v),
              ),
              const SizedBox(height: 12),

              // Tombol simpan
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryMaroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isEdit ? 'Simpan Perubahan' : 'Tambah Menu',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    final hasValidUrl = _previewUrl.isNotEmpty && _isValidHttpUrl(_previewUrl);

    return Container(
      width: double.infinity,
      height: 140,
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: hasValidUrl
            ? Image.network(
                _previewUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryMaroon,
                    ),
                  );
                },
                errorBuilder: (_, _, _) => _fallbackPreview(
                  icon: Icons.broken_image_outlined,
                  label: 'Gambar gagal dimuat. Periksa kembali URL.',
                  isError: true,
                ),
              )
            : _fallbackPreview(
                icon: Icons.image_outlined,
                label: 'Preview gambar akan tampil otomatis saat URL diisi',
              ),
      ),
    );
  }

  Widget _fallbackPreview({
    required IconData icon,
    required String label,
    bool isError = false,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 32,
          color: isError ? AppTheme.errorColor : AppTheme.textSecondary,
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: isError ? AppTheme.errorColor : AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

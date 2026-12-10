import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import 'menu_card.dart';

/// Hasil data kustomisasi pesanan yang siap dimasukkan ke keranjang
class CustomizedOrderResult {
  final MenuItemData item;
  final String size;
  final int sizeExtraPrice;
  final String temperature; // 'Hot' atau 'Ice'
  final String sugarLevel; // '100% Normal', '50% Less Sugar', '0% No Sugar'
  final String iceLevel; // 'Normal Es', 'Sedikit Es', 'Tanpa Es'
  final List<String> selectedToppings;
  final int toppingsExtraPrice;
  final String note;
  final int quantity;
  final int totalPrice;

  const CustomizedOrderResult({
    required this.item,
    required this.size,
    required this.sizeExtraPrice,
    required this.temperature,
    required this.sugarLevel,
    required this.iceLevel,
    required this.selectedToppings,
    required this.toppingsExtraPrice,
    required this.note,
    required this.quantity,
    required this.totalPrice,
  });
}

/// Bottom Sheet Kustomisasi Menu (Hot/Ice, Level Gula, Topping, Ukuran, Catatan)
/// Sesuai dengan desain "Detail & Kustomisasi Minuman" Konyoha (PBL - Orang 3)
class CustomizeItemSheet extends StatefulWidget {
  final MenuItemData item;
  final Function(CustomizedOrderResult result)? onAddToCart;

  const CustomizeItemSheet({
    super.key,
    required this.item,
    this.onAddToCart,
  });

  /// Helper untuk membuka Bottom Sheet secara modal
  static Future<CustomizedOrderResult?> show(
    BuildContext context,
    MenuItemData item, {
    Function(CustomizedOrderResult result)? onAddToCart,
  }) {
    return showModalBottomSheet<CustomizedOrderResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CustomizeItemSheet(
        item: item,
        onAddToCart: onAddToCart,
      ),
    );
  }

  @override
  State<CustomizeItemSheet> createState() => _CustomizeItemSheetState();
}

class _CustomizeItemSheetState extends State<CustomizeItemSheet> {
  static const List<String> _drinkTemperatures = ['Ice', 'Hot'];
  static const List<String> _drinkSugarLevels = [
    '100% Normal',
    '50% Less Sugar',
    '0% No Sugar',
  ];
  static const List<String> _drinkIceLevels = [
    'Normal Es',
    'Sedikit Es',
    'Tanpa Es',
  ];

  // Pilihan Ukuran
  String _selectedSize = 'Regular';
  int _sizePrice = 0;

  // Pilihan Suhu (Hot / Ice) & Level Gula khusus minuman (wajib dipilih)
  String? _selectedTemperature;
  String? _selectedSugar;

  // Pilihan Kepedasan (Makanan) & Level Es
  String _selectedSpicyLevel = 'Level 0 (Normal)';
  String _selectedIce = 'Normal Es';

  // Pesan error validasi khusus minuman
  String? _temperatureError;
  String? _sugarError;
  String? _iceError;

  // Topping terpilih
  final Map<String, int> _availableDrinkToppings = {
    'Brown Sugar Boba Kenyal': 3000,
    'Creamy Cheese Foam Signature': 5000,
    'Grass Jelly / Cincau Lembut': 2500,
  };

  final Map<String, int> _availableFoodToppings = {
    'Ekstra Sambal Pedas': 3000,
    'Telur Mata Sapi / Dadar': 4000,
    'Nasi Putih Tambahan': 5000,
  };

  final Set<String> _selectedToppings = {};

  // Catatan & Jumlah
  final TextEditingController _noteController = TextEditingController();
  int _quantity = 1;
  bool _isFavorite = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // Hitung total harga item per porsi
  int get _unitPrice {
    int toppingTotal = 0;
    final toppingMap = widget.item.isDrink ? _availableDrinkToppings : _availableFoodToppings;
    for (var t in _selectedToppings) {
      toppingTotal += toppingMap[t] ?? 0;
    }
    return widget.item.price + _sizePrice + toppingTotal;
  }

  // Total keseluruhan (harga satuan x quantity)
  int get _grandTotal => _unitPrice * _quantity;

  bool get _hasDrinkValidationError =>
      _temperatureError != null || _sugarError != null || _iceError != null;

  /// Validasi opsi wajib Hot/Ice & Sugar Level khusus menu minuman
  bool _validateDrinkCustomization() {
    if (!widget.item.isDrink) {
      return true;
    }

    String? tempError;
    String? sugarError;
    String? iceError;

    if (_selectedTemperature == null ||
        !_drinkTemperatures.contains(_selectedTemperature)) {
      tempError = 'Wajib pilih suhu penyajian (Hot atau Ice).';
    }

    if (_selectedSugar == null ||
        !_drinkSugarLevels.contains(_selectedSugar)) {
      sugarError = 'Wajib pilih tingkat kemanisan (Sugar Level).';
    }

    if (_selectedTemperature == 'Ice' &&
        !_drinkIceLevels.contains(_selectedIce)) {
      iceError = 'Wajib pilih level es batu.';
    }

    setState(() {
      _temperatureError = tempError;
      _sugarError = sugarError;
      _iceError = iceError;
    });

    return tempError == null && sugarError == null && iceError == null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.90,
      decoration: const BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // 1. Header Drag Handle & Top Bar
          _buildTopBar(context),

          // 2. Konten Pilihan Kustomisasi (Scrollable)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                // Gambar Banner Menu
                _buildHeaderBanner(),

                const SizedBox(height: 16),

                // Info Menu, Tag, Nama & Harga
                _buildMenuInfo(),

                const SizedBox(height: 20),
                const Divider(color: AppTheme.dividerGrey, thickness: 1),
                const SizedBox(height: 14),

                // Pilihan Ukuran (WAJIB)
                _buildSizeSection(),

                const SizedBox(height: 20),

                // Pilihan Suhu (Hot/Ice) untuk Minuman atau Varian Pedas untuk Makanan
                if (widget.item.isDrink) ...[
                  _buildTemperatureSection(),
                  const SizedBox(height: 20),
                  _buildSugarSection(),
                  const SizedBox(height: 20),
                  if (_selectedTemperature == 'Ice') ...[
                    _buildIceSection(),
                    const SizedBox(height: 20),
                  ],
                ] else ...[
                  _buildSpicyLevelSection(),
                  const SizedBox(height: 20),
                ],

                // Pilihan Topping (OPSIONAL)
                _buildToppingSection(),

                const SizedBox(height: 20),

                // Catatan Khusus
                _buildNoteSection(),

                const SizedBox(height: 30),
              ],
            ),
          ),

          // 3. Bottom Sticky Bar (Counter Jumlah + Tombol Tambah Pesanan)
          _buildBottomAction(),
        ],
      ),
    );
  }

  /// Top Bar Modal
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 16, right: 16, bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            color: AppTheme.textPrimary,
            onPressed: () => Navigator.pop(context),
          ),
          Text(
            widget.item.isDrink ? 'Customization Beverage' : 'Kustomisasi Menu',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 24),
            color: AppTheme.textSecondary,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  /// Banner Gambar Atas dengan Badge Rating
  Widget _buildHeaderBanner() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 210,
            width: double.infinity,
            color: const Color(0xFFF2ECEC),
            child: widget.item.imageUrl.isEmpty
                ? _buildFallbackBanner()
                : Image.network(
                    widget.item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildFallbackBanner(),
                  ),
          ),
        ),

        // Rating Badge di Kiri Bawah Gambar
        Positioned(
          bottom: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 16),
                const SizedBox(width: 4),
                Text(
                  '${widget.item.rating} (${widget.item.reviewCount}+ Terjual)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Tombol Favorite di Kanan Bawah Gambar
        Positioned(
          bottom: 12,
          right: 12,
          child: InkWell(
            onTap: () => setState(() => _isFavorite = !_isFavorite),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: _isFavorite ? AppTheme.primaryMaroon : AppTheme.textSecondary,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackBanner() {
    return Center(
      child: Icon(
        widget.item.isDrink ? Icons.local_cafe_rounded : Icons.restaurant_rounded,
        size: 64,
        color: AppTheme.primaryMaroon.withValues(alpha: 0.5),
      ),
    );
  }

  /// Info Judul Menu, Badge & Deskripsi
  Widget _buildMenuInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge Kategori & Best Seller
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.item.badge ?? 'BEST SELLER',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryMaroon,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE8EAF6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.item.categoryDetail,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3F51B5),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Nama Menu
        Text(
          widget.item.name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),

        // Deskripsi (dengan state fallback jika deskripsi kosong)
        Text(
          widget.item.description.trim().isNotEmpty
              ? widget.item.description
              : 'Menu spesial racikan KoNyoHa Cafe.',
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),

        // Harga
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              CurrencyFormatter.formatRupiah(widget.item.price),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryMaroon,
              ),
            ),
            if (widget.item.originalPrice != null &&
                widget.item.originalPrice! > widget.item.price) ...[
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.formatRupiah(widget.item.originalPrice),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Bagian Pilihan Ukuran Gelas / Porsi (WAJIB)
  Widget _buildSizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: widget.item.isDrink ? 'Ukuran Gelas' : 'Ukuran Porsi',
          isRequired: true,
          actionText: 'Pilih 1',
        ),
        const SizedBox(height: 10),

        // Regular
        _buildRadioCard(
          title: 'Regular',
          subtitle: widget.item.isDrink ? 'Porsi pas 350ml' : 'Porsi Standar 1 Orang',
          extraPrice: 0,
          isSelected: _selectedSize == 'Regular',
          onTap: () {
            setState(() {
              _selectedSize = 'Regular';
              _sizePrice = 0;
            });
          },
        ),

        const SizedBox(height: 8),

        // Large
        _buildRadioCard(
          title: 'Large',
          subtitle: widget.item.isDrink ? 'Puas dingin 500ml' : 'Porsi Jumbo Kenyang',
          extraPrice: 4000,
          isSelected: _selectedSize == 'Large',
          onTap: () {
            setState(() {
              _selectedSize = 'Large';
              _sizePrice = 4000;
            });
          },
        ),
      ],
    );
  }

  /// Bagian Suhu Penyajian (Hot / Ice)
  Widget _buildTemperatureSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Suhu Penyajian (Hot / Ice)',
          isRequired: true,
          actionText: 'Pilih 1',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildChoiceChip(
                label: 'Dingin (Ice)',
                icon: Icons.ac_unit_rounded,
                isSelected: _selectedTemperature == 'Ice',
                hasError: _temperatureError != null,
                onTap: () => setState(() {
                  _selectedTemperature = 'Ice';
                  _temperatureError = null;
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildChoiceChip(
                label: 'Panas (Hot)',
                icon: Icons.local_fire_department_rounded,
                isSelected: _selectedTemperature == 'Hot',
                hasError: _temperatureError != null,
                onTap: () => setState(() {
                  _selectedTemperature = 'Hot';
                  _temperatureError = null;
                  _iceError = null;
                }),
              ),
            ),
          ],
        ),
        if (_temperatureError != null) ...[
          const SizedBox(height: 6),
          _buildValidationErrorText(_temperatureError!),
        ],
      ],
    );
  }

  /// Bagian Level Gula (Tingkat Kemanisan)
  Widget _buildSugarSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Tingkat Kemanisan',
          isRequired: true,
          actionText: 'Pilih 1',
        ),
        const SizedBox(height: 10),
        Row(
          children: _drinkSugarLevels.map((s) {
            final isSelected = _selectedSugar == s;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildChoiceChip(
                  label: s.replaceFirst(' ', '\n'),
                  isSelected: isSelected,
                  hasError: _sugarError != null,
                  onTap: () => setState(() {
                    _selectedSugar = s;
                    _sugarError = null;
                  }),
                ),
              ),
            );
          }).toList(),
        ),
        if (_sugarError != null) ...[
          const SizedBox(height: 6),
          _buildValidationErrorText(_sugarError!),
        ],
      ],
    );
  }

  /// Bagian Level Es Batu
  Widget _buildIceSection() {
    final iceOptions = [
      {'name': 'Normal Es', 'icon': Icons.ac_unit_rounded},
      {'name': 'Sedikit Es', 'icon': Icons.grain_rounded},
      {'name': 'Tanpa Es', 'icon': Icons.water_drop_outlined},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Level Es Batu',
          isRequired: true,
          actionText: 'Pilih 1',
        ),
        const SizedBox(height: 10),
        Row(
          children: iceOptions.map((opt) {
            final isSelected = _selectedIce == opt['name'];
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildChoiceChip(
                  label: opt['name'] as String,
                  icon: opt['icon'] as IconData,
                  isSelected: isSelected,
                  hasError: _iceError != null,
                  onTap: () => setState(() {
                    _selectedIce = opt['name'] as String;
                    _iceError = null;
                  }),
                ),
              ),
            );
          }).toList(),
        ),
        if (_iceError != null) ...[
          const SizedBox(height: 6),
          _buildValidationErrorText(_iceError!),
        ],
      ],
    );
  }

  /// Level Kepedasan untuk Menu Makanan
  Widget _buildSpicyLevelSection() {
    final levels = ['Level 0 (Normal)', 'Level 2 (Sedang)', 'Level 5 (Ekstra)'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Tingkat Kepedasan',
          isRequired: true,
          actionText: 'Pilih 1',
        ),
        const SizedBox(height: 10),
        Row(
          children: levels.map((lvl) {
            final isSelected = _selectedSpicyLevel == lvl;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildChoiceChip(
                  label: lvl.replaceFirst(' ', '\n'),
                  isSelected: isSelected,
                  onTap: () => setState(() => _selectedSpicyLevel = lvl),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Pilihan Tambahan Topping (OPSIONAL)
  Widget _buildToppingSection() {
    final toppings = widget.item.isDrink ? _availableDrinkToppings : _availableFoodToppings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Tambahan Topping',
          isRequired: false,
          actionText: 'Bisa pilih lebih dari 1',
        ),
        const SizedBox(height: 10),
        if (toppings.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderGrey),
            ),
            child: const Text(
              'Belum ada pilihan topping tambahan untuk menu ini.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          )
        else
          ...toppings.entries.map((entry) {
          final isChecked = _selectedToppings.contains(entry.key);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppTheme.pureWhite,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isChecked
                      ? AppTheme.primaryMaroon
                      : AppTheme.borderGrey,
                  width: isChecked ? 1.4 : 1,
                ),
              ),
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                title: Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '+${CurrencyFormatter.formatRupiah(entry.value)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.primaryMaroon,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: isChecked,
                activeColor: AppTheme.primaryMaroon,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedToppings.add(entry.key);
                    } else {
                      _selectedToppings.remove(entry.key);
                    }
                  });
                },
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Catatan untuk Barista / Dapur
  Widget _buildNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.item.isDrink ? 'Catatan untuk Barista' : 'Catatan untuk Dapur',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              '${_noteController.text.length}/150',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _noteController,
          maxLength: 150,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            counterText: '',
            hintText: widget.item.isDrink
                ? 'Contoh: Tolong pisahkan gula arennya, sedotan ramah lingkungan...'
                : 'Contoh: Sambal dipisah, jangan pakai daun bawang...',
            hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            filled: true,
            fillColor: const Color(0xFFF9F9F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.borderGrey),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primaryMaroon, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  /// Sticky Bottom Action Bar (Counter & Tombol Tambah)
  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppTheme.pureWhite,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.item.isDrink && _hasDrinkValidationError) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.errorColor.withValues(alpha: 0.4),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: AppTheme.errorColor,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Lengkapi pilihan Hot/Ice dan Sugar Level terlebih dahulu.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.errorColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              children: [
                // Kontrol Jumlah (-) 1 (+)
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.borderGrey),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _quantity > 1
                                ? const Color(0xFFF5F5F5)
                                : const Color(0xFFFBFBFB),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.remove,
                            size: 16,
                            color: _quantity > 1
                                ? AppTheme.textPrimary
                                : AppTheme.borderGrey,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '$_quantity',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _quantity++),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryMaroon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 14),

                // Tombol Tambah ke Keranjang
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (!_validateDrinkCustomization()) {
                        return;
                      }

                      int toppingTotal = 0;
                      final toppingMap = widget.item.isDrink
                          ? _availableDrinkToppings
                          : _availableFoodToppings;
                      for (var t in _selectedToppings) {
                        toppingTotal += toppingMap[t] ?? 0;
                      }

                      final result = CustomizedOrderResult(
                        item: widget.item,
                        size: _selectedSize,
                        sizeExtraPrice: _sizePrice,
                        temperature: widget.item.isDrink
                            ? _selectedTemperature!
                            : 'Normal',
                        sugarLevel: widget.item.isDrink
                            ? _selectedSugar!
                            : _selectedSpicyLevel,
                        iceLevel:
                            widget.item.isDrink && _selectedTemperature == 'Ice'
                            ? _selectedIce
                            : '-',
                        selectedToppings: _selectedToppings.toList(),
                        toppingsExtraPrice: toppingTotal,
                        note: _noteController.text.trim(),
                        quantity: _quantity,
                        totalPrice: _grandTotal,
                      );

                      widget.onAddToCart?.call(result);
                      Navigator.pop(context, result);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryMaroon,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Tambah • ${CurrencyFormatter.formatRupiah(_grandTotal)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildSectionHeader({
    required String title,
    required bool isRequired,
    required String actionText,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isRequired ? const Color(0xFFFFEBEE) : const Color(0xFFEDE7F6),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                isRequired ? 'WAJIB' : 'OPSIONAL',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isRequired ? AppTheme.primaryMaroon : const Color(0xFF673AB7),
                ),
              ),
            ),
          ],
        ),
        Text(
          actionText,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildRadioCard({
    required String title,
    required String subtitle,
    required int extraPrice,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryMaroon : AppTheme.borderGrey,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.primaryMaroon : AppTheme.borderGrey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            Text(
              extraPrice == 0 ? '+Rp 0' : '+${CurrencyFormatter.formatRupiah(extraPrice)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppTheme.primaryMaroon : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildValidationErrorText(String message) {
    return Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 14,
          color: AppTheme.errorColor,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.errorColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceChip({
    required String label,
    IconData? icon,
    required bool isSelected,
    bool hasError = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryMaroon : AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryMaroon
                : (hasError ? AppTheme.errorColor : AppTheme.borderGrey),
            width: hasError && !isSelected ? 1.3 : 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              const SizedBox(height: 2),
            ],
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

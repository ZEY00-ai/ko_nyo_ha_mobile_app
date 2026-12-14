import '../constants/app_constants.dart';

class DeliveryValidator {
  // Delivery hanya boleh jika total item LEBIH DARI batas ini (> 8)
  static int get _minItems => AppConstants.minDeliveryItems;

  /// Mengecek apakah total pesanan memenuhi syarat layanan delivery
  static bool isEligibleForDelivery(int totalItems) {
    return totalItems > _minItems;
  }

  /// Pesan pemberitahuan jika jumlah pesanan belum memenuhi syarat
  static String getValidationMessage(int totalItems) {
    if (isEligibleForDelivery(totalItems)) {
      return 'Pesanan memenuhi syarat layanan delivery.';
    }

    final int kurang = (_minItems + 1) - totalItems;
    return 'Minimal pembelian untuk layanan delivery adalah lebih dari $_minItems item. Tambah $kurang item lagi.';
  }

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama wajib diisi';
    if (name.length < 2) return 'Nama terlalu pendek';
    return null;
  }

  /// Membuang spasi dan tanda hubung: "0812-3456 7890" -> "081234567890"
  static String cleanPhone(String value) {
    return value.replaceAll(RegExp(r'[\s-]'), '');
  }

  /// Nomor seluler Indonesia: diawali 08, 628, atau +628
  static String? validatePhone(String? value) {
    final phone = cleanPhone(value ?? '');
    if (phone.isEmpty) return 'Nomor HP wajib diisi';
    if (!RegExp(r'^(\+62|62|0)8[0-9]{8,11}$').hasMatch(phone)) {
      return 'Format nomor HP tidak valid (contoh: 081234567890)';
    }
    return null;
  }

  static String? validateAddress(String? value, {required bool isDelivery}) {
    if (isDelivery && (value == null || value.trim().isEmpty)) {
      return 'Alamat pengiriman wajib diisi untuk Delivery';
    }
    return null;
  }
}
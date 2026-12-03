import '../constants/app_constants.dart';

class DeliveryValidator {
  // Batas minimal item sesuai ketentuan tugas (totalItems > 8)
  static int get _minItems => AppConstants.minDeliveryItems;

  /// Mengecek apakah total pesanan memenuhi syarat layanan delivery
  static bool isEligibleForDelivery(int totalItems) {
    return totalItems > _minItems;
  }

  /// Mengembalikan pesan pemberitahuan jika jumlah pesanan belum memenuhi syarat
  static String getValidationMessage(int totalItems) {
    if (isEligibleForDelivery(totalItems)) {
      return 'Pesanan memenuhi syarat layanan delivery.';
    }

    final int kurang = (_minItems + 1) - totalItems;
    return 'Minimal pembelian untuk layanan delivery adalah lebih dari $_minItems item. Tambah $kurang item lagi.';
  }

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama wajib diisi';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor HP wajib diisi';
    }
    final cleaned = value.trim();
    if (!RegExp(r'^[0-9+]{10,15}$').hasMatch(cleaned)) {
      return 'Format nomor HP tidak valid (10-15 digit)';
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

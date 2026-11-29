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
}

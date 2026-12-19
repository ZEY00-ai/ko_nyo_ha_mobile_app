/// Metode pembayaran untuk pesanan Delivery.
/// [value] adalah nilai yang disimpan di kolom orders.payment_method.
enum PaymentMethod {
  qris(
    value: 'qris',
    label: 'QRIS',
    description:
        'Scan QR instan via GoPay, OVO, DANA, ShopeePay, Mobile Banking',
  ),
  bankTransfer(
    value: 'bank_transfer',
    label: 'Transfer Bank',
    description: 'Transfer manual BCA / BRI / Mandiri ke rekening KoNyoHa',
  ),
  cod(
    value: 'cod',
    label: 'COD (Bayar di Tempat)',
    description: 'Bayar tunai langsung ke kurir saat pesanan tiba',
  );

  const PaymentMethod({
    required this.value,
    required this.label,
    required this.description,
  });

  final String value;
  final String label;
  final String description;

  /// Pilihan bawaan saat Delivery diaktifkan
  static const PaymentMethod defaultMethod = PaymentMethod.qris;

  static PaymentMethod? fromValue(String? value) {
    for (final method in PaymentMethod.values) {
      if (method.value == value) return method;
    }
    return null;
  }
}
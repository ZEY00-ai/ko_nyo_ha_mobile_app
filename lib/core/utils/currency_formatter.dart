String formatRupiah(num value) {
  final roundedValue = value.round();
  final isNegative = roundedValue < 0;
  final digits = roundedValue.abs().toString();
  final formattedDigits = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );

  return 'Rp ${isNegative ? '-' : ''}$formattedDigits';
}

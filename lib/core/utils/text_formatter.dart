class TextFormatter {
  TextFormatter._();

  /// "nasi goreng" / "NASI GORENG" -> "Nasi Goreng"
  static String titleCase(String input) => input
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');
}
class BankAccountInfo {
  final String bank;
  final String accountNumber;
  final String accountHolder;

  const BankAccountInfo({
    required this.bank,
    required this.accountNumber,
    required this.accountHolder,
  });
}

/// Info tujuan pembayaran KoNyoHa.
class PaymentInfo {
  PaymentInfo._();

  // TODO: ganti dengan rekening asli KoNyoHa. Hapus bank yang tidak dipakai.
  static const List<BankAccountInfo> bankAccounts = [
    BankAccountInfo(
      bank: 'BCA',
      accountNumber: '0000000000',
      accountHolder: 'NAMA PEMILIK',
    ),
    BankAccountInfo(
      bank: 'BRI',
      accountNumber: '0000000000',
      accountHolder: 'NAMA PEMILIK',
    ),
    BankAccountInfo(
      bank: 'Mandiri',
      accountNumber: '0000000000',
      accountHolder: 'NAMA PEMILIK',
    ),
  ];
}
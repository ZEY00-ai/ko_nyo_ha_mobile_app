import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/cart_provider.dart';
import '../../data/cart_item_model.dart';
import '../../../order/data/payment_method.dart';
import '../../../../core/constants/payment_info.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/delivery_validator.dart';
import '../../../../shared/widgets/swipe_to_pay_button.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  // Selama alur bayar berjalan (loading -> centang -> dialog), layar dibekukan
  // pada isi keranjang saat tombol digeser. Provider mengosongkan keranjang
  // begitu checkout sukses; tanpa pembekuan, layar langsung berubah jadi
  // "Keranjang masih kosong" dan animasi tombol terpotong.
  bool _flowActive = false;
  CartState? _frozenCart;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? Colors.red : null,
        ),
      );
  }

  void _releaseFlow() {
    if (!mounted) return;
    setState(() {
      _flowActive = false;
      _frozenCart = null;
    });
  }

  /// Dipanggil tombol geser saat dilepas di >= 80%.
  /// Mengembalikan false bila data belum lengkap.
  bool _validateBeforePay() {
    final cart = ref.read(cartProvider);
    if (cart.items.isEmpty) return false;

    final form = _formKey.currentState;
    if (form == null) return false;

    // Memvalidasi nama, HP, dan alamat (alamat hanya wajib untuk delivery).
    // Metode pembayaran selalu terisi: default QRIS dan tidak bisa dikosongkan.
    final invalid = form.validateGranularly();
    if (invalid.isEmpty) return true;

    Scrollable.ensureVisible(
      invalid.first.context,
      alignment: 0.15,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    _showSnack(
      cart.effectiveIsDelivery
          ? 'Lengkapi nama, nomor HP, dan alamat pengantaran dulu ya.'
          : 'Lengkapi nama dan nomor HP dulu ya.',
    );
    return false;
  }

  /// Dipanggil tombol geser bersamaan dengan animasi loading.
  /// Mengembalikan null bila gagal.
  Future<CheckoutSummary?> _submitOrder() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _frozenCart = ref.read(cartProvider);
      _flowActive = true;
    });

    try {
      final summary = await ref
          .read(cartProvider.notifier)
          .checkout(
            ref: ref,
            customerName: _nameController.text,
            customerPhone: _phoneController.text,
            deliveryAddress: _addressController.text,
          );

      // null = keranjang kosong / checkout lain masih berjalan
      if (summary == null) _releaseFlow();
      return summary;
    } catch (e) {
      if (!mounted) return null;
      _releaseFlow();
      _showSnack('Gagal memproses pesanan: $e', error: true);
      return null;
    }
  }

  /// Dipanggil tombol geser setelah animasi centang selesai.
  Future<void> _onPaymentSuccess(CheckoutSummary summary) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SuccessDialog(summary: summary),
    );

    if (!mounted) return;

    if (Navigator.canPop(context)) {
      // Kembali ke menu. Keranjang sudah dikosongkan oleh provider.
      Navigator.pop(context, true);
    } else {
      _nameController.clear();
      _phoneController.clear();
      _addressController.clear();
      _releaseFlow();
    }
  }

  Future<void> _confirmRemove(CartItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus item?'),
        content: Text('${item.name} akan dihapus dari keranjang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      ref.read(cartProvider.notifier).removeItem(item.id);
    }
  }

  Future<void> _editNote(CartItemModel item) async {
    var note = item.note;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Catatan ${item.name}'),
        content: TextFormField(
          initialValue: item.note,
          autofocus: true,
          maxLines: 3,
          maxLength: 150,
          onChanged: (value) => note = value,
          decoration: const InputDecoration(
            hintText: 'Contoh: es dipisah',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, note),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      ref
          .read(cartProvider.notifier)
          .updateCustomization(item.id, note: result);
    }
  }

  Future<void> _copyAccountNumber(BankAccountInfo account) async {
    await Clipboard.setData(ClipboardData(text: account.accountNumber));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Nomor rekening ${account.bank} disalin'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final liveCart = ref.watch(cartProvider);
    // Selama alur bayar, tampilkan keranjang yang dibekukan
    final cart = _frozenCart ?? liveCart;
    final locked = liveCart.isSubmitting || _flowActive;

    // Beri tahu pengguna saat delivery otomatis dibatalkan
    ref.listen<CartState>(cartProvider, (previous, next) {
      final wasDelivery = previous?.isDelivery ?? false;
      if (wasDelivery && !next.isDelivery && next.items.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item tidak lagi cukup, pesanan diubah ke Pickup.'),
          ),
        );
      }
    });

    // Tombol kembali dikunci selama pesanan sedang diproses
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Keranjang Pesanan'),
          centerTitle: true,
        ),
        body: cart.items.isEmpty
            ? _buildEmpty()
            : _buildContent(cart, locked: locked),
        // Di bottomNavigationBar agar snackbar muncul DI ATAS tombol geser,
        // tidak menutupinya
        bottomNavigationBar: cart.items.isEmpty ? null : _buildBottomBar(cart),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 72, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Keranjang masih kosong',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(CartState cart, {required bool locked}) {
    return Form(
      key: _formKey,
      // Sengaja bukan ListView: ListView membuang field di luar layar,
      // sehingga field tersebut lolos dari validate()
      child: AbsorbPointer(
        absorbing: locked,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...cart.items.map(_buildItemCard),
              const SizedBox(height: 8),
              _buildDeliveryBox(cart),
              const SizedBox(height: 16),
              ..._buildCustomerFields(cart),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(CartItemModel item) {
    final notifier = ref.read(cartProvider.notifier);

    return Card(
      key: ValueKey(item.id),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.temperature} • ${item.sugarLevel}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 13),
                  ),
                  if (item.note.isNotEmpty)
                    Text(
                      'Catatan: ${item.note}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => _editNote(item),
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: Text(
                      item.note.isEmpty ? 'Tambah catatan' : 'Ubah catatan',
                    ),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  ),
                  Text(
                    CurrencyFormatter.formatRupiah(item.subtotal),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Hapus item',
                  onPressed: () => _confirmRemove(item),
                  icon: const Icon(Icons.delete_outline),
                ),
                Row(
                  children: [
                    IconButton(
                      // Di jumlah 1, tombol minus berarti hapus: minta konfirmasi
                      onPressed: () => item.quantity > 1
                          ? notifier.decrementQuantity(item.id)
                          : _confirmRemove(item),
                      icon: const Icon(Icons.remove_circle_outline),
                      color: Colors.redAccent,
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      onPressed: () => notifier.incrementQuantity(item.id),
                      icon: const Icon(Icons.add_circle_outline),
                      color: Colors.green,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryBox(CartState cart) {
    final color = cart.isDeliveryEligible ? Colors.green : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.delivery_dining, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  cart.isDeliveryEligible
                      ? 'Opsi Delivery tersedia! (${cart.totalItems} item)'
                      : DeliveryValidator.getValidationMessage(cart.totalItems),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (cart.isDeliveryEligible)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pesan Antar (Delivery)'),
              subtitle: const Text(
                'Matikan jika ingin ambil langsung di kedai',
              ),
              value: cart.effectiveIsDelivery,
              onChanged: ref.read(cartProvider.notifier).setDelivery,
            ),
        ],
      ),
    );
  }

  List<Widget> _buildCustomerFields(CartState cart) {
    return [
      const Text(
        'Data Pemesan',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Nama Pemesan',
          prefixIcon: Icon(Icons.person_outline),
          border: OutlineInputBorder(),
        ),
        validator: DeliveryValidator.validateName,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _phoneController,
        keyboardType: TextInputType.phone,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Nomor HP / WhatsApp',
          hintText: '081234567890',
          prefixIcon: Icon(Icons.phone_outlined),
          border: OutlineInputBorder(),
        ),
        validator: DeliveryValidator.validatePhone,
      ),
      if (cart.effectiveIsDelivery) ...[
        const SizedBox(height: 12),
        TextFormField(
          controller: _addressController,
          maxLines: 3,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: const InputDecoration(
            labelText: 'Alamat Lengkap Pengiriman',
            hintText: 'Contoh: Jl. Sudirman No. 12, Batusangkar',
            prefixIcon: Icon(Icons.location_on_outlined),
            border: OutlineInputBorder(),
          ),
          validator: (value) => DeliveryValidator.validateAddress(
            value,
            isDelivery: cart.effectiveIsDelivery,
          ),
        ),
      ],
      // Pilihan pembayaran: hanya muncul untuk Delivery, dengan animasi halus
      AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: cart.effectiveIsDelivery
            ? _buildPaymentSection(cart)
            : const SizedBox(width: double.infinity),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Pilihan metode pembayaran (khusus Delivery)
  // ---------------------------------------------------------------------------

  IconData _paymentIcon(PaymentMethod method) => switch (method) {
    PaymentMethod.qris => Icons.qr_code_2,
    PaymentMethod.bankTransfer => Icons.account_balance_outlined,
    PaymentMethod.cod => Icons.payments_outlined,
  };

  Widget _buildPaymentSection(CartState cart) {
    final notifier = ref.read(cartProvider.notifier);
    final selected = cart.paymentMethod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        const Text(
          'Metode Pembayaran',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        for (final method in PaymentMethod.values)
          _PaymentOptionCard(
            method: method,
            icon: _paymentIcon(method),
            isSelected: method == selected,
            onTap: () => notifier.setPaymentMethod(method),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topCenter,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            child: _buildPaymentDetail(selected),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetail(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.qris => const _PaymentInfoBox(
        key: ValueKey('detail-qris'),
        icon: Icons.qr_code_2,
        child: Text(
          'Setelah menggeser tombol bayar, kasir akan mengirimkan kode '
          'QRIS KoNyoHa untuk konfirmasi pembayaran.',
          style: TextStyle(fontSize: 13),
        ),
      ),
      PaymentMethod.bankTransfer => _PaymentInfoBox(
        key: const ValueKey('detail-bank'),
        icon: Icons.account_balance_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Transfer sesuai total pesanan ke salah satu rekening berikut, '
              'lalu konfirmasi ke kasir.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final account in PaymentInfo.bankAccounts)
              _buildBankAccountRow(account),
          ],
        ),
      ),
      // COD tidak butuh info tambahan
      PaymentMethod.cod => const SizedBox(
        key: ValueKey('detail-cod'),
        width: double.infinity,
      ),
    };
  }

  Widget _buildBankAccountRow(BankAccountInfo account) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.bank,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  account.accountNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  'a.n. ${account.accountHolder}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salin nomor rekening',
            onPressed: () => _copyAccountNumber(account),
            icon: const Icon(Icons.copy_rounded, size: 20),
            color: AppTheme.primaryMaroon,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(CartState cart) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total (${cart.totalItems} item)'),
                Text(
                  CurrencyFormatter.formatRupiah(cart.totalPrice),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwipeToPayButton<CheckoutSummary>(
              amountLabel: CurrencyFormatter.formatRupiah(cart.totalPrice),
              onValidate: _validateBeforePay,
              onSubmit: _submitOrder,
              onCompleted: _onPaymentSuccess,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu pilihan metode pembayaran (gaya radio card).
class _PaymentOptionCard extends StatelessWidget {
  final PaymentMethod method;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentOptionCard({
    required this.method,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(12));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        selected: isSelected,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.cartBarRose : AppTheme.surfaceWhite,
            borderRadius: radius,
            border: Border.all(
              color: isSelected ? AppTheme.primaryMaroon : AppTheme.borderGrey,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: isSelected
                          ? AppTheme.primaryMaroon
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            method.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            method.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: isSelected
                          ? AppTheme.primaryMaroon
                          : AppTheme.borderGrey,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak info di bawah daftar metode pembayaran.
class _PaymentInfoBox extends StatelessWidget {
  final IconData icon;
  final Widget child;

  const _PaymentInfoBox({super.key, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.pillBorderRose),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryMaroon),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  final CheckoutSummary summary;

  const _SuccessDialog({required this.summary});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 56),
        title: const Text('Pembayaran Berhasil'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nama: ${summary.customerName}'),
            Text('No. HP: ${summary.customerPhone}'),
            Text('Jenis: ${summary.isDelivery ? 'Delivery' : 'Pickup'}'),
            if (summary.isDelivery) Text('Alamat: ${summary.deliveryAddress}'),
            if (summary.paymentMethod != null)
              Text('Pembayaran: ${summary.paymentMethod!.label}'),
            const Divider(height: 24),
            for (final item in summary.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${item.quantity}x ${item.name} '
                  '(${item.temperature}, ${item.sugarLevel})'
                  '${item.note.isEmpty ? '' : '\nCatatan: ${item.note}'}\n'
                  '${CurrencyFormatter.formatRupiah(item.subtotal)}',
                ),
              ),
            const Divider(height: 24),
            Text(
              'Total (${summary.totalItems} item): '
              '${CurrencyFormatter.formatRupiah(summary.totalPrice)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }
}
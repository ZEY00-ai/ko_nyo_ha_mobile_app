import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/cart_provider.dart';
import '../../data/cart_item_model.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/delivery_validator.dart';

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

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _handleCheckout() async {
    if (ref.read(cartProvider).isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    try {
      final summary = await ref
          .read(cartProvider.notifier)
          .checkout(
            ref: ref,
            customerName: _nameController.text,
            customerPhone: _phoneController.text,
            deliveryAddress: _addressController.text,
          );

      if (summary == null || !mounted) return;

      _nameController.clear();
      _phoneController.clear();
      _addressController.clear();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _SuccessDialog(summary: summary),
      );

      if (mounted && Navigator.canPop(context)) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memproses pesanan: $e'),
          backgroundColor: Colors.red,
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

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

    // Tombol kembali dikunci selama pesanan sedang dikirim
    return PopScope(
      canPop: !cart.isSubmitting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Keranjang Pesanan'),
          centerTitle: true,
        ),
        body: cart.items.isEmpty ? _buildEmpty() : _buildContent(cart),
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

  Widget _buildContent(CartState cart) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Expanded(
            // Sengaja bukan ListView: ListView membuang field di luar layar,
            // sehingga field tersebut lolos dari validate()
            child: AbsorbPointer(
              absorbing: cart.isSubmitting,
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
          ),
          _buildBottomBar(cart),
        ],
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
    ];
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
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: cart.isSubmitting ? null : _handleCheckout,
                child: cart.isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Pesan Sekarang',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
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
        title: const Text('Pesanan Berhasil'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nama: ${summary.customerName}'),
            Text('No. HP: ${summary.customerPhone}'),
            Text('Jenis: ${summary.isDelivery ? 'Delivery' : 'Pickup'}'),
            if (summary.isDelivery) Text('Alamat: ${summary.deliveryAddress}'),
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

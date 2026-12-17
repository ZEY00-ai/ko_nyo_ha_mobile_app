import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_provider.dart';

/// Tombol keluar dengan dialog konfirmasi untuk seluruh halaman staff.
class LogoutButton extends StatefulWidget {
  const LogoutButton({
    super.key,
    this.color,
    this.tooltip = 'Keluar',
    this.showLabel = false,
    this.onLoggedOut,
  });

  final Color? color;
  final String tooltip;
  final bool showLabel;
  final VoidCallback? onLoggedOut;

  @override
  State<LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<LogoutButton> {
  bool _isLoggingOut = false;

  Future<void> _confirmAndLogout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppTheme.errorColor, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Konfirmasi Keluar',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: const Text(
          'Apakah kamu yakin ingin keluar dari akun ini? Kamu harus login kembali untuk mengakses halaman staff.',
          style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }

      if (container != null) {
        await container.read(authProvider.notifier).logout();
      } else {
        await AuthRepository(Supabase.instance.client).logout();
      }

      if (!mounted) return;
      if (widget.onLoggedOut != null) {
        widget.onLoggedOut!();
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoggingOut) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: widget.color ?? IconTheme.of(context).color,
          ),
        ),
      );
    }

    if (widget.showLabel) {
      return TextButton.icon(
        onPressed: _confirmAndLogout,
        icon: Icon(Icons.logout_rounded, size: 18, color: widget.color),
        label: Text(
          widget.tooltip,
          style: TextStyle(color: widget.color, fontWeight: FontWeight.w600),
        ),
      );
    }

    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _confirmAndLogout,
      icon: Icon(Icons.logout_rounded, color: widget.color),
    );
  }
}

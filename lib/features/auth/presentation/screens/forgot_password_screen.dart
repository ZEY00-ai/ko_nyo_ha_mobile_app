import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _codeSent = false;
  bool _codeVerified = false;
  bool _loading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: color),
    );
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final repo = ref.read(authRepositoryProvider);

    try {
      if (!_codeSent) {
        // Tahap 1: kirim kode
        await repo.sendResetCode(_emailController.text);
        if (!mounted) return;
        setState(() => _codeSent = true);
        _showMessage(
            'Cek email kamu (juga folder spam).', AppTheme.successColor);
      } else {
        // Tahap 2: cek kode, lalu ganti password
        if (!_codeVerified) {
          await repo.verifyResetCode(
              _emailController.text, _codeController.text);
          _codeVerified = true;
        }
        await repo.updatePassword(_passwordController.text);
        await repo.logout();
        if (!mounted) return;
        _showMessage(
            'Password diganti. Silakan login.', AppTheme.successColor);
        Navigator.pop(context);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      final message = switch (e.code) {
        'otp_expired' => 'Kode salah atau sudah kedaluwarsa.',
        'same_password' => 'Password baru harus beda dari yang lama.',
        'weak_password' => 'Password terlalu lemah.',
        'over_email_send_rate_limit' => 'Terlalu sering. Coba lagi nanti.',
        _ => 'Gagal: ${e.message}',
      };
      _showMessage(message, AppTheme.errorColor);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
          'Terjadi kesalahan. Cek internet kamu.', AppTheme.errorColor);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildFormCard(),
                  const SizedBox(height: 20),
                  const Text(
                    '© 2026 KONYOHA F&B System v2.4 • Enkripsi SSL/TLS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryMaroon.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppTheme.primaryMaroon.withValues(alpha: 0.2)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user,
                  size: 14, color: AppTheme.primaryMaroon),
              SizedBox(width: 6),
              Text(
                'Pemulihan Akun',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryMaroon,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppTheme.primaryMaroon,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryMaroon.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.restaurant, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 14),
        const Text(
          'KONYOHA',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        const Text(
          'Resto OS – Portal Eksekutif & Owner',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderGrey),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCardTitle(),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            _label('Email Eksekutif'),
            TextFormField(
              controller: _emailController,
              readOnly: _codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'nama@konyoha.id',
                prefixIcon: Icon(Icons.alternate_email, size: 20),
              ),
              validator: (v) => v == null || !v.contains('@')
                  ? 'Masukkan email yang benar'
                  : null,
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              _label('Kode Verifikasi'),
              TextFormField(
                key: const ValueKey('code'),
                controller: _codeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Kode dari email',
                  prefixIcon: Icon(Icons.pin_outlined, size: 20),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Kode wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              _label('Password Baru'),
              TextFormField(
                key: const ValueKey('password'),
                controller: _passwordController,
                obscureText: _hidePassword,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Minimal 8 karakter',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (v) => v == null || v.length < 8
                    ? 'Minimal 8 karakter'
                    : null,
              ),
            ],
            const SizedBox(height: 20),
            CustomButton(
              text: _codeSent ? 'Ganti Password  →' : 'Kirim Kode  →',
              color: AppTheme.primaryMaroon,
              isLoading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loading ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Kembali ke Login'),
            ),
          ],
        ),
      ),
    );
  }

  // Judul kartu berubah sesuai tahap
  Widget _buildCardTitle() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryMaroon.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _codeSent ? Icons.mark_email_read_outlined : Icons.lock_reset,
            color: AppTheme.primaryMaroon,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _codeSent ? 'Buat Password Baru' : 'Lupa Password',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                _codeSent
                    ? 'Masukkan kode dari email dan password baru kamu'
                    : 'Kode verifikasi akan dikirim ke email akun kamu',
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
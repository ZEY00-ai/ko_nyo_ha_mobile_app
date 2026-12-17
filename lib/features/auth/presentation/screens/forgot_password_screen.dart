import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_provider.dart';

/// Halaman reset password staff berbasis kode OTP email (2 tahap).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _resendCooldownSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _codeSent = false;
  bool _codeVerified = false;
  bool _passwordUpdated = false;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  String? _errorMessage;

  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = _resendCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  void _showMessage(String text, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), backgroundColor: color));
  }

  Future<void> _sendCode({bool isResend = false}) async {
    if (_loading) return;
    if (!isResend && !_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .sendResetCode(_emailController.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCooldown();
      _showMessage(
        isResend
            ? 'Kode OTP baru telah dikirim ke email kamu.'
            : 'Kode verifikasi dikirim. Cek inbox atau folder spam.',
        AppTheme.successColor,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      _showMessage(e.message, AppTheme.errorColor);
    } catch (_) {
      if (!mounted) return;
      const msg = 'Terjadi kesalahan. Cek internet kamu.';
      setState(() => _errorMessage = msg);
      _showMessage(msg, AppTheme.errorColor);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyAndResetPassword() async {
    if (_loading || !_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final repo = ref.read(authRepositoryProvider);

    try {
      if (!_codeVerified) {
        await repo.verifyResetCode(
          _emailController.text,
          _codeController.text,
        );
        if (!mounted) return;
        setState(() => _codeVerified = true);
      }

      await repo.updatePassword(_passwordController.text);
      _passwordUpdated = true;
      await repo.logout();
      if (!mounted) return;
      _showMessage(
        'Password berhasil diganti. Silakan login.',
        AppTheme.successColor,
      );
      Navigator.pop(context);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
      _showMessage(e.message, AppTheme.errorColor);
    } catch (_) {
      if (!mounted) return;
      const msg = 'Terjadi kesalahan. Cek internet kamu.';
      setState(() => _errorMessage = msg);
      _showMessage(msg, AppTheme.errorColor);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_codeSent) {
      await _sendCode();
    } else {
      await _verifyAndResetPassword();
    }
  }

  void _changeEmail() {
    if (_loading || _codeVerified) return;
    _cooldownTimer?.cancel();
    setState(() {
      _codeSent = false;
      _cooldown = 0;
      _errorMessage = null;
      _codeController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  Future<void> _handleBack() async {
    if (_loading) return;
    if (_codeVerified && !_passwordUpdated) {
      await ref.read(authRepositoryProvider).logout();
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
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
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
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

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryMaroon.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.primaryMaroon.withValues(alpha: 0.2),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user, size: 14, color: AppTheme.primaryMaroon),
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
          'Resto OS – Portal Staff & Owner',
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
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.errorColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AppTheme.errorColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.errorColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: _label('Email Staff')),
                if (_codeSent && !_codeVerified)
                  TextButton(
                    onPressed: _loading ? null : _changeEmail,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Ganti Email',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            TextFormField(
              controller: _emailController,
              readOnly: _codeSent,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _errorMessage = null),
              decoration: const InputDecoration(
                hintText: 'nama@konyoha.id',
                prefixIcon: Icon(Icons.alternate_email, size: 20),
              ),
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return 'Email wajib diisi';
                if (!_emailRegex.hasMatch(text)) {
                  return 'Masukkan format email yang benar';
                }
                return null;
              },
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: _label('Kode Verifikasi (OTP)')),
                  if (_codeVerified)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Terverifikasi',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.successColor,
                        ),
                      ),
                    )
                  else
                    TextButton(
                      onPressed: (_loading || _cooldown > 0)
                          ? null
                          : () => _sendCode(isResend: true),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _cooldown > 0
                            ? 'Kirim ulang (${_cooldown}s)'
                            : 'Kirim ulang kode',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
              TextFormField(
                key: const ValueKey('code'),
                controller: _codeController,
                readOnly: _codeVerified,
                enabled: !_loading,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() => _errorMessage = null),
                decoration: const InputDecoration(
                  hintText: 'Masukkan kode 6 digit dari email',
                  prefixIcon: Icon(Icons.pin_outlined, size: 20),
                ),
                validator: (v) {
                  if (_codeVerified) return null;
                  final code = (v ?? '').trim();
                  if (code.isEmpty) return 'Kode wajib diisi';
                  if (code.length < 6) return 'Kode OTP minimal 6 digit';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _label('Password Baru'),
              TextFormField(
                key: const ValueKey('password'),
                controller: _passwordController,
                enabled: !_loading,
                obscureText: _hidePassword,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _errorMessage = null),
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
                    onPressed: _loading
                        ? null
                        : () => setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (v) => v == null || v.length < 8
                    ? 'Password minimal 8 karakter'
                    : null,
              ),
              const SizedBox(height: 16),
              _label('Konfirmasi Password Baru'),
              TextFormField(
                key: const ValueKey('confirm_password'),
                controller: _confirmPasswordController,
                enabled: !_loading,
                obscureText: _hideConfirmPassword,
                onChanged: (_) => setState(() => _errorMessage = null),
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Ulangi password baru',
                  prefixIcon: const Icon(Icons.lock_reset, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hideConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: _loading
                        ? null
                        : () => setState(
                            () => _hideConfirmPassword = !_hideConfirmPassword,
                          ),
                  ),
                ),
                validator: (v) => v != _passwordController.text
                    ? 'Konfirmasi password tidak cocok'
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
              onPressed: _loading ? null : _handleBack,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Kembali ke Login'),
            ),
          ],
        ),
      ),
    );
  }

  // Judul kartu berubah sesuai tahap.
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
                _codeSent ? 'Verifikasi OTP & Password Baru' : 'Lupa Password',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _codeSent
                    ? 'Masukkan kode OTP dari email dan buat password baru kamu'
                    : 'Kode verifikasi OTP akan dikirim ke email akun staff kamu',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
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

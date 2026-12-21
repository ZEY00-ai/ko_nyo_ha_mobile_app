import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../providers/auth_provider.dart';
import 'forgot_password_screen.dart';

// Penentu halaman: cek sesi -> form login -> dashboard sesuai role
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    // Hanya saat aplikasi baru dibuka (mengecek sesi login)
    if (auth.isLoading && !auth.hasValue && !auth.hasError) {
      return const Scaffold(
        body: LoadingWidget(size: 90, color: AppTheme.primaryMaroon),
      );
    }

    // Belum login -> tampilkan form login
    if (auth.valueOrNull == null) return const LoginScreen();

    // Sudah login -> dashboard sesuai role diatur di AppHome
    return const AppHome();
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  /// true bila ditumpuk setelah logout: tutup sendiri saat login sukses
  final bool closeOnSuccess;

  const LoginScreen({super.key, this.closeOnSuccess = false});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    // Simpan pilihan "Ingat Saya"
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', _rememberMe);
    if (!mounted) return;

    await ref
        .read(authProvider.notifier)
        .login(_emailController.text, _passwordController.text);
  }

  void _forgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authProvider).isLoading;

    ref.listen(authProvider, (previous, next) {
      // Login berhasil: tutup layar login yang menumpuk
      if (widget.closeOnSuccess &&
          !next.isLoading &&
          next.valueOrNull != null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // Tampilkan pesan kalau login gagal
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            // Batasi lebar supaya rapi di web / tablet
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildFormCard(isLoading),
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
    );
  }

  // Badge atas, logo, dan judul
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
              Icon(
                Icons.verified_user,
                size: 14,
                color: AppTheme.primaryMaroon,
              ),
              SizedBox(width: 6),
              Text(
                'Koneksi Terenkripsi',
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

  // Kartu putih berisi form
  Widget _buildFormCard(bool isLoading) {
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
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'nama@konyoha.id',
                prefixIcon: Icon(Icons.alternate_email, size: 20),
              ),
              validator: (value) => value == null || !value.contains('@')
                  ? 'Masukkan email yang benar'
                  : null,
            ),
            const SizedBox(height: 16),
            _label('Password Eksekutif'),
            TextFormField(
              controller: _passwordController,
              obscureText: _hidePassword,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Masukkan password',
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
              validator: (value) => value == null || value.isEmpty
                  ? 'Password wajib diisi'
                  : null,
            ),
            const SizedBox(height: 10),
            _buildRememberRow(),
            const SizedBox(height: 14),
            CustomButton(
              text: 'Masuk Dashboard  →',
              color: AppTheme.primaryMaroon,
              isLoading: isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  // Ikon, judul kartu, dan badge "Owner Resto"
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
          child: const Icon(Icons.bar_chart, color: AppTheme.primaryMaroon),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akses Eksekutif & Dashboard Owner',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                'Pantau omset, laba rugi, HPP resep & kelola cabang',
                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.warningColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.warningColor.withValues(alpha: 0.4),
            ),
          ),
          child: const Text(
            'Owner Resto',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.warningColor,
            ),
          ),
        ),
      ],
    );
  }

  // Baris "Ingat Saya" (kiri) dan "Lupa Password?" (kanan)
  Widget _buildRememberRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 24,
              child: Checkbox(
                value: _rememberMe,
                onChanged: (value) =>
                    setState(() => _rememberMe = value ?? false),
              ),
            ),
            const SizedBox(width: 8),
            const Text('Ingat Saya', style: TextStyle(fontSize: 12)),
          ],
        ),
        TextButton(
          onPressed: _forgotPassword,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: const Text('Lupa Password?', style: TextStyle(fontSize: 12)),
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
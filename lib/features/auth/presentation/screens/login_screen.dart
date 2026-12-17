import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../menu/presentation/screens/manage_menu_screen.dart';
import '../../../order/presentation/screens/kasir_dashboard_screen.dart';
import '../../../order/presentation/screens/owner_dashboard_screen.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_provider.dart';
import '../widgets/logout_button.dart';
import 'forgot_password_screen.dart';
import 'manage_staff_screen.dart';

/// Penentu halaman staff: cek sesi -> form login -> dashboard sesuai role.
class AuthGate extends ConsumerWidget {
  const AuthGate({
    super.key,
    this.kasirBuilder,
    this.ownerBuilder,
  });

  final WidgetBuilder? kasirBuilder;
  final Widget Function(BuildContext context, StaffUser staff)? ownerBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    // Hanya saat aplikasi baru dibuka (mengecek sesi login).
    if (auth.isLoading && !auth.hasValue && !auth.hasError) {
      return const Scaffold(
        body: LoadingWidget(size: 90, color: AppTheme.primaryMaroon),
      );
    }

    final staff = auth.valueOrNull;
    if (staff == null) return const LoginScreen();

    return switch (staff.role) {
      StaffRole.kasir =>
        kasirBuilder != null ? kasirBuilder!(context) : const KasirDashboardScreen(),
      StaffRole.pemilik =>
        ownerBuilder != null
            ? ownerBuilder!(context, staff)
            : _OwnerPortalScreen(staff: staff),
    };
  }
}

class _OwnerPortalScreen extends StatefulWidget {
  const _OwnerPortalScreen({required this.staff});

  final StaffUser staff;

  @override
  State<_OwnerPortalScreen> createState() => _OwnerPortalScreenState();
}

class _OwnerPortalScreenState extends State<_OwnerPortalScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      OwnerDashboardScreen(
        ownerName: widget.staff.name,
        showLogout: false,
        onOpenManageMenu: () => setState(() => _index = 1),
      ),
      const ManageMenuScreen(showLogout: false),
      const ManageStaffScreen(showAppBar: false),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceWhite,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.primaryMaroon.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: AppTheme.primaryMaroon,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'KoNyoHa Owner',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryMaroon,
                    ),
                  ),
                  Text(
                    widget.staff.name.isEmpty
                        ? widget.staff.email
                        : widget.staff.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [
          LogoutButton(color: AppTheme.primaryMaroon),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: AppTheme.surfaceWhite,
        indicatorColor: AppTheme.primaryMaroon.withValues(alpha: 0.12),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: AppTheme.primaryMaroon),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(
              Icons.restaurant_menu_rounded,
              color: AppTheme.primaryMaroon,
            ),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge_rounded, color: AppTheme.primaryMaroon),
            label: 'Staf',
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _rememberMe = true;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _loadRememberMe();
    final initialAuth = ref.read(authProvider);
    if (initialAuth.hasError && !initialAuth.isLoading) {
      _inlineError = initialAuth.error.toString();
    }
  }

  Future<void> _loadRememberMe() async {
    final saved = await ref.read(authRepositoryProvider).getRememberMe();
    if (!mounted) return;
    setState(() => _rememberMe = saved);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearInlineError() {
    if (_inlineError != null) {
      setState(() => _inlineError = null);
    }
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    _clearInlineError();
    FocusScope.of(context).unfocus();

    await ref
        .read(authProvider.notifier)
        .login(
          _emailController.text,
          _passwordController.text,
          rememberMe: _rememberMe,
        );
  }

  void _forgotPassword() {
    if (ref.read(authProvider).isLoading) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.isLoading;

    // Tampilkan pesan jelas kalau login gagal.
    ref.listen(authProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        final message = next.error.toString();
        setState(() => _inlineError = message);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppTheme.errorColor,
            ),
          );
      } else if (next.hasValue && next.value != null) {
        _clearInlineError();
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            // Batasi lebar supaya rapi di web / tablet.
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

  // Badge atas, logo, dan judul.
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
          'Resto OS – Portal Staff & Owner',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  // Kartu putih berisi form login.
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
            if (_inlineError != null) ...[
              _buildErrorBanner(_inlineError!),
              const SizedBox(height: 14),
            ],
            _label('Email Staff'),
            TextFormField(
              controller: _emailController,
              enabled: !isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearInlineError(),
              decoration: const InputDecoration(
                hintText: 'nama@konyoha.id',
                prefixIcon: Icon(Icons.alternate_email, size: 20),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Email wajib diisi';
                if (!_emailRegex.hasMatch(text)) {
                  return 'Masukkan format email yang benar';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _label('Password'),
            TextFormField(
              controller: _passwordController,
              enabled: !isLoading,
              obscureText: _hidePassword,
              onChanged: (_) => _clearInlineError(),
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
                  onPressed: isLoading
                      ? null
                      : () => setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Password wajib diisi'
                  : null,
            ),
            const SizedBox(height: 10),
            _buildRememberRow(isLoading),
            const SizedBox(height: 14),
            CustomButton(
              text: 'Masuk Dashboard  →',
              color: AppTheme.primaryMaroon,
              isLoading: isLoading,
              onPressed: _submit,
            ),
            if (isLoading) ...[
              const SizedBox(height: 10),
              const Text(
                'Memverifikasi akun staff...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.errorColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              color: AppTheme.errorColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          GestureDetector(
            onTap: _clearInlineError,
            child: const Icon(
              Icons.close,
              size: 16,
              color: AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );
  }

  // Ikon, judul kartu, dan badge role.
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
                'Akses Operasional & Dashboard',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                'Masuk sebagai Kasir atau Pemilik untuk mengelola pesanan & resto',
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
            'Kasir & Owner',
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

  // Baris "Ingat Saya" (kiri) dan "Lupa Password?" (kanan).
  Widget _buildRememberRow(bool isLoading) {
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
                onChanged: isLoading
                    ? null
                    : (value) => setState(() => _rememberMe = value ?? false),
              ),
            ),
            const SizedBox(width: 8),
            const Text('Ingat Saya', style: TextStyle(fontSize: 12)),
          ],
        ),
        TextButton(
          onPressed: isLoading ? null : _forgotPassword,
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

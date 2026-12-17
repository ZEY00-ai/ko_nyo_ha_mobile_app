import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/staff_management_provider.dart';
import '../widgets/logout_button.dart';

enum _StaffFilter { all, active, inactive }

/// Halaman manajemen akun staf (kasir) untuk Owner: lihat, tambah, nonaktifkan.
class ManageStaffScreen extends ConsumerStatefulWidget {
  const ManageStaffScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  ConsumerState<ManageStaffScreen> createState() => _ManageStaffScreenState();
}

class _ManageStaffScreenState extends ConsumerState<ManageStaffScreen> {
  final _searchController = TextEditingController();
  final Set<String> _busyUserIds = {};
  String _query = '';
  _StaffFilter _filter = _StaffFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
      ),
    );
  }

  Future<void> _openCreateCashierSheet() async {
    final created = await showModalBottomSheet<StaffUser>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _AddCashierSheet(),
    );

    if (created != null && mounted) {
      _showSnack('Akun kasir "${created.name}" berhasil ditambahkan.');
    }
  }

  Future<void> _toggleStaffStatus(StaffUser staff, bool nextActive) async {
    if (_busyUserIds.contains(staff.id)) return;

    if (!nextActive) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Nonaktifkan Akun Kasir?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Akun "${staff.name}" (${staff.email}) tidak akan dapat masuk ke aplikasi kasir sampai diaktifkan kembali.',
            style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }

    setState(() => _busyUserIds.add(staff.id));
    try {
      await ref
          .read(staffListProvider.notifier)
          .toggleStaffActive(userId: staff.id, isActive: nextActive);
      if (!mounted) return;
      _showSnack(
        nextActive
            ? 'Akun "${staff.name}" diaktifkan kembali.'
            : 'Akun "${staff.name}" dinonaktifkan.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyUserIds.remove(staff.id));
      }
    }
  }

  List<StaffUser> _applyFilters(List<StaffUser> items) {
    final q = _query.trim().toLowerCase();
    return items.where((staff) {
      final matchesFilter = switch (_filter) {
        _StaffFilter.all => true,
        _StaffFilter.active => staff.isActive,
        _StaffFilter.inactive => !staff.isActive,
      };
      final matchesQuery =
          q.isEmpty ||
          staff.name.toLowerCase().contains(q) ||
          staff.email.toLowerCase().contains(q) ||
          staff.roleLabel.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final staffAsync = ref.watch(staffListProvider);
    final currentUserId = ref.watch(authProvider).valueOrNull?.id;

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Kelola Akun Staf'),
              actions: [
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => ref.read(staffListProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh),
                ),
                const LogoutButton(),
              ],
            )
          : null,
      body: SafeArea(
        child: staffAsync.when(
          loading: () => const LoadingWidget(color: AppTheme.primaryMaroon),
          error: (error, _) => _ErrorState(
            message: error.toString(),
            onRetry: () => ref.read(staffListProvider.notifier).refresh(),
          ),
          data: (staffList) {
            final filtered = _applyFilters(staffList);
            final kasirCount = staffList
                .where((s) => s.role == StaffRole.kasir)
                .length;
            final activeKasirCount = staffList
                .where((s) => s.role == StaffRole.kasir && s.isActive)
                .length;
            final inactiveCount = staffList.where((s) => !s.isActive).length;

            return RefreshIndicator(
              color: AppTheme.primaryMaroon,
              onRefresh: () => ref.read(staffListProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 12),
                  _buildMetrics(kasirCount, activeKasirCount, inactiveCount),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _openCreateCashierSheet,
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                      label: const Text('Tambah Akun Kasir'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryMaroon,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSearchBar(),
                  const SizedBox(height: 10),
                  _buildFilterChips(),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    _buildEmptyState()
                  else ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${filtered.length} Akun Staf',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    for (final staff in filtered)
                      _StaffCard(
                        staff: staff,
                        isCurrentUser: staff.id == currentUserId,
                        isBusy: _busyUserIds.contains(staff.id),
                        onToggleActive:
                            staff.role == StaffRole.kasir &&
                                staff.id != currentUserId
                            ? (val) => _toggleStaffStatus(staff, val)
                            : null,
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Manajemen Akun Staf',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.primaryMaroon,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Lihat daftar staf, tambah akun kasir baru, atau nonaktifkan akses.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        if (!widget.showAppBar)
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.read(staffListProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh, color: AppTheme.primaryMaroon),
          ),
      ],
    );
  }

  Widget _buildMetrics(int totalKasir, int activeKasir, int inactiveCount) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            label: 'KASIR AKTIF',
            value: '$activeKasir',
            sub: 'Dari $totalKasir kasir',
            accent: AppTheme.successColor,
            icon: Icons.verified_user_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            label: 'NONAKTIF',
            value: '$inactiveCount',
            sub: inactiveCount == 0 ? 'Semua aktif' : 'Akses ditutup',
            accent: AppTheme.errorColor,
            icon: Icons.person_off_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Cari nama atau email staf...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close, size: 18),
              ),
      ),
    );
  }

  Widget _buildFilterChips() {
    const items = [
      (_StaffFilter.all, 'Semua'),
      (_StaffFilter.active, 'Aktif'),
      (_StaffFilter.inactive, 'Nonaktif'),
    ];
    return Row(
      children: items.map((item) {
        final selected = _filter == item.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(item.$2),
            selected: selected,
            selectedColor: AppTheme.primaryMaroon,
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
            onSelected: (_) => setState(() => _filter = item.$1),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: const Column(
        children: [
          Icon(Icons.group_outlined, size: 40, color: AppTheme.textSecondary),
          SizedBox(height: 8),
          Text(
            'Tidak ada akun staf yang cocok.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Ubah kata kunci pencarian atau tambah akun kasir baru.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String value;
  final String sub;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.isCurrentUser,
    required this.isBusy,
    this.onToggleActive,
  });

  final StaffUser staff;
  final bool isCurrentUser;
  final bool isBusy;
  final ValueChanged<bool>? onToggleActive;

  @override
  Widget build(BuildContext context) {
    final isOwner = staff.role == StaffRole.pemilik;
    final statusColor = staff.isActive
        ? AppTheme.successColor
        : AppTheme.errorColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: staff.isActive
              ? AppTheme.borderGrey
              : AppTheme.errorColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: (isOwner
                    ? AppTheme.warningColor
                    : AppTheme.primaryMaroon)
                .withValues(alpha: 0.12),
            child: Icon(
              isOwner ? Icons.workspace_premium_outlined : Icons.badge_outlined,
              color: isOwner ? AppTheme.warningColor : AppTheme.primaryMaroon,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        staff.name.isEmpty ? 'Tanpa Nama' : staff.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      _badge(
                        'Anda',
                        AppTheme.primaryMaroon.withValues(alpha: 0.1),
                        AppTheme.primaryMaroon,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  staff.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _badge(
                      staff.roleLabel,
                      (isOwner
                              ? AppTheme.warningColor
                              : AppTheme.primaryMaroon)
                          .withValues(alpha: 0.1),
                      isOwner ? AppTheme.warningColor : AppTheme.primaryMaroon,
                    ),
                    _badge(
                      staff.isActive ? 'Aktif' : 'Nonaktif',
                      statusColor.withValues(alpha: 0.12),
                      statusColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onToggleActive != null) ...[
            const SizedBox(width: 8),
            isBusy
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: staff.isActive,
                        activeThumbColor: AppTheme.primaryMaroon,
                        onChanged: onToggleActive,
                      ),
                      Text(
                        staff.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
          ],
        ],
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 44,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCashierSheet extends ConsumerStatefulWidget {
  const _AddCashierSheet();

  @override
  ConsumerState<_AddCashierSheet> createState() => _AddCashierSheetState();
}

class _AddCashierSheetState extends ConsumerState<_AddCashierSheet> {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final created = await ref
          .read(staffListProvider.notifier)
          .createCashier(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) return;
      Navigator.pop(context, created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tambah Akun Kasir',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryMaroon,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Akun baru otomatis memiliki role Kasir dan aktif.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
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
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                enabled: !_submitting,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap Kasir',
                  prefixIcon: Icon(Icons.person_outline, size: 20),
                ),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (text.isEmpty) return 'Nama kasir wajib diisi';
                  if (text.length < 2) return 'Nama minimal 2 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                enabled: !_submitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email Kasir',
                  hintText: 'kasir@konyoha.id',
                  prefixIcon: Icon(Icons.alternate_email, size: 20),
                ),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (text.isEmpty) return 'Email wajib diisi';
                  if (!_emailRegex.hasMatch(text)) {
                    return 'Format email tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                enabled: !_submitting,
                obscureText: _hidePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password Awal',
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
                validator: (v) {
                  if (v == null || v.length < 8) {
                    return 'Password minimal 8 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmController,
                enabled: !_submitting,
                obscureText: _hideConfirm,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Konfirmasi Password',
                  prefixIcon: const Icon(Icons.lock_reset, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hideConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _hideConfirm = !_hideConfirm),
                  ),
                ),
                validator: (v) {
                  if (v != _passwordController.text) {
                    return 'Konfirmasi password tidak cocok';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              CustomButton(
                text: 'Simpan Akun Kasir',
                color: AppTheme.primaryMaroon,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

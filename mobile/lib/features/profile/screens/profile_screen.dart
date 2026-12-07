import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/auth_service.dart';
import '../../claim/data/claim_api_service.dart';
import '../../../data/models/item_model.dart';
import '../../../shared/widgets/status_badge.dart';

/// Halaman Profil pengguna — aktivitas laporan & pengaturan akun
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  List<dynamic> _myReports = [];
  List<dynamic> _myClaims = [];
  bool _isLoading = true;
  bool _isClaimsLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMyReports();
    _fetchMyClaims();
  }

  Future<void> _fetchMyReports() async {
    setState(() => _isLoading = true);
    try {
      final token = await AuthService.getToken();
      final response = await http.get(
        Uri.parse('${AppConstants.apiBaseUrl}/laporan/saya'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _myReports = data['data'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMyClaims() async {
    if (mounted) setState(() => _isClaimsLoading = true);
    try {
      final claims = await ClaimApiService.getMyClaims();
      if (mounted) setState(() {
        _myClaims = claims;
        _isClaimsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isClaimsLoading = false);
    }
  }

  Future<void> _refreshProfile() async {
    await Future.wait([_fetchMyReports(), _fetchMyClaims()]);
  }

  // Data pengguna dari sesi login (AuthService)
  static String get _userName => AuthService.user?.nama ?? 'Pengguna';
  static String get _userEmail => AuthService.user?.email ?? '-';
  static String get _userRole => AuthService.user?.role ?? '-';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
          _buildHeader(context),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildStatsRow(),
                const SizedBox(height: 8),
                _buildSectionTitle('Laporan Saya', onRefresh: _fetchMyReports),
                _buildMyReportsList(context),
                const SizedBox(height: 8),
                _buildSectionTitle('Klaim Saya', onRefresh: _fetchMyClaims),
                _buildMyClaimsList(),
                const SizedBox(height: 8),
                _buildSectionTitle('Pengaturan Akun'),
                _buildMenuList(context),
                const SizedBox(height: 32),
              ],
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            // Avatar
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
              ),
              child: const Icon(Icons.person, size: 40, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              _userName,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_userEmail,
                    style: TextStyle(fontSize: 13, color: Colors.white70)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _userRole,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    int missing = _myReports.where((e) => e['jenis'] == 'kehilangan').length;
    int found = _myReports.where((e) => e['jenis'] == 'penemuan').length;
    final stats = [
      {'label': 'Laporan Hilang', 'value': missing.toString(), 'icon': Icons.crisis_alert},
      {'label': 'Laporan Temuan', 'value': found.toString(), 'icon': Icons.front_hand_outlined},
      {'label': 'Total Laporan', 'value': (missing + found).toString(), 'icon': Icons.assignment_outlined},
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: stats.map((s) {
          return Expanded(
            child: Column(
              children: [
                Icon(s['icon'] as IconData, size: 22, color: AppTheme.primary),
                const SizedBox(height: 6),
                Text(
                  s['value'] as String,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.onSurface),
                ),
                Text(
                  s['label'] as String,
                  style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSectionTitle(String title, {VoidCallback? onRefresh}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.onSurface),
            ),
          ),
          if (onRefresh != null)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh, size: 20),
            ),
        ],
      ),
    );
  }

  Widget _buildMyClaimsList() {
    if (_isClaimsLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_myClaims.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text('Belum ada klaim kepemilikan', style: TextStyle(color: AppTheme.onSurfaceVariant)),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: _myClaims.asMap().entries.map((entry) {
          final claim = Map<String, dynamic>.from(entry.value as Map);
          final note = claim['catatan_verifikasi']?.toString();
          final subtitle = 'Diajukan: ' + (claim['waktu_klaim']?.toString() ?? '-') +
              (note == null || note.isEmpty ? '' : '\nCatatan petugas: ' + note);
          return Column(
            children: [
              ListTile(
                title: Text(claim['nama_barang']?.toString() ?? 'Barang'),
                subtitle: Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: StatusBadge.fromString(claim['status_klaim']?.toString() ?? 'Menunggu', small: true),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text('Klaim ' + (claim['nama_barang']?.toString() ?? 'Barang')),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Status: ' + (claim['status_klaim']?.toString() ?? 'Menunggu')),
                          const SizedBox(height: 8),
                          Text('Rincian ciri khusus: ' + (claim['rincian_ciri_khusus']?.toString() ?? '-')),
                          if (claim['keterangan_klaim'] != null)
                            Text('Keterangan: ' + claim['keterangan_klaim'].toString()),
                          if (note != null && note.isNotEmpty)
                            Text('Catatan petugas: ' + note),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Tutup')),
                    ],
                  ),
                ),
              ),
              if (entry.key < _myClaims.length - 1)
                const Divider(height: 1, indent: 16, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMyReportsList(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_myReports.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Text('Belum ada laporan yang Anda buat', style: TextStyle(color: AppTheme.onSurfaceVariant)),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: _myReports.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                    image: item['foto_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(item['foto_url']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: item['foto_url'] == null
                      ? Icon(
                          item['jenis'] == 'penemuan' ? Icons.check_circle_outline : Icons.error_outline,
                          color: item['jenis'] == 'penemuan' ? AppTheme.secondary : AppTheme.error,
                        )
                      : null,
                ),
                title: Text(
                  item['nama_barang'],
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${item['waktu'].toString().substring(0, 10)} • ${item['jenis'] == 'penemuan' ? 'Ditemukan' : 'Hilang'}',
                  style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant),
                ),
                trailing: StatusBadge.fromString(item['status_laporan'], small: true),
                onTap: () {
                  final model = ItemModel(
                    id: item['id'],
                    jenis: item['jenis'],
                    namaBarang: item['nama_barang'],
                    kategori: item['kategori'] ?? '',
                    namaLokasi: item['lokasi'] ?? '',
                    gedung: item['gedung'] ?? '',
                    waktuDitemukan: DateTime.parse(item['waktu']),
                    statusLaporan: item['status_laporan'],
                    ciriTerlihat: '',
                    kondisiBarang: item['kondisi_barang'] ?? 'Tidak Diketahui',
                    storageLabel: item['storage_label'],
                    fotoUrl: item['foto_url'],
                  );
                  context.push('/barang/${model.id}', extra: model);
                },
              ),
              if (i < _myReports.length - 1)
                const Divider(height: 1, indent: 72, endIndent: 14),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMenuList(BuildContext context) {
    final menus = [
      _MenuItem(Icons.person_outline, 'Edit Profil', onTap: () async {
        await context.push('/profil/edit');
        if (mounted) setState(() {});
      }),
      if (AuthService.user?.isPetugas == true)
        _MenuItem(Icons.fact_check_outlined, 'Verifikasi Laporan', onTap: () => context.push('/admin/laporan')),
      if (AuthService.user?.isPetugas == true)
        _MenuItem(Icons.admin_panel_settings_outlined, 'Kelola Kategori & Lokasi', onTap: () => context.push('/admin/master')),
      if (AuthService.user?.isPetugas == true)
        _MenuItem(Icons.fact_check_outlined, 'Verifikasi Klaim & Serah Terima', onTap: () => context.push('/admin/workflow')),
      if (AuthService.user?.isPetugas == true)
        _MenuItem(Icons.analytics_outlined, 'Laporan & Statistik', onTap: () => context.push('/admin/statistik')),
      _MenuItem(Icons.notifications_outlined, 'Preferensi Notifikasi', onTap: () {}),
      _MenuItem(Icons.help_outline, 'Bantuan & FAQ', onTap: () {}),
      _MenuItem(Icons.info_outline, 'Tentang Aplikasi', onTap: () {}),
      _MenuItem(Icons.logout, 'Keluar', isDestructive: true, onTap: () {
        // Ambil router sekarang: setelah dialog ditutup & await, layar ini bisa sudah hilang
        final router = GoRouter.of(context);
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Keluar'),
            content: const Text('Anda yakin ingin keluar dari akun?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal')),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await AuthService.logout();
                  router.go('/login');
                },
                style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
                child: const Text('Keluar'),
              ),
            ],
          ),
        );
      }),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: menus.asMap().entries.map((entry) {
          final i = entry.key;
          final menu = entry.value;
          return Column(
            children: [
              ListTile(
                leading: Icon(
                  menu.icon,
                  size: 22,
                  color: menu.isDestructive ? AppTheme.error : AppTheme.onSurfaceVariant,
                ),
                title: Text(
                  menu.label,
                  style: TextStyle(
                    fontSize: 14,
                    color: menu.isDestructive ? AppTheme.error : AppTheme.onSurface,
                  ),
                ),
                trailing: menu.isDestructive
                    ? null
                    : const Icon(Icons.chevron_right,
                        size: 18, color: AppTheme.onSurfaceVariant),
                onTap: menu.onTap,
              ),
              if (i < menus.length - 1)
                const Divider(height: 1, indent: 56, endIndent: 14),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final bool isDestructive;
  final VoidCallback onTap;
  const _MenuItem(this.icon, this.label,
      {this.isDestructive = false, required this.onTap});
}

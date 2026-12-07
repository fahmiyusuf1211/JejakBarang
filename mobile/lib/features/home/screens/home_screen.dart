import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/item_model.dart';
import '../../../shared/widgets/item_card.dart';
import '../data/home_api_service.dart';

/// Layar Beranda — implementasi desain Stitch screen.png
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final HomeApiService _apiService = HomeApiService();
  int _selectedCategoryIndex = 0;
  final _searchController = TextEditingController();
  List<ItemModel> _items = [];
  Map<String, dynamic> _campusStats = {
    'total_kembali': 0,
    'tingkat_kembali': 0,
    'jumlah_pos': 0,
    'total_kehilangan': 0,
    'total_temuan': 0
  };
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _items = DummyData.foundItems;
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Memuat feed laporan & data statistik dari REST API Laravel
  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final selectedCategoryId =
          AppConstants.defaultKategori[_selectedCategoryIndex]['id'] as int;

      final results = await Future.wait([
        _apiService
            .getFeedLaporan(
              jenis: 'semua',
              kategoriId: selectedCategoryId,
            )
            .catchError((_) => DummyData.foundItems),
        _apiService.getStatistik(),
      ]);

      if (!mounted) return;

      setState(() {
        _items = results[0] as List<ItemModel>;
        _campusStats = results[1] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[HomeScreen] Gagal mengambil data backend: $e');
      if (!mounted) return;
      setState(() {
        if (_items.isEmpty) {
          _items = DummyData.foundItems;
        }
        _isLoading = false;
        _errorMessage =
            'Tidak dapat terhubung ke server Laravel (${AppConstants.baseUrl}). Menampilkan data cadangan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        color: AppTheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(context),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroBanner(context),
                  _buildSearchBar(context),
                  _buildActionCards(context),
                  _buildCategoryChips(context),
                  _buildFeedHeader(context),
                  _buildItemGrid(context),
                  _buildPoskoSection(context),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top App Bar ───────────────────────────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      floating: false,
      expandedHeight: 0,
      toolbarHeight: 64,
      backgroundColor: AppTheme.surfaceContainerLowest.withOpacity(0.95),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black.withOpacity(0.06),
      titleSpacing: AppConstants.marginHorizontal,
      title: Row(
        children: [
          // App logo placeholder
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.travel_explore, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jejak Barang',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                  letterSpacing: -0.3,
                  height: 1.1,
                ),
              ),
              Text(
                'Beranda',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.onSurfaceVariant,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Campus selector chip
        Container(
          margin: const EdgeInsets.symmetric(vertical: 14),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              const Icon(Icons.apartment_outlined,
                  size: 14, color: AppTheme.primary),
              const SizedBox(width: 4),
              const Text(
                'Kampus Utama',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurface),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Notification bell
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined, size: 24),
              onPressed: () => context.go('/notifikasi'),
              color: AppTheme.onSurfaceVariant,
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppTheme.error,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppTheme.surfaceContainerLowest, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        // Profile avatar
        GestureDetector(
          onTap: () => context.go('/profil'),
          child: Container(
            margin: const EdgeInsets.only(right: 16, top: 16, bottom: 16),
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 18),
          ),
        ),
      ],
    );
  }

  // ─── Hero Banner ───────────────────────────────────────────────────────────
  Widget _buildHeroBanner(BuildContext context) {
    final stats = _campusStats;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF), Color(0xFF1E3A8A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badges row
                Row(
                  children: [
                    _statusPill('Siap Siaga Kampus', animated: true),
                    const SizedBox(width: 8),
                    const Text(
                      '• Terintegrasi Satpam',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Headline
                const Text(
                  'Ada barang tertinggal\nhari ini?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Jangan panik! Komunitas mahasiswa dan\npos satpam siap saling bantu menelusuri\njejak barangmu.',
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.8),
                      height: 1.5),
                ),
                const SizedBox(height: 16),
                // Stats row
                Row(
                  children: [
                    _statCard('${stats['total_kembali']}', 'Total\nKembali',
                        Colors.white),
                    const SizedBox(width: 8),
                    _statCard('${stats['tingkat_kembali']}%',
                        'Tingkat\nKembali', const Color(0xFF6EE7B7)),
                    const SizedBox(width: 8),
                    _statCard('${stats['jumlah_pos']} Pos', 'Lokasi\nPenitipan',
                        Colors.white),
                  ],
                ),
              ],
            ),
            // Decorative icon
            Positioned(
              right: -16,
              bottom: -16,
              child: Icon(
                Icons.travel_explore,
                size: 120,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String label, {bool animated = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFF6EE7B7),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 10, color: Colors.white70, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Search Bar ────────────────────────────────────────────────────────────
  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GestureDetector(
        onTap: () => context.go('/cari'),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search,
                  size: 22, color: AppTheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Cari KTM, tumbler, helm, kunci motor...',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.onSurfaceVariant.withOpacity(0.7),
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.tune, size: 18, color: AppTheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Twin Action Cards ─────────────────────────────────────────────────────
  Widget _buildActionCards(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          // Saya Hilang Barang
          Expanded(
            child: _ActionCard(
              icon: Icons.crisis_alert,
              iconBg: AppTheme.errorContainer,
              iconColor: AppTheme.onErrorContainer,
              badge: 'Darurat',
              badgeColor: AppTheme.errorContainer,
              badgeTextColor: AppTheme.error,
              title: 'Saya Hilang Barang',
              subtitle: 'Buat laporan pencarian cepat ke seluruh fakultas',
              ctaText: 'Buat Tiket',
              ctaColor: AppTheme.error,
              bgColor: AppTheme.surfaceContainerLowest,
              onTap: () => context.push('/laporan/hilang'),
            ),
          ),
          const SizedBox(width: 12),
          // Saya Menemukan
          Expanded(
            child: _ActionCard(
              icon: Icons.front_hand_outlined,
              iconBg: Colors.white.withOpacity(0.3),
              iconColor: Colors.white,
              badge: 'Pahala +1',
              badgeColor: AppTheme.secondaryContainer,
              badgeTextColor: AppTheme.onSecondaryContainer,
              title: 'Saya Menemukan',
              subtitle: 'Amankan barang teman kampus & catat titik temu',
              ctaText: 'Laporkan Temuan',
              ctaColor: const Color(0xFF6EE7B7),
              bgColor: AppTheme.primaryContainer,
              titleColor: Colors.white,
              subtitleColor: Colors.white70,
              onTap: () => context.push('/laporan/temuan'),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Category Filter Chips ─────────────────────────────────────────────────
  Widget _buildCategoryChips(BuildContext context) {
    final categories = AppConstants.defaultKategori;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kategori Populer',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurface),
              ),
              Text(
                'Geser untuk filter',
                style:
                    TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isActive = _selectedCategoryIndex == index;
              return GestureDetector(
                onTap: () {
                  if (_selectedCategoryIndex != index) {
                    setState(() => _selectedCategoryIndex = index);
                    _fetchData();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color:
                        isActive ? AppTheme.primary : AppTheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                                color: AppTheme.primary.withOpacity(0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2))
                          ]
                        : null,
                  ),
                  child: Text(
                    cat['nama'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color:
                          isActive ? Colors.white : AppTheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── Feed Header ───────────────────────────────────────────────────────────
  Widget _buildFeedHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 20, color: AppTheme.secondary),
                  const SizedBox(width: 6),
                  const Text(
                    'Barang Terbaru Ditemukan',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurface),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => context.go('/cari'),
                child: Row(
                  children: const [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary),
                    ),
                    Icon(Icons.chevron_right,
                        size: 16, color: AppTheme.primary),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Sudah diamankan oleh pelapor atau dititipkan di satpam kampus.',
            style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ─── Item Grid ─────────────────────────────────────────────────────────────
  Widget _buildItemGrid(BuildContext context) {
    if (_isLoading && _items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: AppTheme.primary),
              ),
              SizedBox(height: 12),
              Text(
                'Memuat data dari database kampus...',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.outlineVariant),
          ),
          child: Column(
            children: [
              const Icon(Icons.inventory_2_outlined,
                  size: 48, color: AppTheme.outline),
              const SizedBox(height: 12),
              const Text(
                'Belum Ada Laporan',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurface),
              ),
              const SizedBox(height: 4),
              const Text(
                'Belum ada laporan barang yang sesuai dengan filter kategori ini.',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _fetchData,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.errorContainer.withOpacity(0.4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: AppTheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style:
                          const TextStyle(fontSize: 11, color: AppTheme.error),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh,
                        size: 16, color: AppTheme.error),
                    onPressed: _fetchData,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.65,
            ),
            itemCount: _items.length,
            itemBuilder: (context, index) {
              final item = _items[index];
              return ItemCard(
                item: item,
                onTap: () async {
                  await context.push('/barang/${item.id}', extra: item);
                  // Status bisa berubah (verifikasi/pencocokan petugas), muat ulang daftar
                  if (mounted) _fetchData();
                },
                onClaim:
                    item.statusLaporan == 'Cocok' && item.idPencocokan != null
                        ? () => context.push('/klaim/${item.idPencocokan}')
                        : null,
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── Posko Section ─────────────────────────────────────────────────────────
  Widget _buildPoskoSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.assured_workload_outlined,
                  size: 22, color: AppTheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Posko Pengambilan Resmi',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.onSurface),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Buka 24 Jam',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Barang berharga (KTM, laptop, dompet, kunci kendaraan) wajib diserahkan ke Lobby Rektorat Lt. 1 (Satpam Induk) untuk verifikasi identitas resmi.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.onSurfaceVariant,
                        height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _poskoButton(
                        icon: Icons.call_outlined,
                        label: 'Hotline Satpam: Ext 109',
                        color: AppTheme.secondary,
                        bgColor: AppTheme.surfaceContainerLowest,
                        onTap: () {},
                      ),
                      _poskoButton(
                        icon: Icons.map_outlined,
                        label: 'Petunjuk Arah Rektorat',
                        color: AppTheme.primary,
                        bgColor: AppTheme.primary.withOpacity(0.08),
                        onTap: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _poskoButton({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Action Card Widget ───────────────────────────────────────────────────────
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badge;
  final Color badgeColor;
  final Color badgeTextColor;
  final String title;
  final String subtitle;
  final String ctaText;
  final Color ctaColor;
  final Color bgColor;
  final Color? titleColor;
  final Color? subtitleColor;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.badge,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.title,
    required this.subtitle,
    required this.ctaText,
    required this.ctaColor,
    required this.bgColor,
    this.titleColor,
    this.subtitleColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: iconBg, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 24, color: iconColor),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: badgeTextColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: titleColor ?? AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: subtitleColor ?? AppTheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  ctaText,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ctaColor),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, size: 14, color: ctaColor),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

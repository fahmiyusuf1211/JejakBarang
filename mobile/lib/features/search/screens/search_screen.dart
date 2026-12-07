import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/data/home_api_service.dart';
import '../../../data/models/item_model.dart';
import '../../../shared/widgets/item_card.dart';
import 'package:go_router/go_router.dart';

/// Halaman Cari — pencarian & filter barang temuan
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  final _apiService = HomeApiService();
  Timer? _debounce;
  int _selectedCategory = 0;
  List<ItemModel> _results = [];
  bool _isSearching = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Sama dengan kategori di database (lihat AppConstants.defaultKategori)
  final _categories = AppConstants.defaultKategori;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Dipanggil setiap teks berubah; menunda request 400 ms setelah berhenti mengetik.
  void _doSearch(String query) {
    setState(() => _isSearching = query.isNotEmpty);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _loadResults);
  }

  /// Ambil hasil dari GET /api/laporan dengan keyword + filter kategori.
  Future<void> _loadResults() async {
    final query = _searchController.text;
    final kategoriId = _categories[_selectedCategory]['id'] as int;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _apiService.getFeedLaporan(
        kategoriId: kategoriId,
        keyword: query,
      );
      // Abaikan hasil lama jika pengguna sudah mengubah pencarian
      if (!mounted || query != _searchController.text) return;
      setState(() {
        _results = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _results = [];
        _isLoading = false;
        _errorMessage = 'Tidak dapat memuat hasil. Periksa koneksi ke server.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const Text('Cari Barang',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [SizedBox(width: 16)],
      ),
      body: Column(
        children: [
          // Search input
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              onChanged: _doSearch,
              decoration: InputDecoration(
                hintText: 'Cari nama barang, lokasi, kategori...',
                prefixIcon: const Icon(Icons.search,
                    size: 22, color: AppTheme.onSurfaceVariant),
                suffixIcon: _isSearching
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          _doSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Category filter
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final isActive = _selectedCategory == i;
                return GestureDetector(
                  onTap: () {
                    if (_selectedCategory == i) return;
                    setState(() => _selectedCategory = i);
                    _loadResults();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppTheme.primary
                          : AppTheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _categories[i]['nama'] as String,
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
          const SizedBox(height: 12),
          // Results
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_outlined,
                                size: 64, color: AppTheme.outline),
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage ?? 'Tidak ada hasil ditemukan',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.65,
                        ),
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          return ItemCard(
                            item: item,
                            onTap: () async {
                              await context.push('/barang/${item.id}',
                                  extra: item);
                              if (mounted) _loadResults();
                            },
                            onClaim: item.statusLaporan == 'Cocok' &&
                                    item.idPencocokan != null
                                ? () =>
                                    context.push('/klaim/${item.idPencocokan}')
                                : null,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

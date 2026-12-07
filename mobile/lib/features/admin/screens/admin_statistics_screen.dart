import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/master_data_service.dart';

class AdminStatisticsScreen extends StatefulWidget {
  const AdminStatisticsScreen({super.key});
  @override
  State<AdminStatisticsScreen> createState() => _AdminStatisticsScreenState();
}

class _AdminStatisticsScreenState extends State<AdminStatisticsScreen> {
  DateTime _start = DateTime.now().subtract(const Duration(days: 29));
  DateTime _end = DateTime.now();
  int _categoryId = 0;
  List<Map<String, dynamic>> _categories = [];
  Map<String, dynamic>? _report;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _load();
  }

  Future<void> _loadCategories() async {
    try {
      final rows = await MasterDataService.kategori();
      if (mounted) setState(() => _categories = rows);
    } catch (_) {}
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  String _dateLabel(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  int _number(String key) => (_report?[key] as num?)?.toInt() ?? 0;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final params = <String, String>{
        'tanggal_mulai': _date(_start),
        'tanggal_selesai': _date(_end),
        if (_categoryId != 0) 'id_kategori': _categoryId.toString(),
      };
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/admin/statistik/analisis').replace(queryParameters: params);
      final response = await http.get(uri, headers: AuthService.headers());
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || body['success'] != true) {
        throw Exception(body['message']?.toString() ?? 'Analisis gagal dimuat');
      }
      if (mounted) setState(() => _report = Map<String, dynamic>.from(body['data'] as Map));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickPeriod() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _start, end: _end),
      helpText: 'Pilih periode analisis',
    );
    if (range == null || !mounted) return;
    setState(() {
      _start = range.start;
      _end = range.end;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trend = List<Map<String, dynamic>>.from(
      (_report?['tren_harian'] as List<dynamic>? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    final hotspots = List<Map<String, dynamic>>.from(
      (_report?['lokasi_rawan'] as List<dynamic>? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    final recommendations = List<dynamic>.from(_report?['rekomendasi'] as List<dynamic>? ?? []);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan & Statistik')),
      body: _loading && _report == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.date_range_outlined),
                      title: const Text('Periode'),
                      subtitle: Text('${_dateLabel(_start)} – ${_dateLabel(_end)}'),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: _pickPeriod,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _categoryId,
                    decoration: const InputDecoration(labelText: 'Kategori laporan', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('Semua kategori')),
                      ..._categories.map((row) => DropdownMenuItem<int>(
                            value: (row['id_kategori'] as num).toInt(),
                            child: Text(row['nama_kategori']?.toString() ?? ''),
                          )),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _categoryId = value);
                      _load();
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) Card(color: theme.colorScheme.errorContainer, child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!))),
                  if (_loading) const LinearProgressIndicator(),
                  if (_report != null) ...[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _SummaryCard(label: 'Total laporan', value: _number('total_laporan').toString(), icon: Icons.assignment_outlined),
                        _SummaryCard(label: 'Kehilangan', value: _number('total_kehilangan').toString(), icon: Icons.search_off_outlined),
                        _SummaryCard(label: 'Penemuan', value: _number('total_temuan').toString(), icon: Icons.inventory_2_outlined),
                        _SummaryCard(label: 'Pencocokan', value: _number('total_pencocokan').toString(), icon: Icons.compare_arrows_outlined),
                        _SummaryCard(label: 'Klaim', value: _number('total_klaim').toString(), icon: Icons.verified_user_outlined),
                        _SummaryCard(label: 'Dikembalikan', value: _number('total_pengembalian').toString(), icon: Icons.assignment_turned_in_outlined),
                        _SummaryCard(label: 'Tingkat kembali', value: '${_report!['tingkat_kembali_persen'] ?? 0}%', icon: Icons.insights_outlined),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _SectionCard(
                      title: 'Status Laporan',
                      child: _StatusList(statuses: Map<String, dynamic>.from(_report!['status_laporan'] as Map? ?? {})),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(title: 'Tren Harian', child: _TrendChart(rows: trend)),
                    const SizedBox(height: 12),
                    _SectionCard(title: 'Lokasi Rawan', child: _HotspotList(rows: hotspots)),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Rekomendasi Pencegahan',
                      child: Column(
                        children: recommendations.map((text) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.shield_outlined),
                          title: Text(text.toString()),
                        )).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 155,
        child: Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text(label),
          ]),
        )),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ]),
      ));
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.rows});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('Tidak ada data untuk periode ini.');
    final points = rows.length > 14 ? rows.sublist(rows.length - 14) : rows;
    final maximum = points.fold<int>(1, (current, row) {
      final reports = ((row['kehilangan'] as num?)?.toInt() ?? 0) + ((row['penemuan'] as num?)?.toInt() ?? 0);
      final returns = (row['pengembalian'] as num?)?.toInt() ?? 0;
      return [current, reports, returns].reduce((a, b) => a > b ? a : b);
    });
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Wrap(spacing: 14, children: [
        _Legend(color: Color(0xFF1D4ED8), label: 'Laporan'),
        _Legend(color: Color(0xFF10B981), label: 'Pengembalian'),
      ]),
      const SizedBox(height: 16),
      SizedBox(height: 150, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: points.map((row) {
        final reports = ((row['kehilangan'] as num?)?.toInt() ?? 0) + ((row['penemuan'] as num?)?.toInt() ?? 0);
        final returns = (row['pengembalian'] as num?)?.toInt() ?? 0;
        final date = row['tanggal']?.toString() ?? '';
        final label = date.length >= 10 ? date.substring(8) : date;
        return Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: _bar(reports, maximum, const Color(0xFF1D4ED8))),
              const SizedBox(width: 2),
              Expanded(child: _bar(returns, maximum, const Color(0xFF10B981))),
            ])),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(fontSize: 9)),
          ]),
        ));
      }).toList())),
    ]);
  }

  Widget _bar(int value, int maximum, Color color) => Container(
        height: value == 0 ? 2 : 100 * value / maximum,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12)),
      ]);
}

class _HotspotList extends StatelessWidget {
  const _HotspotList({required this.rows});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('Tidak ada lokasi rawan untuk periode ini.');
    return Column(children: rows.map((row) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.location_on_outlined),
      title: Text('${row['nama_lokasi'] ?? '-'} · ${row['gedung'] ?? '-'}'),
      trailing: Text('${row['jumlah_laporan'] ?? 0}'),
    )).toList());
  }
}


class _StatusList extends StatelessWidget {
  const _StatusList({required this.statuses});
  final Map<String, dynamic> statuses;

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) return const Text('Tidak ada laporan pada periode ini.');
    return Column(
      children: statuses.entries.map((entry) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(entry.key),
        trailing: Text(entry.value.toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
      )).toList(),
    );
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});
  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  bool _loading = false;
  List<Map<String, dynamic>> _reports = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final response = await http.get(
        Uri.parse(AppConstants.apiBaseUrl + '/admin/laporan/menunggu'),
        headers: AuthService.headers(),
      );
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || body['success'] != true) {
        throw Exception(body['message']?.toString() ?? 'Antrean laporan gagal dimuat');
      }
      _reports = (body['data'] as List<dynamic>? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Exception: ', ''));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _verify(Map<String, dynamic> report, bool approve) async {
    final note = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Verifikasi laporan?' : 'Tolak laporan?'),
        content: TextField(
          controller: note,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Catatan petugas'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (accepted != true) {
      note.dispose();
      return;
    }
    try {
      final path = '/laporan/' + report['jenis'].toString() + '/' + report['id_asli'].toString() + '/status';
      final response = await http.patch(
        Uri.parse(AppConstants.apiBaseUrl + path),
        headers: AuthService.headers(),
        body: jsonEncode({
          'status': approve ? 'Terverifikasi' : 'Ditolak',
          'catatan': note.text.trim(),
        }),
      );
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300 && body['success'] == true) {
        await _load();
        _message(approve ? 'Laporan terverifikasi dan dipublikasikan' : 'Laporan ditolak');
      } else {
        _message(body['message']?.toString() ?? 'Status laporan gagal disimpan');
      }
    } catch (_) {
      _message('Tidak dapat terhubung ke server');
    }
    note.dispose();
  }

  void _showDetails(Map<String, dynamic> report) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(report['nama_barang']?.toString() ?? 'Laporan'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (report['foto_url'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    report['foto_url'].toString(),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(height: 100, child: Center(child: Text('Foto tidak dapat dimuat'))),
                  ),
                ),
              const SizedBox(height: 12),
              Text('Jenis: ' + (report['jenis'] == 'kehilangan' ? 'Kehilangan' : 'Penemuan')),
              Text('Pelapor: ' + (report['nama_pelapor']?.toString() ?? '-') + ' · ' + (report['email_pelapor']?.toString() ?? '-')),
              Text('Kategori: ' + (report['kategori']?.toString() ?? '-')),
              Text('Lokasi: ' + (report['lokasi']?.toString() ?? '-') + ' · ' + (report['gedung']?.toString() ?? '-')),
              Text('Waktu: ' + (report['waktu']?.toString() ?? '-')),
              Text('Warna/merek: ' + (report['warna']?.toString() ?? '-') + ' / ' + (report['merek']?.toString() ?? '-')),
              if (report['kondisi_barang'] != null) Text('Kondisi: ' + report['kondisi_barang'].toString()),
              Text('Ciri: ' + (report['ciri']?.toString() ?? '-')),
              Text('Keterangan: ' + (report['keterangan']?.toString() ?? '-')),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Tutup'))],
      ),
    );
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Verifikasi Laporan'),
          actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: _reports.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 150),
                          Center(child: Icon(Icons.fact_check_outlined, size: 44)),
                          SizedBox(height: 12),
                          Center(child: Text('Tidak ada laporan menunggu verifikasi')),
                        ],
                      )
                    : ListView.builder(
                        itemCount: _reports.length,
                        itemBuilder: (context, index) {
                          final report = _reports[index];
                          final kind = report['jenis'] == 'kehilangan' ? 'Kehilangan' : 'Penemuan';
                          final summary = kind + ' · ' + (report['nama_pelapor']?.toString() ?? '-') +
                              '\n' + (report['kategori']?.toString() ?? '-') + ' · ' + (report['lokasi']?.toString() ?? '-');
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: ListTile(
                              leading: report['foto_url'] == null
                                  ? const CircleAvatar(child: Icon(Icons.inventory_2_outlined))
                                  : CircleAvatar(backgroundImage: NetworkImage(report['foto_url'].toString())),
                              title: Text(report['nama_barang']?.toString() ?? 'Barang'),
                              subtitle: Text(summary),
                              isThreeLine: true,
                              onTap: () => _showDetails(report),
                              trailing: PopupMenuButton<bool>(
                                onSelected: (approve) => _verify(report, approve),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: true, child: Text('Verifikasi')),
                                  PopupMenuItem(value: false, child: Text('Tolak')),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
      );
}

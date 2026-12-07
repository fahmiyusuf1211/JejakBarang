import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/widgets/photo_picker_field.dart';

class AdminWorkflowScreen extends StatefulWidget {
  const AdminWorkflowScreen({super.key});
  @override
  State<AdminWorkflowScreen> createState() => _AdminWorkflowScreenState();
}

class _AdminWorkflowScreenState extends State<AdminWorkflowScreen> {
  String _view = 'klaim';
  bool _loading = false;
  List<dynamic> _items = [];
  String get _base => AppConstants.apiBaseUrl;
  Map<String, String> get _headers => AuthService.headers();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final path = switch (_view) {
        'siap' => '/admin/pengembalian/menunggu',
        'riwayat' => '/admin/pengembalian/riwayat',
        _ => '/admin/klaim',
      };
      final response =
          await http.get(Uri.parse(_base + path), headers: _headers);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        _items = body['data'] as List<dynamic>? ?? [];
      } else {
        _message(body['message']?.toString() ?? 'Data gagal dimuat');
      }
    } catch (_) {
      _message('Tidak dapat terhubung ke server');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _verify(Map<String, dynamic> item, bool approve) async {
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approve ? 'Setujui klaim?' : 'Tolak klaim?'),
        content: TextField(
            controller: note,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Catatan petugas')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Proses')),
        ],
      ),
    );
    if (confirmed != true) {
      note.dispose();
      return;
    }
    try {
      final response = await http.patch(
        Uri.parse(_base + '/admin/klaim/' + item['id_klaim'].toString()),
        headers: _headers,
        body: jsonEncode({
          'hasil_verifikasi': approve ? 'Terverifikasi' : 'Ditolak',
          'catatan_verifikasi': note.text.trim(),
        }),
      );
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['success'] == true) {
        await _load();
        _message(approve
            ? 'Klaim disetujui. Barang siap diserahterimakan.'
            : 'Klaim ditolak.');
      } else {
        _message(body['message']?.toString() ?? 'Klaim gagal diproses');
      }
    } catch (_) {
      _message('Tidak dapat terhubung ke server');
    }
    note.dispose();
  }

  Future<void> _return(Map<String, dynamic> item) async {
    final condition = TextEditingController();
    XFile? proof;
    var identityChecked = false;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Serah terima: ${item['nama_barang'] ?? 'Barang'}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Penerima: ${item['nama_pemilik'] ?? '-'}'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: condition,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Kondisi akhir barang *',
                        border: OutlineInputBorder()),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: identityChecked,
                    onChanged: (value) =>
                        setSheetState(() => identityChecked = value ?? false),
                    title: const Text(
                        'Identitas asli penerima sudah dicocokkan dengan data klaim'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  PhotoPickerField(
                    label: 'Foto bukti serah-terima bertanda tangan *',
                    onChanged: (file) => setSheetState(() => proof = file),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: condition.text.trim().isEmpty ||
                              !identityChecked ||
                              proof == null
                          ? null
                          : () => Navigator.pop(sheetContext, true),
                      icon: const Icon(Icons.assignment_turned_in_outlined),
                      label: const Text('Simpan Serah Terima'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || proof == null) {
      condition.dispose();
      return;
    }
    try {
      final token = await AuthService.getToken();
      final request = http.MultipartRequest(
          'POST', Uri.parse(_base + '/admin/pengembalian'));
      request.headers.addAll({
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer ${token}',
      });
      request.fields.addAll({
        'id_verifikasi': item['id_verifikasi'].toString(),
        'kondisi_akhir': condition.text.trim(),
        'identitas_terverifikasi': '1',
      });
      request.files.add(
          await http.MultipartFile.fromPath('bukti_serah_terima', proof!.path));
      final streamed =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          body['success'] == true) {
        await _load();
        _message('Serah terima dan bukti berhasil dicatat');
      } else {
        final errors = body['errors'];
        final first =
            errors is Map && errors.isNotEmpty ? errors.values.first : null;
        _message(first is List && first.isNotEmpty
            ? first.first.toString()
            : (body['message']?.toString() ?? 'Serah terima gagal dicatat'));
      }
    } catch (error) {
      _message('Serah terima gagal: ${error}');
    }
    condition.dispose();
  }

  void _showProof(Map<String, dynamic> item) {
    final url = item['bukti_serah_terima']?.toString();
    if (url == null || url.isEmpty) {
      _message('Tidak ada foto bukti pada transaksi ini');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(
            url,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator()),
            errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Bukti tidak dapat dimuat')),
          ),
        ),
      ),
    );
  }

  void _showImage(String? url, String label) {
    if (url == null || url.isEmpty) {
      _message(label + ' tidak dilampirkan');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(
            url,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator()),
            errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Foto tidak dapat dimuat')),
          ),
        ),
      ),
    );
  }

  void _message(String value) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Verifikasi & Pengembalian'),
          actions: [
            IconButton(
              tooltip: 'Muat ulang antrean',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'klaim', label: Text('Klaim')),
                  ButtonSegment(value: 'siap', label: Text('Siap Serah')),
                  ButtonSegment(value: 'riwayat', label: Text('Riwayat')),
                ],
                selected: {_view},
                onSelectionChanged: (value) {
                  setState(() => _view = value.first);
                  _load();
                },
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: _items.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 110),
                                Icon(
                                    _view == 'riwayat'
                                        ? Icons.history
                                        : Icons.inbox_outlined,
                                    size: 44,
                                    color:
                                        Theme.of(context).colorScheme.outline),
                                const SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    _view == 'klaim'
                                        ? 'Tidak ada klaim menunggu verifikasi'
                                        : _view == 'siap'
                                            ? 'Belum ada klaim disetujui yang menunggu serah terima. Pastikan masuk sebagai Petugas, lalu segarkan antrean.'
                                            : 'Riwayat bertambah setelah petugas menyimpan bukti serah terima.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              itemCount: _items.length,
                              itemBuilder: (context, index) {
                                final item = Map<String, dynamic>.from(
                                    _items[index] as Map);
                                final title =
                                    item['nama_barang']?.toString() ?? 'Barang';
                                final subtitle = switch (_view) {
                                  'siap' =>
                                    'Pemilik: ${item['nama_pemilik'] ?? '-'}',
                                  'riwayat' =>
                                    'Pemilik: ${item['nama_pemilik'] ?? '-'} · Petugas: ${item['nama_petugas'] ?? '-'}\nKondisi: ${item['kondisi_akhir'] ?? '-'} · ${item['waktu_pengembalian'] ?? ''}',
                                  _ =>
                                    'Pengklaim: ${item['nama_pengklaim'] ?? '-'} · ${item['email_pengklaim'] ?? '-'}\nLaporan kehilangan: ${item['nama_barang_hilang'] ?? '-'} · ${item['ciri_khusus'] ?? '-'}\nRincian klaim: ${item['rincian_ciri_khusus'] ?? '-'}',
                                };
                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 6),
                                  child: ListTile(
                                    title: Text(title),
                                    subtitle: Text(subtitle),
                                    isThreeLine: _view != 'siap',
                                    onTap: _view == 'riwayat'
                                        ? () => _showProof(item)
                                        : null,
                                    trailing: _view == 'siap'
                                        ? FilledButton(
                                            onPressed: () => _return(item),
                                            child: const Text('Serahkan'))
                                        : _view == 'klaim'
                                            ? Wrap(
                                                spacing: 0,
                                                children: [
                                                  IconButton(
                                                    tooltip:
                                                        'Lihat barang temuan',
                                                    onPressed: () => _showImage(
                                                        item['foto']
                                                            ?.toString(),
                                                        'Foto barang'),
                                                    icon: const Icon(
                                                        Icons.image_outlined),
                                                  ),
                                                  if (item[
                                                          'bukti_kepemilikan'] !=
                                                      null)
                                                    IconButton(
                                                      tooltip:
                                                          'Lihat bukti pemilik',
                                                      onPressed: () => _showImage(
                                                          item['bukti_kepemilikan']
                                                              ?.toString(),
                                                          'Bukti kepemilikan'),
                                                      icon: const Icon(Icons
                                                          .receipt_long_outlined),
                                                    ),
                                                  PopupMenuButton<bool>(
                                                    onSelected: (approve) =>
                                                        _verify(item, approve),
                                                    itemBuilder: (_) => const [
                                                      PopupMenuItem(
                                                          value: true,
                                                          child:
                                                              Text('Setujui')),
                                                      PopupMenuItem(
                                                          value: false,
                                                          child: Text('Tolak')),
                                                    ],
                                                  ),
                                                ],
                                              )
                                            : const Icon(
                                                Icons.receipt_long_outlined),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      );
}

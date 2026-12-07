import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';

class AdminMasterScreen extends StatefulWidget {
  const AdminMasterScreen({super.key});

  @override
  State<AdminMasterScreen> createState() => _AdminMasterScreenState();
}

class _AdminMasterScreenState extends State<AdminMasterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _building = TextEditingController();
  final _description = TextEditingController();

  String _kind = 'kategori';
  int? _editingId;
  List<Map<String, dynamic>> _rows = [];
  bool _loading = false;
  bool _saving = false;
  String? _error;

  String get _base => AppConstants.apiBaseUrl;
  Map<String, String> get _headers => AuthService.headers();
  bool get _isCategory => _kind == 'kategori';
  String get _nameKey => _isCategory ? 'nama_kategori' : 'nama_lokasi';
  String get _idKey => _isCategory ? 'id_kategori' : 'id_lokasi';
  String get _descriptionKey => _isCategory ? 'deskripsi_kategori' : 'keterangan_lokasi';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _building.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse(_base + '/' + _kind), headers: _headers);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || body['success'] != true) {
        throw Exception(body['message']?.toString() ?? 'Data gagal dimuat');
      }
      _rows = (body['data'] as List<dynamic>? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (error) {
      _error = error.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _startNew() {
    _clearEditor();
    setState(() => _editingId = 0);
  }

  void _startEdit(Map<String, dynamic> row) {
    _name.text = row[_nameKey]?.toString() ?? '';
    _building.text = row['gedung']?.toString() ?? '';
    _description.text = row[_descriptionKey]?.toString() ?? '';
    setState(() => _editingId = (row[_idKey] as num).toInt());
  }

  void _clearEditor() {
    _editingId = null;
    _name.clear();
    _building.clear();
    _description.clear();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final payload = <String, String>{
      _nameKey: _name.text.trim(),
      _descriptionKey: _description.text.trim(),
      if (!_isCategory) 'gedung': _building.text.trim(),
    };
    final isNew = _editingId == 0;
    final uri = isNew
        ? Uri.parse(_base + '/admin/' + _kind)
        : Uri.parse(_base + '/admin/' + _kind + '/' + _editingId.toString());
    try {
      final response = isNew
          ? await http.post(uri, headers: _headers, body: jsonEncode(payload))
          : await http.put(uri, headers: _headers, body: jsonEncode(payload));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300 || body['success'] != true) {
        throw Exception(body['message']?.toString() ?? 'Data gagal disimpan');
      }
      _clearEditor();
      await _load();
      _message('Data berhasil disimpan');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus data?'),
        content: const Text('Data yang sudah dipakai laporan tidak dapat dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final uri = Uri.parse(_base + '/admin/' + _kind + '/' + row[_idKey].toString());
      final response = await http.delete(uri, headers: _headers);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['success'] == true) {
        await _load();
      } else {
        _message(body['message']?.toString() ?? 'Data gagal dihapus');
      }
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _editor() => Card(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(_editingId == 0 ? 'Tambah ' + (_isCategory ? 'Kategori' : 'Lokasi') : 'Edit ' + (_isCategory ? 'Kategori' : 'Lokasi'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _name,
            decoration: InputDecoration(labelText: _isCategory ? 'Nama kategori' : 'Nama lokasi'),
            validator: (value) => value == null || value.trim().isEmpty ? 'Nama wajib diisi' : null,
          ),
          if (!_isCategory)
            TextFormField(
              controller: _building,
              decoration: const InputDecoration(labelText: 'Gedung'),
              validator: (value) => value == null || value.trim().isEmpty ? 'Gedung wajib diisi' : null,
            ),
          TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Keterangan')),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: _saving ? null : () { setState(_clearEditor); }, child: const Text('Batal')),
            const SizedBox(width: 8),
            FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Menyimpan...' : 'Simpan')),
          ]),
        ]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola Data Master')),
    floatingActionButton: _editingId == null
        ? FloatingActionButton.extended(
            onPressed: _startNew,
            icon: const Icon(Icons.add),
            label: Text('Tambah ' + (_isCategory ? 'Kategori' : 'Lokasi')),
          )
        : null,
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'kategori', label: Text('Kategori'), icon: Icon(Icons.category_outlined)),
            ButtonSegment(value: 'lokasi', label: Text('Lokasi'), icon: Icon(Icons.place_outlined)),
          ],
          selected: {_kind},
          onSelectionChanged: (selection) {
            setState(() {
              _kind = selection.first;
              _clearEditor();
            });
            _load();
          },
        ),
      ),
      if (_editingId != null) _editor(),
      if (_error != null) Padding(padding: const EdgeInsets.all(16), child: Text(_error!, style: const TextStyle(color: Colors.red))),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  itemCount: _rows.length,
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    final subtitle = _isCategory
                        ? row[_descriptionKey]?.toString()
                        : (row['gedung']?.toString() ?? '') + ' · ' + (row[_descriptionKey]?.toString() ?? '');
                    return ListTile(
                      title: Text(row[_nameKey]?.toString() ?? ''),
                      subtitle: subtitle == null || subtitle.trim().isEmpty ? null : Text(subtitle),
                      trailing: Wrap(children: [
                        IconButton(onPressed: () => _startEdit(row), icon: const Icon(Icons.edit_outlined)),
                        IconButton(onPressed: () => _delete(row), icon: const Icon(Icons.delete_outline)),
                      ]),
                    );
                  },
                ),
              ),
      ),
    ]),
  );
}

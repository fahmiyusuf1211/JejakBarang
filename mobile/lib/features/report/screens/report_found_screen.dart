import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/report_api.dart';
import '../../../core/services/master_data_service.dart';
import '../../../shared/widgets/photo_picker_field.dart';

/// Formulir laporan barang temuan (sesuai tabel `laporan_penemuan`)
class ReportFoundScreen extends StatefulWidget {
  const ReportFoundScreen({super.key});

  @override
  State<ReportFoundScreen> createState() => _ReportFoundScreenState();
}

class _ReportFoundScreenState extends State<ReportFoundScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaBarangCtrl = TextEditingController();
  final _warnaCtrl = TextEditingController();
  final _merekCtrl = TextEditingController();
  final _ciriTerlihatCtrl = TextEditingController();
  final _keteranganCtrl = TextEditingController();

  int? _selectedKategori;
  int? _selectedLokasi;
  String _kondisi = AppConstants.kondisiBarang.first;
  DateTime? _waktuDitemukan;
  bool _isSubmitting = false;
  XFile? _foto;

  List<Map<String, dynamic>> _lokasiOptions = [];
  List<Map<String, dynamic>> _kategoriOptions = [];
  bool _loadingMasterData = true;
  String? _masterDataError;

  @override
  void initState() {
    super.initState();
    _loadMasterData();
  }

  Future<void> _loadMasterData() async {
    try {
      final data = await Future.wait([
        MasterDataService.kategori(),
        MasterDataService.lokasi(),
      ]);
      if (!mounted) return;
      setState(() {
        _kategoriOptions = data[0];
        _lokasiOptions = data[1];
        _loadingMasterData = false;
        _masterDataError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMasterData = false;
        _masterDataError = 'Kategori/lokasi gagal dimuat. Periksa koneksi server.';
      });
    }
  }

  @override
  void dispose() {
    _namaBarangCtrl.dispose();
    _warnaCtrl.dispose();
    _merekCtrl.dispose();
    _ciriTerlihatCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null || !mounted) return;
    setState(() {
      _waktuDitemukan = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_foto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan foto barang temuan sebagai bukti fisik')),
      );
      return;
    }
    if (_waktuDitemukan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih waktu penemuan terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final error = await ReportApi.kirimLaporan(
        fields: {
          'jenis': 'penemuan',
          'nama_barang': _namaBarangCtrl.text,
          'id_kategori': _selectedKategori?.toString(),
          'id_lokasi': _selectedLokasi?.toString(),
          'warna': _warnaCtrl.text,
          'merek': _merekCtrl.text,
          'ciri_terlihat': _ciriTerlihatCtrl.text,
          'keterangan_penemuan': _keteranganCtrl.text,
          'kondisi_barang': _kondisi,
          'waktu': _waktuDitemukan!.toIso8601String(),
        },
        foto: _foto,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan temuan berhasil dikirim!'),
            backgroundColor: AppTheme.secondary,
          ),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppTheme.error),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Laporan Barang Temuan'),
        leading: const BackButton(),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loadingMasterData) const LinearProgressIndicator(),
            if (_masterDataError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_masterDataError!, style: const TextStyle(color: AppTheme.error)),
              ),
            _sectionHeader('Deskripsi Barang Temuan', Icons.inventory_2_outlined),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _namaBarangCtrl,
              label: 'Nama Barang *',
              hint: 'Contoh: Dompet, KTM, Kunci Motor',
              validator: (v) => (v == null || v.isEmpty) ? 'Nama barang wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              label: 'Kategori *',
              hint: 'Pilih kategori barang',
              value: _selectedKategori,
              items: _kategoriOptions
                  .map((c) => DropdownMenuItem<int>(
                        value: (c['id_kategori'] as num).toInt(),
                        child: Text(c['nama_kategori']?.toString() ?? ''),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedKategori = v),
              validator: (v) => v == null ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(controller: _warnaCtrl, label: 'Warna', hint: 'Contoh: Hitam'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(controller: _merekCtrl, label: 'Merek', hint: 'Contoh: ASUS'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _ciriTerlihatCtrl,
              label: 'Ciri yang Terlihat',
              hint: 'Deskripsikan ciri fisik yang terlihat secara umum',
              maxLines: 3,
              validator: (value) => value == null || value.trim().length < 3
                  ? 'Ciri yang terlihat minimal 3 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            // Kondisi barang
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kondisi Barang *',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
                ),
                const SizedBox(height: 8),
                Row(
                  children: AppConstants.kondisiBarang.map((k) {
                    final isSelected = _kondisi == k;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _kondisi = k),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primary : AppTheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            k,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : AppTheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionHeader('Lokasi & Waktu Ditemukan', Icons.location_on_outlined),
            const SizedBox(height: 12),
            _buildDropdown(
              label: 'Lokasi Penemuan *',
              hint: 'Pilih lokasi',
              value: _selectedLokasi,
              items: _lokasiOptions
                  .map((l) => DropdownMenuItem(value: (l['id_lokasi'] as num).toInt(), child: Text('${l['nama_lokasi']} - ${l['gedung']}')))
                  .toList(),
              onChanged: (v) => setState(() => _selectedLokasi = v),
              validator: (v) => v == null ? 'Pilih lokasi' : null,
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickDateTime,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_outlined, size: 20, color: AppTheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Text(
                      _waktuDitemukan != null
                          ? '${_waktuDitemukan!.day}/${_waktuDitemukan!.month}/${_waktuDitemukan!.year} ${_waktuDitemukan!.hour.toString().padLeft(2, '0')}:${_waktuDitemukan!.minute.toString().padLeft(2, '0')} WIB'
                          : 'Pilih waktu ditemukan *',
                      style: TextStyle(
                        fontSize: 14,
                        color: _waktuDitemukan != null ? AppTheme.onSurface : AppTheme.onSurfaceVariant.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _keteranganCtrl,
              label: 'Keterangan Tambahan',
              hint: 'Situasi saat menemukan barang, tindakan yang dilakukan, dll.',
              maxLines: 4,
            ),
            const SizedBox(height: 20),
            _sectionHeader('Foto Barang', Icons.photo_camera_outlined),
            const SizedBox(height: 12),
            PhotoPickerField(onChanged: (file) => _foto = file),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: const Text('Kirim Laporan Temuan'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.secondary),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.onSurface)),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface)),
        const SizedBox(height: 6),
        TextFormField(controller: controller, maxLines: maxLines, validator: validator, decoration: InputDecoration(hintText: hint)),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required int? value,
    required List<DropdownMenuItem<int>> items,
    required void Function(int?)? onChanged,
    String? Function(int?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface)),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          value: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

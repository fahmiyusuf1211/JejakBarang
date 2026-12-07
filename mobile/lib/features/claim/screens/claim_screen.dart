import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/widgets/photo_picker_field.dart';
import '../../../core/theme/app_theme.dart';
import '../data/claim_api_service.dart';

/// Formulir pengajuan klaim kepemilikan (sesuai tabel `klaim_barang`)
class ClaimScreen extends StatefulWidget {
  final String matchId;
  const ClaimScreen({super.key, required this.matchId});

  @override
  State<ClaimScreen> createState() => _ClaimScreenState();
}

class _ClaimScreenState extends State<ClaimScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ciriKhususCtrl = TextEditingController();
  final _keteranganCtrl = TextEditingController();
  bool _isSubmitting = false;
  XFile? _proof;

  @override
  void dispose() {
    _ciriKhususCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isSubmitting = true);

    try {
      await ClaimApiService.submitClaim(
        idPencocokan: int.parse(widget.matchId),
        rincianCiriKhusus: _ciriKhususCtrl.text,
        keteranganKlaim: _keteranganCtrl.text.isNotEmpty ? _keteranganCtrl.text : null,
        buktiKepemilikan: _proof,
      );
      
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Klaim Terkirim!'),
          content: const Text(
            'Pengajuan klaim Anda sedang diproses oleh petugas. Anda akan mendapat notifikasi setelah verifikasi selesai.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(); // close dialog
                Navigator.of(context).pop(); // back to previous
              },
              child: const Text('Oke'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal: ${e.toString().replaceFirst('Exception: ', '')}'),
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
        title: const Text('Ajukan Klaim Kepemilikan'),
        leading: const BackButton(),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Info notice
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.lock_outline, size: 18, color: AppTheme.statusPending),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Isi kolom di bawah dengan informasi rahasia yang hanya Anda ketahui sebagai pemilik asli. Informasi ini tidak akan ditampilkan ke publik.',
                      style: TextStyle(fontSize: 12, color: AppTheme.onSurface, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Rincian Ciri Khusus Kepemilikan *',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sebutkan ciri unik yang hanya Anda ketahui (nomor seri, isi dompet, stiker tertentu, IMEI, dll.)',
              style: TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _ciriKhususCtrl,
              maxLines: 5,
              validator: (v) => (v == null || v.length < 10)
                  ? 'Jelaskan ciri khusus kepemilikan (minimal 10 karakter)'
                  : null,
              decoration: const InputDecoration(
                hintText: 'Contoh: Di dalam dompet ada kartu mahasiswa atas nama..., IMEI belakang casing adalah...',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Keterangan Tambahan (opsional)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _keteranganCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Informasi pendukung lainnya...',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bukti Pendukung (opsional)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
            ),
            const SizedBox(height: 8),
            PhotoPickerField(
              label: 'Unggah bukti kepemilikan (opsional)',
              onChanged: (file) => setState(() => _proof = file),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.verified_user_outlined),
              label: const Text('Kirim Klaim Kepemilikan'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

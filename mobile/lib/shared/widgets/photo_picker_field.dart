import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';

/// Kolom pilih foto barang: ambil dari kamera atau galeri, tampilkan pratinjau.
/// Hasilnya dikirim ke parent lewat [onChanged] (null = foto dihapus).
class PhotoPickerField extends StatefulWidget {
  final ValueChanged<XFile?> onChanged;
  final String label;
  const PhotoPickerField({super.key, required this.onChanged, this.label = 'Tambah foto barang (opsional)'});

  @override
  State<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends State<PhotoPickerField> {
  final _picker = ImagePicker();
  Uint8List? _previewBytes;

  Future<void> _pick(ImageSource source) async {
    try {
      // Perkecil di sisi aplikasi supaya upload cepat dan di bawah batas 5 MB server
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (file == null) return; // pengguna membatalkan
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _previewBytes = bytes);
      widget.onChanged(file);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(source == ImageSource.camera
              ? 'Kamera tidak dapat dibuka. Coba pilih dari galeri.'
              : 'Gagal membuka galeri.'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  void _remove() {
    setState(() => _previewBytes = null);
    widget.onChanged(null);
  }

  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pick(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_previewBytes == null) {
      return InkWell(
        onTap: _showSourceSheet,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 140,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.outline.withOpacity(0.5)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_a_photo_outlined, size: 32, color: AppTheme.onSurfaceVariant),
              const SizedBox(height: 8),
              Text(widget.label,
                  style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            _previewBytes!,
            height: 220,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            children: [
              _roundButton(Icons.edit_outlined, _showSourceSheet),
              const SizedBox(width: 8),
              _roundButton(Icons.close, _remove),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

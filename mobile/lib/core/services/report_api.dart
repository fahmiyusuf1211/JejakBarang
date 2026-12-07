import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../constants/app_constants.dart';
import 'auth_service.dart';

/// Mengirim laporan ke POST /api/laporan sebagai multipart/form-data
/// supaya file foto bisa ikut terkirim. Jika [foto] null, laporan tetap terkirim tanpa foto.
class ReportApi {
  ReportApi._();

  /// Mengembalikan null jika sukses, atau pesan error yang siap ditampilkan.
  static Future<String?> kirimLaporan({
    required Map<String, String?> fields,
    XFile? foto,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConstants.apiBaseUrl}/laporan'),
    );

    // Content-Type multipart diatur otomatis oleh MultipartRequest
    request.headers.addAll(AuthService.headers(json: false));

    fields.forEach((key, value) {
      if (value != null && value.isNotEmpty) request.fields[key] = value;
    });

    if (foto != null) {
      final bytes = await foto.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'foto',
        bytes,
        filename: foto.name.isNotEmpty ? foto.name : 'foto.jpg',
      ));
    }

    try {
      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200 || response.statusCode == 201) return null;
      return _pesanError(response);
    } catch (_) {
      return 'Tidak dapat terhubung ke server (${AppConstants.baseUrl}).';
    }
  }

  /// Ambil pesan paling spesifik: error validasi pertama, lalu "message", lalu kode HTTP.
  static String _pesanError(http.Response response) {
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (body['message'] != null) return body['message'].toString();
    } catch (_) {}
    return 'Gagal menyimpan laporan (kode ${response.statusCode})';
  }
}

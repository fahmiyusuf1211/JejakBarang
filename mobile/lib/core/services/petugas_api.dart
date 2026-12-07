import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import 'auth_service.dart';

/// Pemanggilan API untuk detail laporan dan aksi khusus Petugas.
/// Fungsi aksi mengembalikan null jika sukses, atau pesan error siap tampil.
class PetugasApi {
  PetugasApi._();

  static const _timeout = Duration(seconds: 15);

  /// GET /api/laporan/{jenis}/{id} — detail terbaru + linimasa jejak. Null jika gagal.
  static Future<Map<String, dynamic>?> getDetail(String jenis, String id) async {
    try {
      final response = await http
          .get(Uri.parse('${AppConstants.apiBaseUrl}/laporan/$jenis/$id'),
              headers: AuthService.headers())
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return body['data'] as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('[PetugasApi] getDetail gagal: $e');
      return null;
    }
  }

  /// PATCH /api/laporan/{jenis}/{id}/status — status: "Terverifikasi" atau "Ditolak".
  static Future<String?> ubahStatus({
    required String jenis,
    required String id,
    required String status,
    String? catatan,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('${AppConstants.apiBaseUrl}/laporan/$jenis/$id/status'),
            headers: AuthService.headers(),
            body: jsonEncode({
              'status': status,
              if (catatan != null && catatan.trim().isNotEmpty) 'catatan': catatan.trim(),
            }),
          )
          .timeout(_timeout);
      return _errorOrNull(response);
    } catch (e) {
      debugPrint('[PetugasApi] ubahStatus gagal: $e');
      return 'Tidak dapat terhubung ke server.';
    }
  }

  /// GET /api/laporan/penemuan/{id}/kandidat — laporan kehilangan yang berpotensi cocok.
  /// Melempar Exception berisi pesan jika gagal.
  static Future<List<Map<String, dynamic>>> getKandidat(String idPenemuan) async {
    try {
      final response = await http
          .get(Uri.parse('${AppConstants.apiBaseUrl}/laporan/penemuan/$idPenemuan/kandidat'),
              headers: AuthService.headers())
          .timeout(_timeout);
      final error = _errorOrNull(response);
      if (error != null) throw Exception(error);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return (body['data'] as List<dynamic>? ?? [])
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } on Exception {
      rethrow;
    } catch (e) {
      throw Exception('Tidak dapat terhubung ke server.');
    }
  }

  /// POST /api/pencocokan — setujui pencocokan temuan dengan laporan kehilangan.
  static Future<String?> setujuiPencocokan({
    required String idPenemuan,
    required String idKehilangan,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('${AppConstants.apiBaseUrl}/pencocokan'),
            headers: AuthService.headers(),
            body: jsonEncode({
              'id_laporan_penemuan': int.parse(idPenemuan),
              'id_laporan_kehilangan': int.parse(idKehilangan),
            }),
          )
          .timeout(_timeout);
      return _errorOrNull(response);
    } catch (e) {
      debugPrint('[PetugasApi] setujuiPencocokan gagal: $e');
      return 'Tidak dapat terhubung ke server.';
    }
  }

  static String? _errorOrNull(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return null;
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (body['message'] != null) return body['message'].toString();
    } catch (_) {}
    return 'Permintaan gagal (kode ${response.statusCode})';
  }
}

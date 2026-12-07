import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';

class ClaimApiService {
  static Future<void> submitClaim({
    required int idPencocokan,
    required String rincianCiriKhusus,
    String? keteranganKlaim,
    XFile? buktiKepemilikan,
  }) async {
    final token = await AuthService.getToken();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConstants.apiBaseUrl}/klaim'),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer ${token}',
    });
    request.fields.addAll({
      'id_pencocokan': idPencocokan.toString(),
      'rincian_ciri_khusus': rincianCiriKhusus.trim(),
      if (keteranganKlaim != null && keteranganKlaim.trim().isNotEmpty)
        'keterangan_klaim': keteranganKlaim.trim(),
    });
    if (buktiKepemilikan != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'bukti_kepemilikan',
        buktiKepemilikan.path,
      ));
    }

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    final body = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300 || body['success'] != true) {
      throw Exception(_errorMessage(body, 'Gagal mengajukan klaim'));
    }
  }

  static Future<List<dynamic>> getMyClaims() async {
    final token = await AuthService.getToken();
    final response = await http.get(
      Uri.parse('${AppConstants.apiBaseUrl}/klaim/saya'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer ${token}',
      },
    ).timeout(const Duration(seconds: 15));
    final body = _decode(response.body);
    if (response.statusCode == 200 && body['success'] == true) {
      return body['data'] as List<dynamic>? ?? [];
    }
    throw Exception(_errorMessage(body, 'Gagal memuat daftar klaim'));
  }

  static Map<String, dynamic> _decode(String responseBody) {
    try {
      return Map<String, dynamic>.from(jsonDecode(responseBody) as Map);
    } catch (_) {
      return {};
    }
  }

  static String _errorMessage(Map<String, dynamic> body, String fallback) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return body['message']?.toString() ?? fallback;
  }
}

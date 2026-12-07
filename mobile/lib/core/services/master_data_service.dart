import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import 'auth_service.dart';

class MasterDataService {
  MasterDataService._();

  static Future<List<Map<String, dynamic>>> kategori() => _get('/kategori');
  static Future<List<Map<String, dynamic>>> lokasi() => _get('/lokasi');

  static Future<List<Map<String, dynamic>>> _get(String path) async {
    final response = await http
        .get(Uri.parse(AppConstants.apiBaseUrl + path), headers: AuthService.headers())
        .timeout(const Duration(seconds: 15));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300 || body['success'] != true) {
      throw Exception(body['message']?.toString() ?? 'Gagal memuat data master');
    }
    final rows = body['data'];
    if (rows is! List) return [];
    return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }
}

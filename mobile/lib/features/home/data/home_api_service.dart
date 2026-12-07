import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../data/models/item_model.dart';

/// Service untuk menangani HTTP request fitur Beranda ke REST API Laravel
class HomeApiService {
  final http.Client _client;

  HomeApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Mengambil daftar feed laporan (barang temuan & kehilangan) dari database
  /// Endpoint: GET /api/laporan
  Future<List<ItemModel>> getFeedLaporan({
    String jenis = 'semua',
    int? kategoriId,
    String? keyword,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (jenis.isNotEmpty && jenis != 'semua') {
        queryParams['jenis'] = jenis;
      }
      if (kategoriId != null && kategoriId != AppConstants.kategoriSemuaId) {
        queryParams['kategori'] = kategoriId.toString();
      }
      if (keyword != null && keyword.trim().isNotEmpty) {
        queryParams['q'] = keyword.trim();
      }

      final uri = Uri.parse('${AppConstants.apiBaseUrl}/laporan').replace(
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      debugPrint('[HomeApiService] Memuat laporan: $uri');

      final response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final List<dynamic> dataList = decoded['data'] as List<dynamic>? ?? [];

        return dataList
            .map((item) => ItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        debugPrint('[HomeApiService] HTTP error: ${response.statusCode} - ${response.body}');
        throw Exception('Gagal memuat feed laporan (Status: ${response.statusCode})');
      }
    } catch (e, stack) {
      debugPrint('[HomeApiService] Terjadi kesalahan saat getFeedLaporan: $e\n$stack');
      rethrow;
    }
  }

  /// Mengambil data statistik kampus dari database untuk hero banner beranda
  /// Endpoint: GET /api/statistik
  Future<Map<String, dynamic>> getStatistik() async {
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/statistik');

      debugPrint('[HomeApiService] Memuat statistik: $uri');

      final response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>? ?? {};

        final totalKembali = data['total_kembali'] ?? 0;
        final tingkatKembali = data['tingkat_kembali_persen'] ?? 0;
        final totalPos = data['total_posko'] ?? 0;

        return {
          'total_kembali': totalKembali,
          'tingkat_kembali': tingkatKembali,
          'jumlah_pos': totalPos,
          'total_kehilangan': data['total_kehilangan'] ?? 0,
          'total_temuan': data['total_temuan'] ?? 0,
        };
      } else {
        debugPrint('[HomeApiService] HTTP error statistik: ${response.statusCode}');
        return {'total_kembali': 0, 'tingkat_kembali': 0, 'jumlah_pos': 0, 'total_kehilangan': 0, 'total_temuan': 0};
      }
    } catch (e) {
      debugPrint('[HomeApiService] Gagal memuat statistik online, menggunakan fallback lokal: $e');
      return {'total_kembali': 0, 'tingkat_kembali': 0, 'jumlah_pos': 0, 'total_kehilangan': 0, 'total_temuan': 0};
    }
  }
}

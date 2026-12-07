import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';

class NotificationApiService {
  static Future<List<dynamic>> getNotifications() async {
    final token = await AuthService.getToken();
    final response = await http.get(
      Uri.parse('${AppConstants.apiBaseUrl}/notifikasi'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? [];
    } else {
      throw Exception('Gagal memuat notifikasi');
    }
  }

  static Future<void> markAsRead(int idNotifikasi) async {
    final token = await AuthService.getToken();
    final response = await http.patch(
      Uri.parse('${AppConstants.apiBaseUrl}/notifikasi/$idNotifikasi/baca'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menandai notifikasi');
    }
  }
}

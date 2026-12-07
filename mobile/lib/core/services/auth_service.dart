import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../../data/models/user_model.dart';

/// Hasil percobaan login: sukses, atau gagal dengan pesan yang siap ditampilkan.
class LoginResult {
  final bool success;
  final String? message;
  const LoginResult.ok()
      : success = true,
        message = null;
  const LoginResult.fail(this.message) : success = false;
}

/// Mengelola sesi login: token Sanctum + data pengguna disimpan di perangkat.
/// Panggil [AuthService.init] sekali di main() sebelum runApp.
class AuthService {
  AuthService._();

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  static SharedPreferences? _prefs;
  static String? _token;
  static UserModel? _user;

  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  static UserModel? get user => _user;
  
  static Future<String?> getToken() async {
    return _token;
  }

  /// Header untuk request yang membutuhkan (atau mendukung) autentikasi.
  static Map<String, String> headers({bool json = true}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (isLoggedIn) 'Authorization': 'Bearer $_token',
      };

  /// Memuat sesi tersimpan saat aplikasi dibuka.
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs!.getString(_tokenKey);
    final rawUser = _prefs!.getString(_userKey);
    if (rawUser != null) {
      try {
        _user = UserModel.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      } catch (_) {
        // Data tersimpan rusak: anggap belum login
        await _clear();
      }
    }
  }

  /// POST /api/auth/login
  static Future<LoginResult> login(String username, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('${AppConstants.apiBaseUrl}/auth/login'),
            headers: headers(),
            body: jsonEncode({'identifier': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {}

      if (response.statusCode == 200 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>;
        _token = data['token'] as String;
        _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        _prefs ??= await SharedPreferences.getInstance();
        await _prefs!.setString(_tokenKey, _token!);
        await _prefs!.setString(_userKey, jsonEncode(_user!.toJson()));
        return const LoginResult.ok();
      }

      return LoginResult.fail(
          body['message']?.toString() ?? 'Login gagal (kode ${response.statusCode})');
    } catch (e) {
      debugPrint('[AuthService] login error: $e');
      return LoginResult.fail(
          'Tidak dapat terhubung ke server (${AppConstants.baseUrl}). Pastikan backend menyala.');
    }
  }

  static Future<LoginResult> register(Map<String, String> values) async {
    try {
      final response = await http.post(
        Uri.parse(AppConstants.apiBaseUrl + '/auth/register'),
        headers: headers(),
        body: jsonEncode(values),
      ).timeout(const Duration(seconds: 10));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 201 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>;
        _token = data['token'] as String;
        _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        _prefs ??= await SharedPreferences.getInstance();
        await _prefs!.setString(_tokenKey, _token!);
        await _prefs!.setString(_userKey, jsonEncode(_user!.toJson()));
        return const LoginResult.ok();
      }
      return LoginResult.fail(body['message']?.toString() ?? 'Pendaftaran gagal');
    } catch (e) {
      debugPrint('[AuthService] register error: $e');
      return const LoginResult.fail('Tidak dapat terhubung ke server.');
    }
  }

  static Future<LoginResult> updateProfile(Map<String, String> values) async {
    try {
      final response = await http.put(
        Uri.parse(AppConstants.apiBaseUrl + '/profil'),
        headers: headers(),
        body: jsonEncode(values),
      ).timeout(const Duration(seconds: 10));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        _user = UserModel.fromJson(body['data'] as Map<String, dynamic>);
        _prefs ??= await SharedPreferences.getInstance();
        await _prefs!.setString(_userKey, jsonEncode(_user!.toJson()));
        return const LoginResult.ok();
      }
      return LoginResult.fail(body['message']?.toString() ?? 'Profil gagal diperbarui');
    } catch (e) {
      debugPrint('[AuthService] profile update error: $e');
      return const LoginResult.fail('Tidak dapat terhubung ke server.');
    }
  }

  /// POST /api/auth/logout lalu hapus sesi lokal (tetap dihapus walau server gagal).
  static Future<void> logout() async {
    try {
      if (isLoggedIn) {
        await http
            .post(Uri.parse('${AppConstants.apiBaseUrl}/auth/logout'), headers: headers())
            .timeout(const Duration(seconds: 5));
      }
    } catch (e) {
      debugPrint('[AuthService] logout error (diabaikan): $e');
    }
    await _clear();
  }

  static Future<void> _clear() async {
    _token = null;
    _user = null;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.remove(_tokenKey);
    await _prefs!.remove(_userKey);
  }
}

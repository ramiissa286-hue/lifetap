import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import '../../../core/services/api_client.dart';

class AuthService {
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    dev.log('[API] POST $kBaseUrl/users/login');
    try {
      final res = await http.post(
        Uri.parse('$kBaseUrl/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      final data = await parseResponse(res);
      AuthState.token = data['token'];
      AuthState.user = data['user'];
      await AuthState.persist();
      return data;
    } catch (e) {
      dev.log('[API] LOGIN FAILED: $e');
      rethrow;
    }
  }

  static Future<void> registerDonor({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
    required String bloodType,
    required String rhFactor,
    required String gender,
    required String dob,
    required double lat,
    required double lng,
  }) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/users/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': '$firstName $lastName',
        'email': email,
        'phone': phone.trim(),
        'password': password,
        'role': 'DONOR',
        'blood_type': bloodType,
        'rh_factor': rhFactor,
        'gender': gender,
        'dob': dob,
        'gps_lat': lat,
        'gps_lng': lng,
      }),
    );
    final data = await parseResponse(res);
    // Save token immediately after donor registration
    if (data['token'] != null) {
      AuthState.token = data['token'];
      AuthState.user  = data['user'];
      await AuthState.persist();
    }
  }

  static Future<void> submitVerificationDocument({
    required String docType,
    required String filePath,
    required String fileName,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('$kBaseUrl/uploads/verification'),
    );
    req.headers.addAll(apiHeaders);
    req.fields['doc_type'] = docType;
    req.files.add(await http.MultipartFile.fromPath('document', filePath, filename: fileName));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    await parseResponse(res);
  }

  static Future<void> registerHospital({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/users/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone.trim(),
        'password': password,
        'role': role,
        'gps_lat': 0.0,
        'gps_lng': 0.0,
      }),
    );
    final data = await parseResponse(res);
    // Save token immediately so document upload works right after registration
    if (data['token'] != null) {
      AuthState.token = data['token'];
      AuthState.user  = data['user'];
      await AuthState.persist();
    }
  }
  static Future<void> forgotPassword(String email) async {
    await safeRequest('forgotPassword', () async {
      final res = await http.post(
        Uri.parse('$kBaseUrl/users/forgot-password'),
        headers: apiHeaders,
        body: jsonEncode({'email': email}),
      );
      await parseResponse(res);
    });
  }

  static Future<void> verifyOtp({
    required String email,
    required String otp,
  }) async {
    await safeRequest('verifyOtp', () async {
      final res = await http.post(
        Uri.parse('$kBaseUrl/users/verify-otp'),
        headers: apiHeaders,
        body: jsonEncode({'email': email, 'otp': otp}),
      );
      await parseResponse(res);
    });
  }

  static Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    await safeRequest('resetPassword', () async {
      final res = await http.post(
        Uri.parse('$kBaseUrl/users/reset-password'),
        headers: apiHeaders,
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'newPassword': newPassword,
        }),
      );
      await parseResponse(res);
    });
  }
}

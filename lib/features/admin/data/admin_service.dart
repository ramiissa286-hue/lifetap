import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/services/api_client.dart';

class AdminService {
  static Future<List<dynamic>> getPendingVerifications() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/admin/verifications'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return (data['verifications'] as List<dynamic>?) ?? [];
  }

  static Future<List<dynamic>> getAllVerifications() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/admin/verifications/all'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return (data['verifications'] as List<dynamic>?) ?? [];
  }

  static Future<void> reviewVerification(String docId, String status) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/admin/verifications/$docId'),
      headers: apiHeaders,
      body: jsonEncode({'status': status}),
    );
    await parseResponse(res);
  }

  static Future<List<dynamic>> getAllUsers() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/admin/users'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return (data['users'] as List<dynamic>?) ?? [];
  }

  static Future<void> updateUserStatus(String userId, bool isActive) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/admin/users/$userId/status'),
      headers: apiHeaders,
      body: jsonEncode({'is_active': isActive}),
    );
    await parseResponse(res);
  }
}

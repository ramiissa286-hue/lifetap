import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/services/api_client.dart';

class DonorService {
  static Future<Map<String, dynamic>> getUserProfile(String userId) async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/users/profile/$userId'),
      headers: apiHeaders,
    );
    return parseResponse(res);
  }

  static Future<List<dynamic>> getNotifications() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/notifications'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['notifications'] as List<dynamic>;
  }

  static Future<void> markNotificationRead(String id) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/notifications/$id/read'),
      headers: apiHeaders,
    );
    await parseResponse(res);
  }

  static Future<List<dynamic>> getDonationHistory() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/donations/history'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<List<dynamic>> getMyMatches() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/matches/my'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<void> respondToMatch(String matchId, String status) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/matches/$matchId/respond'),
      headers: apiHeaders,
      body: jsonEncode({'status': status}),
    );
    await parseResponse(res);
  }
}

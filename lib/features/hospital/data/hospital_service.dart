import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/services/api_client.dart';

class HospitalService {
  static Future<List<dynamic>> getMyRequests() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/requests/my'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createRequest({
    required String bloodType,
    required String rhFactor,
    required int unitsNeeded,
    required String urgency,
  }) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/requests'),
      headers: apiHeaders,
      body: jsonEncode({
        'blood_type': bloodType,
        'rh_factor': rhFactor,
        'units_needed': unitsNeeded,
        'urgency': urgency,
      }),
    );
    return parseResponse(res);
  }

  static Future<List<dynamic>> runMatching(String requestId) async {
    final res = await http.post(
      Uri.parse('$kBaseUrl/matches/run/$requestId'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['matches'] as List<dynamic>? ?? [];
  }

  static Future<List<dynamic>> getMatches(String requestId) async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/matches/$requestId'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<List<dynamic>> getInventory() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/inventory'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<List<dynamic>> getPendingDonations() async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/donations/pending'),
      headers: apiHeaders,
    );
    final data = await parseResponse(res);
    return data['data'] as List<dynamic>? ?? data as List<dynamic>;
  }

  static Future<void> completeDonation(String donationId) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/donations/$donationId/complete'),
      headers: apiHeaders,
    );
    await parseResponse(res);
  }
}

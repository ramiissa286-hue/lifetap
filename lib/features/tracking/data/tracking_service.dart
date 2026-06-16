import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/services/api_client.dart';

class TrackingService {
  static Future<void> updateDonorLocation(double lat, double lng) async {
    final res = await http.patch(
      Uri.parse('$kBaseUrl/location/donor/update'),
      headers: apiHeaders,
      body: jsonEncode({'gps_lat': lat, 'gps_lng': lng}),
    );
    await parseResponse(res);
  }

  static Future<Map<String, dynamic>> getDonorLocation(String donorId) async {
    final res = await http.get(
      Uri.parse('$kBaseUrl/location/donor/$donorId'),
      headers: apiHeaders,
    );
    return parseResponse(res);
  }
}

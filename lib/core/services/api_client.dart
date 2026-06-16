import 'dart:convert';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// LOCAL backend
// const String kBaseUrl = 'http://localhost:3000/api';

// ONLINE backend
const String kBaseUrl = 'https://lifetap-backend.onrender.com/api';

class AuthState {
  static String? token;
  static Map<String, dynamic>? user;

  static String get userId => user?['user_id']?.toString() ?? '';
  static String get role => user?['role'] ?? '';
  static String get name => user?['name'] ?? '';
  static String get email => user?['email'] ?? '';

  static String get bloodType => user?['blood_type']?.toString() ?? '';
  static String get rhFactor => user?['rh_factor']?.toString() ?? '';

  static void logState(String label) {
    dev.log('========== AUTH STATE: $label ==========');
    dev.log('token exists: ${token != null}');
    dev.log('user: ${jsonEncode(user)}');
    dev.log('user_id: $userId');
    dev.log('role: $role');
    dev.log('name: $name');
    dev.log('email: $email');
    dev.log('blood_type: $bloodType');
    dev.log('rh_factor: $rhFactor');
    dev.log('blood display: ${bloodTypeToDisplaySafe(bloodType, rhFactor)}');
    dev.log('========================================');
  }

  static Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();

    if (token != null) {
      await prefs.setString('token', token!);
    }

    if (user != null) {
      await prefs.setString('user', jsonEncode(user));
    }

    logState('AFTER PERSIST');
  }

  static Future<bool> restore() async {
    final prefs = await SharedPreferences.getInstance();

    token = prefs.getString('token');

    final raw = prefs.getString('user');
    dev.log('[AUTH RESTORE] raw user from SharedPreferences: $raw');

    if (raw != null) {
      user = jsonDecode(raw) as Map<String, dynamic>;
    }

    logState('AFTER RESTORE');

    return token != null && user != null;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('user');

    token = null;
    user = null;

    dev.log('[AUTH CLEAR] token and user removed from SharedPreferences');
  }
}

Map<String, String> get apiHeaders {
  final headers = {
    'Content-Type': 'application/json',
    if (AuthState.token != null) 'Authorization': 'Bearer ${AuthState.token}',
  };

  dev.log('[API HEADERS] has token: ${AuthState.token != null}');
  return headers;
}

Future<Map<String, dynamic>> parseResponse(http.Response res) async {
  dev.log('========== API RESPONSE ==========');
  dev.log('[API] ${res.request?.method} ${res.request?.url} → ${res.statusCode}');
  dev.log('[API] body: ${res.body}');
  dev.log('==================================');

  final decoded = jsonDecode(res.body);

  if (res.statusCode >= 200 && res.statusCode < 300) {
    if (decoded is List) {
      return {'data': decoded};
    }

    if (decoded is Map<String, dynamic>) {
      if (decoded.containsKey('user')) {
        dev.log('[API USER FROM RESPONSE] ${jsonEncode(decoded['user'])}');
        dev.log('[API BLOOD TYPE] ${decoded['user']?['blood_type']}');
        dev.log('[API RH FACTOR] ${decoded['user']?['rh_factor']}');
      }

      return decoded;
    }

    return {'data': decoded};
  }

  String msg = decoded is Map ? decoded['message']?.toString() ?? 'Request failed' : 'Request failed';
  final detail = decoded is Map ? decoded['error']?.toString() ?? '' : '';

  if (detail.contains('app_user_phone_key') || detail.contains('phone')) {
    msg = 'Phone number already registered. Try a different number.';
  } else if (detail.contains('app_user_email') || detail.contains('email')) {
    msg = 'Email already registered. Try logging in instead.';
  } else if (detail.contains('duplicate key')) {
    msg = 'An account with these details already exists.';
  }

  throw ApiException(msg, res.statusCode);
}

Future<T> safeRequest<T>(String label, Future<T> Function() fn) async {
  dev.log('[API] START $label');
  dev.log('[API] BASE URL: $kBaseUrl');

  try {
    final result = await fn();
    dev.log('[API] SUCCESS $label');
    return result;
  } catch (e, st) {
    dev.log('[API] ERROR $label: $e');
    dev.log('[API] STACK $label: $st');
    rethrow;
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

// Blood type helpers
String bloodTypeFromDisplay(String display) {
  if (display.endsWith('+')) return display.replaceAll('+', '');
  if (display.endsWith('-')) return display.replaceAll('-', '');
  return display;
}

String rhFactorFromDisplay(String display) {
  return display.endsWith('+') ? '+' : '-';
}

String bloodTypeToDisplay(String type, String rh) => '$type$rh';

String bloodTypeToDisplaySafe(String? type, String? rh) {
  final cleanType = type?.trim() ?? '';
  final cleanRh = rh?.trim() ?? '';

  if (cleanType.isEmpty || cleanRh.isEmpty) {
    return '?';
  }

  if (cleanRh == '+' || cleanRh == '-') {
    return '$cleanType$cleanRh';
  }

  if (cleanRh.toUpperCase() == 'POSITIVE') {
    return '$cleanType+';
  }

  if (cleanRh.toUpperCase() == 'NEGATIVE') {
    return '$cleanType-';
  }

  return '$cleanType$cleanRh';
}
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import '../models/shipment_model.dart';

// Thrown when the server rejects the saved token (expired or invalid)
class UnauthorizedException implements Exception {
  @override
  String toString() => 'Session expired';
}

class ApiService {
  // Point at another backend with --dart-define=API_BASE_URL=https://...
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://securetrack-backend-5xlv.onrender.com',
  );

  // Swapped for a mock client in tests
  static http.Client client = http.Client();

  static String? _token;

  static void setToken(String token) {
    _token = token;
  }

  static void clearToken() {
    _token = null;
  }

  static Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
  }

  // ==================== AUTH APIs ====================

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['error'] ?? 'Login failed'};
      }
    } catch (e) {
      developer.log('Login failed', name: 'ApiService', error: e);
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl/api/auth/signup'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['error'] ?? 'Signup failed'};
      }
    } catch (e) {
      developer.log('Signup failed', name: 'ApiService', error: e);
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ==================== SHIPMENT APIs ====================

  static Future<List<Shipment>> getShipments() async {
    try {
      final response = await client
          .get(
            Uri.parse('$baseUrl/api/shipments'),
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        // Skip records that can't be read instead of failing the whole list
        final shipments = <Shipment>[];
        for (final json in data) {
          try {
            shipments.add(Shipment.fromJson(json));
          } catch (e) {
            developer.log('Skipping bad shipment record: $json',
                name: 'ApiService', error: e);
          }
        }
        return shipments;
      } else if (response.statusCode == 401) {
        throw UnauthorizedException();
      } else {
        throw Exception('Failed to load shipments: ${response.statusCode}');
      }
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      developer.log('Get shipments failed', name: 'ApiService', error: e);
      throw Exception('Connection error: $e');
    }
  }

  static Future<Shipment> getShipmentById(String id) async {
    try {
      final response = await client
          .get(
            Uri.parse('$baseUrl/api/shipments/$id'),
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return Shipment.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        throw UnauthorizedException();
      } else {
        throw Exception('Failed to load shipment');
      }
    } on UnauthorizedException {
      rethrow;
    } catch (e) {
      developer.log('Get shipment $id failed', name: 'ApiService', error: e);
      throw Exception('Connection error: $e');
    }
  }
}

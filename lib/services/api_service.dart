import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import '../models/shipment_model.dart';

class ApiService {
  static const String baseUrl = 'https://securetrack-backend-5xlv.onrender.com';

  static String? _token;

  static void setToken(String token) {
    _token = token;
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
      final response = await http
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
      final response = await http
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
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/shipments'),
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Shipment.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load shipments: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('Get shipments failed', name: 'ApiService', error: e);
      throw Exception('Connection error: $e');
    }
  }

  static Future<Shipment> getShipmentById(String id) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/shipments/$id'),
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return Shipment.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to load shipment');
      }
    } catch (e) {
      developer.log('Get shipment $id failed', name: 'ApiService', error: e);
      throw Exception('Connection error: $e');
    }
  }
}

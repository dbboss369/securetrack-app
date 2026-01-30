import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/shipment_model.dart';

class ApiService {
  // ✅ Your Render Backend URL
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
      print('🔵 Attempting login to: $baseUrl/api/auth/login');
      print('🔵 Email: $email');

      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'), // ✅ FIXED: Added /api
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['error'] ?? 'Login failed'};
      }
    } catch (e) {
      print('❌ Login error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      print('🔵 Attempting signup to: $baseUrl/api/auth/signup');

      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/signup'), // ✅ FIXED: Added /api
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 Signup status: ${response.statusCode}');
      print('📡 Signup body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['error'] ?? 'Signup failed'};
      }
    } catch (e) {
      print('❌ Signup error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ==================== SHIPMENT APIs ====================

  static Future<List<Shipment>> getShipments() async {
    try {
      print('🔵 Fetching shipments from: $baseUrl/api/shipments');

      final response = await http
          .get(
            Uri.parse('$baseUrl/api/shipments'), // ✅ FIXED: Added /api
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      print('📡 Shipments status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Shipment.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load shipments: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Get shipments error: $e');
      throw Exception('Connection error: $e');
    }
  }

  static Future<Shipment> getShipmentById(String id) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/shipments/$id'), // ✅ FIXED: Added /api
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return Shipment.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to load shipment');
      }
    } catch (e) {
      print('❌ Get shipment by ID error: $e');
      throw Exception('Connection error: $e');
    }
  }
}

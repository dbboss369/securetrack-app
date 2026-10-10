import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securetrack_app/models/user_model.dart';
import 'package:securetrack_app/services/api_service.dart';

final adminUser = User(
  id: 'u1',
  name: 'Admin',
  email: 'admin@example.com',
  role: 'admin',
  organization: 'HQ',
);

Map<String, dynamic> shipmentJson(
  String id, {
  String status = 'In Transit',
  double? temperature,
}) {
  return {
    '_id': id,
    'shipmentId': 'SHP-$id',
    'vaccine': 'Vaccine $id',
    'quantity': 100,
    'manufacturer': 'Pfizer',
    'manufacturingDate': '2026-01-01T00:00:00.000Z',
    'expiryDate': '2027-01-01T00:00:00.000Z',
    'origin': 'Factory',
    'destination': 'City Hospital',
    'status': status,
    if (temperature != null) 'temperature': temperature,
  };
}

// Every API request gets this status and JSON body. Returns the list the
// requests are recorded in.
List<http.Request> mockApi(int statusCode, Object body) {
  final requests = <http.Request>[];
  ApiService.client = MockClient((request) async {
    requests.add(request);
    return http.Response(jsonEncode(body), statusCode);
  });
  return requests;
}

// Saved session for [user] and [token]; empty storage when both are null
void mockStorage({User? user, String? token}) {
  SharedPreferences.setMockInitialValues({
    if (user != null) 'user_data': jsonEncode(user.toJson()),
  });
  FlutterSecureStorage.setMockInitialValues({
    if (token != null) 'auth_token': token,
  });
}

// Fluttertoast has no platform side in tests
void mockToast() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('PonnamKarthik/fluttertoast'),
    (call) async => true,
  );
}

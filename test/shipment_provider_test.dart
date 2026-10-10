import 'package:flutter_test/flutter_test.dart';

import 'package:securetrack_app/models/shipment_model.dart';
import 'package:securetrack_app/models/user_model.dart';
import 'package:securetrack_app/providers/shipment_provider.dart';
import 'package:securetrack_app/services/api_service.dart';
import 'package:securetrack_app/services/auth_service.dart';

import 'test_helpers.dart';

Shipment _shipment(String id,
    {required String manufacturer, required String destination}) {
  return Shipment(
    id: id,
    shipmentId: id,
    vaccine: 'Vaccine',
    quantity: 1,
    manufacturer: manufacturer,
    manufacturingDate: DateTime(2026, 1, 1),
    expiryDate: DateTime(2027, 1, 1),
    origin: 'Origin',
    destination: destination,
    status: 'In Transit',
  );
}

User _user(String role, {String? organization}) {
  return User(
    id: 'u1',
    name: 'Test',
    email: 'test@example.com',
    role: role,
    organization: organization,
  );
}

List<String> _ids(List<Shipment> shipments) =>
    shipments.map((s) => s.id).toList();

void main() {
  final shipments = [
    _shipment('s1', manufacturer: 'Pfizer', destination: 'City Hospital'),
    _shipment('s2', manufacturer: 'Moderna', destination: 'City Hospital'),
    _shipment('s3', manufacturer: 'Pfizer', destination: 'Rural Clinic'),
    _shipment('s4', manufacturer: '', destination: ''),
  ];

  group('ShipmentProvider.filterByRole', () {
    test('hospital sees only shipments going to its organization', () {
      final result = ShipmentProvider.filterByRole(
          shipments, _user('hospital', organization: 'City Hospital'));
      expect(_ids(result), ['s1', 's2']);
    });

    test('manufacturer sees only its own shipments', () {
      final result = ShipmentProvider.filterByRole(
          shipments, _user('Manufacturer', organization: 'pfizer'));
      expect(_ids(result), ['s1', 's3']);
    });

    test('admin sees all shipments', () {
      final result = ShipmentProvider.filterByRole(shipments, _user('admin'));
      expect(_ids(result), ['s1', 's2', 's3', 's4']);
    });

    test('unknown or empty role sees nothing', () {
      expect(ShipmentProvider.filterByRole(shipments, _user('viewer')), isEmpty);
      expect(ShipmentProvider.filterByRole(shipments, _user('')), isEmpty);
    });

    test('no user sees nothing', () {
      expect(ShipmentProvider.filterByRole(shipments, null), isEmpty);
    });

    test('hospital or manufacturer without an organization sees nothing', () {
      expect(ShipmentProvider.filterByRole(shipments, _user('hospital')),
          isEmpty);
      expect(
          ShipmentProvider.filterByRole(
              shipments, _user('manufacturer', organization: '')),
          isEmpty);
    });
  });

  group('Shipment.hasStatus', () {
    Shipment withStatus(String status) => Shipment.fromJson(
        shipmentJson('1', status: status));

    test('ignores case, spaces, underscores and hyphens', () {
      expect(withStatus('IN_TRANSIT').hasStatus('In Transit'), isTrue);
      expect(withStatus('in-transit').hasStatus('In Transit'), isTrue);
      expect(withStatus(' delivered ').hasStatus('Delivered'), isTrue);
      expect(withStatus('IN_TRANSIT').hasStatus('Delivered'), isFalse);
    });
  });

  group('ShipmentProvider.fetchShipments', () {
    setUp(() {
      mockStorage(user: adminUser, token: 'jwt-123');
      ApiService.setToken('jwt-123');
    });

    test('counts and filters statuses whatever their format', () async {
      mockApi(200, [
        shipmentJson('1', status: 'IN_TRANSIT'),
        shipmentJson('2', status: 'in transit'),
        shipmentJson('3', status: 'delivered'),
      ]);
      final provider = ShipmentProvider()..setUser(adminUser);

      await provider.fetchShipments();

      expect(provider.activeShipments, 2);
      expect(provider.deliveredToday, 1);
      expect(provider.getShipmentsByStatus('In Transit'), hasLength(2));
      expect(provider.searchShipments('in transit'), hasLength(2));
    });

    test('401 logs out and reports the expired session', () async {
      final requests = mockApi(401, {'error': 'Token expired'});
      var expiredCalls = 0;
      final provider =
          ShipmentProvider(onSessionExpired: () => expiredCalls++)
            ..setUser(adminUser);

      await provider.fetchShipments();

      expect(requests.single.headers['Authorization'], 'Bearer jwt-123');
      expect(expiredCalls, 1);
      expect(provider.currentUser, isNull);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(await AuthService.getToken(), isNull);
      expect(await AuthService.getUser(), isNull);
    });

    test('other failures keep the session and set an error', () async {
      mockApi(500, {'error': 'Server error'});
      var expiredCalls = 0;
      final provider =
          ShipmentProvider(onSessionExpired: () => expiredCalls++)
            ..setUser(adminUser);

      await provider.fetchShipments();

      expect(expiredCalls, 0);
      expect(provider.error, isNotNull);
      expect(provider.currentUser, isNotNull);
      expect(await AuthService.getToken(), 'jwt-123');
    });

    test('logout clears saved session, API token and data', () async {
      mockApi(200, [shipmentJson('1')]);
      final provider = ShipmentProvider()..setUser(adminUser);
      await provider.fetchShipments();
      expect(provider.shipments, hasLength(1));

      await provider.logout();

      expect(provider.shipments, isEmpty);
      expect(provider.currentUser, isNull);
      expect(await AuthService.getToken(), isNull);

      // Later requests no longer send the old token
      final requests = mockApi(200, []);
      await provider.fetchShipments();
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('ShipmentProvider.refreshShipment', () {
    setUp(() {
      mockStorage(user: adminUser, token: 'jwt-123');
      ApiService.setToken('jwt-123');
    });

    test('replaces one shipment with the latest data', () async {
      mockApi(200, [shipmentJson('1', temperature: 5), shipmentJson('2')]);
      final provider = ShipmentProvider()..setUser(adminUser);
      await provider.fetchShipments();

      final requests = mockApi(200, shipmentJson('1', temperature: 9));
      await provider.refreshShipment('1');

      expect(requests.single.url.path, '/api/shipments/1');
      expect(provider.getShipmentById('1')!.temperature, 9.0);
      expect(provider.shipments, hasLength(2));
    });

    test('an expired token logs out', () async {
      mockApi(200, [shipmentJson('1')]);
      var expiredCalls = 0;
      final provider =
          ShipmentProvider(onSessionExpired: () => expiredCalls++)
            ..setUser(adminUser);
      await provider.fetchShipments();

      mockApi(401, {'error': 'Token expired'});
      await provider.refreshShipment('1');

      expect(expiredCalls, 1);
      expect(provider.currentUser, isNull);
      expect(await AuthService.getToken(), isNull);
    });
  });
}

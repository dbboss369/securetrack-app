import 'package:flutter_test/flutter_test.dart';

import 'package:securetrack_app/models/shipment_model.dart';
import 'package:securetrack_app/services/api_service.dart';

import 'test_helpers.dart';

void main() {
  group('Shipment.fromJson', () {
    test('reads numbers sent as doubles or strings', () {
      final fromDouble = Shipment.fromJson(
          {...shipmentJson('1'), 'quantity': 100.0, 'temperature': 5});
      expect(fromDouble.quantity, 100);
      expect(fromDouble.temperature, 5.0);

      final fromString = Shipment.fromJson(
          {...shipmentJson('1'), 'quantity': '250', 'temperature': '4.5'});
      expect(fromString.quantity, 250);
      expect(fromString.temperature, 4.5);
    });

    test('unreadable numbers become 0 quantity and no reading', () {
      final shipment = Shipment.fromJson(
          {...shipmentJson('1'), 'quantity': 'lots', 'temperature': 'warm'});
      expect(shipment.quantity, 0);
      expect(shipment.temperature, isNull);
    });

    test('missing or invalid dates stay empty instead of becoming today', () {
      final json = shipmentJson('1')..remove('manufacturingDate');
      json['expiryDate'] = 'not a date';

      final shipment = Shipment.fromJson(json);

      expect(shipment.manufacturingDate, isNull);
      expect(shipment.expiryDate, isNull);
    });

    test('keeps good telemetry entries and skips bad ones', () {
      final shipment = Shipment.fromJson({
        ...shipmentJson('1'),
        'telemetry': [
          {
            'temperature': 4.2,
            'timestamp': '2026-03-01T10:00:00Z',
            'latitude': '12.5',
          },
          {'temperature': 'bad', 'timestamp': '2026-03-01T11:00:00Z'},
          {'temperature': 5.0}, // no timestamp
          'not an object',
        ],
      });

      expect(shipment.telemetry, hasLength(1));
      expect(shipment.telemetry.single.temperature, 4.2);
      expect(shipment.telemetry.single.latitude, 12.5);
    });

    test('telemetry that is not a list is ignored', () {
      final shipment =
          Shipment.fromJson({...shipmentJson('1'), 'telemetry': {'x': 1}});
      expect(shipment.telemetry, isEmpty);
    });
  });

  test('getShipments skips records it cannot read', () async {
    mockApi(200, [shipmentJson('1'), 'not a shipment', null, shipmentJson('2')]);

    final shipments = await ApiService.getShipments();

    expect(shipments.map((s) => s.id), ['1', '2']);
  });
}

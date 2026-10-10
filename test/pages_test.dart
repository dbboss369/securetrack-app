import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:securetrack_app/pages/shipment_detail_page.dart';
import 'package:securetrack_app/pages/shipments_page.dart';
import 'package:securetrack_app/providers/shipment_provider.dart';

import 'test_helpers.dart';

// Provider for a logged-in admin, loaded with [shipments] from the mock API
Future<ShipmentProvider> _loadProvider(
    List<Map<String, dynamic>> shipments) async {
  mockStorage(user: adminUser, token: 'jwt-123');
  mockApi(200, shipments);
  final provider = ShipmentProvider()..setUser(adminUser);
  await provider.fetchShipments();
  return provider;
}

Widget _wrap(ShipmentProvider provider, Widget page) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(home: page),
  );
}

void main() {
  group('shipment detail temperature', () {
    Future<void> showDetail(WidgetTester tester, double? temperature) async {
      final provider =
          await _loadProvider([shipmentJson('1', temperature: temperature)]);
      await tester.pumpWidget(
          _wrap(provider, const ShipmentDetailPage(shipmentId: '1')));
    }

    testWidgets('missing reading is not shown as 0°C',
        (WidgetTester tester) async {
      await showDetail(tester, null);

      expect(find.text('--'), findsOneWidget);
      expect(find.text('No reading yet'), findsOneWidget);
      expect(find.text('0°C'), findsNothing);
    });

    testWidgets('reading inside 2-8°C is marked safe',
        (WidgetTester tester) async {
      await showDetail(tester, 5);

      expect(find.text('5.0°C'), findsOneWidget);
      expect(find.text('Within safe range'), findsOneWidget);
    });

    testWidgets('reading outside 2-8°C is flagged in red',
        (WidgetTester tester) async {
      await showDetail(tester, 12.5);

      expect(find.text('Out of safe range'), findsOneWidget);
      final reading = tester.widget<Text>(find.text('12.5°C'));
      expect(reading.style?.color, Colors.red[600]);
    });
  });

  group('shipments page', () {
    testWidgets('search clear button empties the search box',
        (WidgetTester tester) async {
      final provider =
          await _loadProvider([shipmentJson('1'), shipmentJson('2')]);
      await tester.pumpWidget(_wrap(provider, const ShipmentsPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'SHP-1');
      await tester.pump();
      expect(find.text('SHP-2'), findsNothing);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();

      final searchField = tester.widget<TextField>(find.byType(TextField));
      expect(searchField.controller!.text, isEmpty);
      expect(find.text('SHP-1'), findsOneWidget);
      expect(find.text('SHP-2'), findsOneWidget);
    });

    testWidgets('status filter matches whatever the status format',
        (WidgetTester tester) async {
      final provider = await _loadProvider([
        shipmentJson('1', status: 'IN_TRANSIT'),
        shipmentJson('2', status: 'delivered'),
      ]);
      await tester.pumpWidget(_wrap(provider, const ShipmentsPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delivered'));
      await tester.pump();

      expect(find.text('SHP-1'), findsNothing);
      expect(find.text('SHP-2'), findsOneWidget);
    });
  });
}

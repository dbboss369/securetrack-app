import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:securetrack_app/models/user_model.dart';
import 'package:securetrack_app/pages/home_page.dart';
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
  testWidgets('profile tab works when the user has no name',
      (WidgetTester tester) async {
    final namelessUser = User(
      id: 'u2',
      name: '',
      email: 'nameless@example.com',
      role: 'admin',
    );
    mockStorage(user: namelessUser, token: 'jwt-123');
    mockApi(200, []);
    await tester.pumpWidget(_wrap(ShipmentProvider(), const HomePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('U'), findsOneWidget); // avatar initial
    expect(find.text('User'), findsOneWidget);
  });

  testWidgets('shipment detail shows Unknown for missing dates',
      (WidgetTester tester) async {
    final json = shipmentJson('1')
      ..remove('manufacturingDate')
      ..remove('expiryDate');
    final provider = await _loadProvider([json]);

    await tester.pumpWidget(
        _wrap(provider, const ShipmentDetailPage(shipmentId: '1')));

    expect(find.text('Unknown'), findsNWidgets(2));
  });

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

  group('shipment detail temperature history', () {
    Map<String, dynamic> reading(double temperature, String timestamp) =>
        {'temperature': temperature, 'timestamp': timestamp};

    Future<void> showHistory(
        WidgetTester tester, List<Map<String, dynamic>> readings) async {
      final provider = await _loadProvider(
          [shipmentJson('1')..['telemetry'] = readings]);
      await tester.pumpWidget(
          _wrap(provider, const ShipmentDetailPage(shipmentId: '1')));
    }

    testWidgets('lists readings newest first and counts unsafe ones',
        (WidgetTester tester) async {
      await showHistory(tester, [
        reading(5.0, '2026-03-01T10:00:00Z'),
        reading(9.5, '2026-03-01T12:00:00Z'),
        reading(4.0, '2026-03-01T11:00:00Z'),
      ]);

      expect(find.text('1 of 3 readings outside 2-8°C'), findsOneWidget);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('9.5°C'), lessThan(top('4.0°C')));
      expect(top('4.0°C'), lessThan(top('5.0°C')));
      expect(tester.widget<Text>(find.text('9.5°C')).style?.color,
          Colors.red[600]);
      expect(tester.widget<Text>(find.text('4.0°C')).style?.color,
          Colors.green[600]);
    });

    testWidgets('shows the newest 10 and counts the rest',
        (WidgetTester tester) async {
      await showHistory(tester, [
        for (var hour = 10; hour < 22; hour++)
          reading(3.0, '2026-03-01T$hour:00:00Z'),
      ]);

      expect(find.text('3.0°C'), findsNWidgets(10));
      expect(find.text('+2 older readings'), findsOneWidget);
    });

    testWidgets('says when there are no readings',
        (WidgetTester tester) async {
      await showHistory(tester, []);

      expect(find.text('No readings yet'), findsOneWidget);
    });
  });

  group('shipment detail pull to refresh', () {
    Future<void> pullToRefresh(WidgetTester tester) async {
      await tester.fling(
          find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
    }

    testWidgets('loads the latest data for the shipment',
        (WidgetTester tester) async {
      final provider =
          await _loadProvider([shipmentJson('1', temperature: 5)]);
      await tester.pumpWidget(
          _wrap(provider, const ShipmentDetailPage(shipmentId: '1')));
      expect(find.text('5.0°C'), findsOneWidget);

      final requests = mockApi(200, shipmentJson('1', temperature: 9));
      await pullToRefresh(tester);

      expect(requests.single.url.path, '/api/shipments/1');
      expect(find.text('9.0°C'), findsOneWidget);
      expect(find.text('Out of safe range'), findsOneWidget);
    });

    testWidgets('shows a message when the refresh fails',
        (WidgetTester tester) async {
      final provider = await _loadProvider([shipmentJson('1')]);
      await tester.pumpWidget(
          _wrap(provider, const ShipmentDetailPage(shipmentId: '1')));

      mockApi(500, {'error': 'Server error'});
      await pullToRefresh(tester);

      expect(find.text("Couldn't refresh shipment"), findsOneWidget);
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

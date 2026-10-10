import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:securetrack_app/main.dart';
import 'package:securetrack_app/pages/home_page.dart';
import 'package:securetrack_app/pages/login_page.dart';
import 'package:securetrack_app/pages/signup_page.dart';
import 'package:securetrack_app/providers/shipment_provider.dart';
import 'package:securetrack_app/services/api_service.dart';
import 'package:securetrack_app/services/auth_service.dart';

import 'test_helpers.dart';

Widget _wrapPage(Widget page) {
  return ChangeNotifierProvider(
    create: (_) => ShipmentProvider(),
    child: MaterialApp(home: page),
  );
}

Widget _wrapLoginPage() => _wrapPage(const LoginPage());

// API requests hang until the returned completer is completed
Completer<http.Response> _pendingApi() {
  final response = Completer<http.Response>();
  ApiService.client = MockClient((_) => response.future);
  return response;
}

Future<void> _tapLogin(WidgetTester tester) async {
  final loginButton = find.widgetWithText(ElevatedButton, 'Login');
  await tester.ensureVisible(loginButton);
  await tester.tap(loginButton);
  await tester.pump();
}

// Starts the app and waits past the 2 second splash screen
Future<void> _startApp(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    // No saved session
    mockStorage();
  });

  testWidgets('shows splash, then login page when not logged in',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SecureTrack'), findsOneWidget);

    // Splash waits 2 seconds before checking the session
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('login form requires email and password',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrapLoginPage());

    await _tapLogin(tester);

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('login form rejects invalid email and short password',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrapLoginPage());

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'not-an-email');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), '123');
    await _tapLogin(tester);

    expect(find.text('Please enter a valid email'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
  });

  group('leaving the page while a request is running', () {
    setUp(mockToast);

    testWidgets('login does not throw', (WidgetTester tester) async {
      final response = _pendingApi();
      await tester.pumpWidget(_wrapLoginPage());
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'user@example.com');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'), 'secret123');
      await _tapLogin(tester);

      await tester.pumpWidget(const SizedBox()); // page closed
      response.complete(http.Response('{"error": "Invalid credentials"}', 401));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('signup does not throw', (WidgetTester tester) async {
      final response = _pendingApi();
      await tester.pumpWidget(_wrapPage(const SignupPage()));
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'), 'Test User');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'user@example.com');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'), 'secret123');
      final signupButton = find.widgetWithText(ElevatedButton, 'Sign Up');
      await tester.ensureVisible(signupButton);
      await tester.tap(signupButton);
      await tester.pump();

      await tester.pumpWidget(const SizedBox()); // page closed
      response.complete(http.Response('{"error": "Email taken"}', 400));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('logged in', () {
    setUp(() {
      mockStorage(user: adminUser, token: 'jwt-123');
      mockToast();
    });

    testWidgets('expired token sends the user back to login',
        (WidgetTester tester) async {
      mockApi(401, {'error': 'Token expired'});

      await _startApp(tester);

      expect(find.byType(HomePage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(await AuthService.getToken(), isNull);
    });

    testWidgets('home shows an error with retry when loading fails',
        (WidgetTester tester) async {
      mockApi(500, {'error': 'Server error'});

      await _startApp(tester);

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Failed to load shipments'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Retry'), findsOneWidget);
      expect(find.text('No shipments yet'), findsNothing);
    });

    testWidgets('logout from the home menu clears the session',
        (WidgetTester tester) async {
      mockApi(200, [shipmentJson('1')]);
      await _startApp(tester);
      expect(find.text('SHP-1'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(await AuthService.getToken(), isNull);
      final provider = Provider.of<ShipmentProvider>(
          tester.element(find.byType(LoginPage)),
          listen: false);
      expect(provider.shipments, isEmpty);
      expect(provider.currentUser, isNull);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securetrack_app/main.dart';
import 'package:securetrack_app/pages/login_page.dart';
import 'package:securetrack_app/providers/shipment_provider.dart';

Widget _wrapLoginPage() {
  return ChangeNotifierProvider(
    create: (_) => ShipmentProvider(),
    child: const MaterialApp(home: LoginPage()),
  );
}

Future<void> _tapLogin(WidgetTester tester) async {
  final loginButton = find.widgetWithText(ElevatedButton, 'Login');
  await tester.ensureVisible(loginButton);
  await tester.tap(loginButton);
  await tester.pump();
}

void main() {
  setUp(() {
    // No saved session
    SharedPreferences.setMockInitialValues({});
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
}

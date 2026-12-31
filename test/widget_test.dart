import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpackapp/ne_nehir/ne_main.dart';

void main() {
  testWidgets('Login validates empty fields', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );

    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(
      find.text('Email cannot be empty'),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });
}
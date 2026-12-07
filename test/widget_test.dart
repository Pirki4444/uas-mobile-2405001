// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:uas_mobile_2405001/main.dart';

void main() {
  testWidgets('shows the login page', (WidgetTester tester) async {
    await tester.pumpWidget(const BukuApp());
    await tester.pumpAndSettle();

    expect(find.text('Katalog Buku'), findsOneWidget);
    expect(find.text('Email atau nama pengguna'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}

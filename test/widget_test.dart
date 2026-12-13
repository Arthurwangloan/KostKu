import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostku/main.dart';

void main() {
  testWidgets('KostManage app dapat ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const KostManageApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab6_products/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const products = [
    {
      'id': 1,
      'title': 'Молоко',
      'price': 10,
      'rating': 4.5,
      'stock': 1,
      'category': 'groceries',
    },
    {
      'id': 2,
      'title': 'Яблоко',
      'price': 20,
      'rating': 4.9,
      'stock': 1,
      'category': 'groceries',
    },
    {
      'id': 3,
      'title': 'Банан',
      'price': 30,
      'rating': 4.2,
      'stock': 1,
      'category': 'fruit',
    },
  ];

  const orders = {
    'По названию': ['Банан', 'Молоко', 'Яблоко'],
    'Сначала дешевле': ['Молоко', 'Яблоко', 'Банан'],
    'Сначала дороже': ['Банан', 'Яблоко', 'Молоко'],
    'По рейтингу': ['Яблоко', 'Молоко', 'Банан'],
  };

  final client = MockClient((request) async {
    final Object body = switch (request.url.path) {
      '/products' => {'products': products},
      '/products/category-list' => ['groceries', 'fruit'],
      _ => throw StateError('Unexpected request: ${request.url}'),
    };
    return http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  for (final entry in orders.entries) {
    testWidgets('${entry.key} orders product cards correctly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(700, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await http.runWithClient(() async {
        await tester.pumpWidget(const ProductApp());
        await tester.pumpAndSettle();

        final defaultSort = find.text('По названию');
        expect(defaultSort, findsOneWidget);
        await tester.tap(defaultSort);
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry.key).last);
        await tester.pumpAndSettle();

        expect(find.text(entry.key), findsOneWidget);
        final titles = products.map((product) => product['title']).toSet();
        final cardTitles = find.descendant(
          of: find.byType(Card),
          matching: find.byWidgetPredicate(
            (widget) => widget is Text && titles.contains(widget.data),
          ),
        );
        expect(
          tester.widgetList<Text>(cardTitles).map((widget) => widget.data),
          entry.value,
        );
      }, () => client);
    });
  }

  testWidgets('category filter can return to all products', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(700, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await http.runWithClient(() async {
      await tester.pumpWidget(const ProductApp());
      await tester.pumpAndSettle();
      expect(find.text('Банан'), findsOneWidget);

      await tester.tap(find.text('Все категории'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('groceries').last);
      await tester.pumpAndSettle();
      expect(find.text('Молоко'), findsOneWidget);
      expect(find.text('Яблоко'), findsOneWidget);
      expect(find.text('Банан'), findsNothing);

      await tester.tap(find.text('groceries'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Все категории').last);
      await tester.pumpAndSettle();
      expect(find.text('Банан'), findsOneWidget);
      expect(find.text('Молоко'), findsOneWidget);
    }, () => client);
  });

  testWidgets('list and details show the same price format', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(700, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await http.runWithClient(() async {
      await tester.pumpWidget(const ProductApp());
      await tester.pumpAndSettle();
      expect(find.text(r'$10.00'), findsOneWidget);

      await tester.tap(find.text('Молоко'));
      await tester.pumpAndSettle();
      expect(find.text('Информация о продукте'), findsOneWidget);
      expect(find.text(r'$10.00'), findsOneWidget);
    }, () => client);
  });
}

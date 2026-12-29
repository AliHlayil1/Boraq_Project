import 'dart:convert';

import 'package:boraq_shared/core/time/boraq_period.dart';
import 'package:boraq_project/features/expenses/data/repositories/demo_expenses_repository.dart';
import 'package:boraq_project/features/expenses/data/repositories/supabase_expenses_repository.dart';
import 'package:boraq_project/features/expenses/domain/entities/expense_record.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_dashboard_repository.dart';

import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

class _FailingExpenses extends DemoExpensesRepository {
  _FailingExpenses() : super(clock: () => designDate);

  @override
  Future<void> deleteExpense(String expenseId) =>
      throw const ExpenseNotFoundException();
}

void main() {
  setUpAll(loadAppFonts);

  final expense = TripExpense(
    type: ' وقود ',
    amountSyp: 5000,
    description: ' ديزل ',
    recordedOn: DateTime(2026, 12, 25, 14),
  );

  test('expenses are read by the day they were recorded', () async {
    final server = FakeSupabase({
      'expenses': [
        {
          'id': 'e',
          'type': 'وقود',
          'amount': 5000.0,
          'description': 'ديزل',
          'recorded_on': '2026-12-25',
          'trip': {
            'id': 't',
            'number': 7,
            'origin_city': 'دمشق',
            'destination_city': 'حلب',
            'departure_time': '2026-12-25T09:00:00+00:00',
            'status': 'completed',
          },
        },
      ],
    });
    final overview = await SupabaseExpensesRepository(
      server.client,
      now: () => designDate,
    ).loadExpenses(BoraqPeriod.last7Days);
    expect(overview.records.single.trip.reference, '#TRP-7');
    expect(overview.totalSyp, 5000);
    expect(server.requestTo('expenses').url.queryParametersAll['recorded_on'], [
      'gte.2026-12-19',
      'lt.2026-12-26',
    ]);
  });

  test('changes send the values, and a skipped row is a failure', () async {
    final server = FakeSupabase({
      'expenses': [
        {'id': 'e'},
      ],
    });
    final repository = SupabaseExpensesRepository(server.client);
    await repository.addExpense('t', expense);
    expect(jsonDecode(server.requestTo('expenses').body), {
      'trip_id': 't',
      'type': 'وقود',
      'amount': 5000,
      'description': 'ديزل',
      'recorded_on': '2026-12-25',
    });
    await repository.updateExpense('e', expense);
    expect(jsonDecode(server.requestTo('expenses').body), {
      'type': 'وقود',
      'amount': 5000,
      'description': 'ديزل',
    });
    await repository.deleteExpense('e');
    expect(server.requestTo('expenses').method, 'DELETE');
    expect(server.requestTo('expenses').url.queryParameters['id'], 'eq.e');

    server.answers['expenses'] = <Object>[];
    for (final change in [
      () => repository.updateExpense('e', expense),
      () => repository.deleteExpense('e'),
    ]) {
      await expectLater(change(), throwsA(isA<ExpenseNotFoundException>()));
    }
  });

  testWidgets('shows totals, and searches', (tester) async {
    await tester.openScreen(testApp(), 'المصاريف');
    expect(find.text('3,330,000 ل.س'), findsOneWidget);
    expect(find.text('النوع الأعلى كلفة: وقود'), findsOneWidget);
    expect(find.text('2,630,000 ل.س'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'بدلات');
    await tester.pumpAndSettle();
    expect(find.text('بدل طعام لطاقم الرحلة'), findsOneWidget);
    expect(find.text('رسوم'), findsNothing);
  });

  testWidgets('records an expense for a trip of another day', (tester) async {
    await tester.openScreen(testApp(), 'المصاريف');
    await tester.tapKey('new-expense');
    await tester.tapKey('submit-expense');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    await tester.choose('expense-trip', 'دمشق – حلب');
    await tester.tapKey('expense-day');
    await tester.tap(find.text('24'));
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    // Yesterday's trips are other ones.
    expect(inDialog('دمشق – حلب'), findsNothing);
    await tester.choose('expense-trip', 'حلب – حمص');
    await tester.enter('expense-type', 'صيانة');
    await tester.enter('expense-amount', '70000');
    await tester.enter('expense-description', 'تبديل إطار');
    await tester.tapKey('submit-expense');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('تبديل إطار'), findsOneWidget);
    expect(find.text('3,400,000 ل.س'), findsOneWidget);
  });

  testWidgets('corrects and deletes an expense', (tester) async {
    await tester.openScreen(testApp(), 'المصاريف');
    await tester.tapKey('edit-expense-3');
    await tester.enter('expense-amount', '300000');
    await tester.tapKey('submit-expense');
    expect(find.text('300,000 ل.س'), findsOneWidget);
    await tester.tapKey('delete-expense-3');
    await tester.tapKey('submit-delete');
    expect(find.text('رسوم انطلاق من الكراج'), findsNothing);
    expect(find.text('3,050,000 ل.س'), findsOneWidget);
  });

  testWidgets('a refused deletion is explained', (tester) async {
    await tester.openScreen(testApp(expenses: _FailingExpenses()), 'المصاريف');
    await tester.tapKey('delete-expense-3');
    await tester.tapKey('submit-delete');
    expect(inDialog('لم يعد المصروف موجوداً'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'المصاريف', size: Size(width, 900));
      await tester.tapKey('new-expense');
      expect(find.byKey(const ValueKey('expense-trip')), findsOneWidget);
    });
  }
}

import 'package:expense_tracker/data/models/expense.dart';
import 'package:expense_tracker/core/constants/categories.dart';
import 'package:expense_tracker/data/repositories/budget_providers.dart';
import 'package:expense_tracker/data/repositories/expense_providers.dart';
import 'package:expense_tracker/data/repositories/learned_providers.dart';
import 'package:expense_tracker/features/voice/parser/expense_lexicon.dart';
import 'package:expense_tracker/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory replacement for the SQLite-backed notifier.
class FakeExpenses extends ExpensesNotifier {
  FakeExpenses(this.seed);
  final List<Expense> seed;

  @override
  Future<List<Expense>> build() async => seed;
  @override
  Future<void> refresh() async {}
  @override
  Future<List<Expense>> addAll(List<Expense> list) async {
    var next = 1000 + state.value!.length;
    final saved = [for (final e in list) e.copyWith(id: next++)];
    state = AsyncData([...saved, ...state.value!]);
    return saved;
  }
  @override
  Future<void> add(Expense e) async => addAll([e]);
  @override
  Future<void> save(Expense e) => saveAll([e]);
  @override
  Future<void> saveAll(List<Expense> list) async {
    final byId = {for (final e in list) e.id: e};
    state = AsyncData([for (final e in state.value!) byId[e.id] ?? e]);
  }
  @override
  Future<void> remove(int id) async => state = AsyncData(state.value!.where((e) => e.id != id).toList());
}

class FakeLearned extends LearnedNotifier {
  @override
  Future<Map<String, Label>> build() async => const {};
  @override
  Future<void> learn(String description, String category, String type) async =>
      state = AsyncData({...state.value!, description.toLowerCase(): (category, type)});
}

class FakeBudget extends BudgetNotifier {
  FakeBudget(this.initial);
  final double? initial;
  @override
  Future<double?> build() async => initial;
  @override
  Future<void> set(double? v) async => state = AsyncData(v);
}

/// Realistic data spread over the last six months (descriptions from the sheet).
List<Expense> sampleData(DateTime now) {
  const items = [
    (184.0, 'Cab for parents', 'Transportation', 'Need'),
    (29.0, 'Bought curd', 'Housing', 'Need'),
    (40.0, 'Tea and snacks', 'Misc', 'Want'),
    (320.0, 'Metro ticket', 'Transportation', 'Need'),
    (30.0, 'Medicine for mom', 'Medical', 'Need'),
    (418.0, 'Movie ticket', 'Entertainment', 'Want'),
    (900.0, 'Bought table', 'Utilities', 'Need'),
    (100.0, 'Petrol', 'Bike', 'Need'),
    (20.0, 'Tooth brush', 'Personal', 'Need'),
    (1105.0, 'OTTs and table lamp', 'Investment', 'Need'),
    (63.0, 'Vegetables', 'Housing', 'Need'),
    (38.0, 'Coffee', 'Misc', 'Want'),
  ];
  final out = <Expense>[];
  var id = 1;
  for (var d = 0; d < 170; d += 2) {
    final it = items[(d ~/ 2) % items.length];
    out.add(Expense(
      id: id++,
      date: DateTime(now.year, now.month, now.day).subtract(Duration(days: d)),
      amount: it.$1 * (1 + (d % 5) / 10),
      description: it.$2,
      category: it.$3,
      paymentMethod: d % 7 == 0 ? 'Cash' : 'UPI',
      type: it.$4,
    ));
  }
  for (var m = 0; m < 6; m++) {
    out.add(Expense(
      id: id++,
      date: DateTime(now.year, now.month - m, 6),
      amount: 8000,
      description: 'Home rent',
      category: 'Housing',
      type: 'Need',
    ));
  }
  out.sort((a, b) => b.date.compareTo(a.date));
  return out;
}

Widget app(List<Expense> data, {double? budget}) => ProviderScope(
      overrides: [
        expensesProvider.overrideWith(() => FakeExpenses(data)),
        learnedProvider.overrideWith(FakeLearned.new),
        budgetProvider.overrideWith(() => FakeBudget(budget)),
      ],
      child: const ExpenseTrackerApp(),
    );

void main() {
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2340);
    binding.platformDispatcher.views.first.devicePixelRatio = 2.75;
  });

  testWidgets('dashboard, expenses and settings render without layout errors', (tester) async {
    await tester.pumpWidget(app(sampleData(DateTime.now())));
    await tester.pumpAndSettle();
    expect(find.text('Expense Dashboard'), findsOneWidget);
    expect(find.text('Highest Spending Category'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Monthly spending'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Monthly spending'), findsOneWidget);

    await tester.tap(find.text('Expenses').last);
    await tester.pumpAndSettle();
    expect(find.text('This Month'), findsOneWidget);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('Export to Excel'), findsOneWidget);
  });

  testWidgets('empty state shows the voice call-to-action', (tester) async {
    await tester.pumpWidget(app(const []));
    await tester.pumpAndSettle();
    expect(find.text('Log your first expense'), findsOneWidget);
  });

  testWidgets('typed sentence is saved immediately as three expenses', (tester) async {
    await tester.pumpWidget(app(const []));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Log by voice'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Type instead'));
    // A focused TextField blinks its cursor forever, so pump fixed frames.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField),
        'I have spent 40 rs on tea and i bought the book for 300rs and i also spent on the petrol and there i have spent 210 rs');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Saved straight away – no extra confirmation step.
    expect(find.textContaining('Saved 3 expenses · ₹550'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('a budget can be set from the dashboard', (tester) async {
    final now = DateTime.now();
    await tester.pumpWidget(app([
      Expense(id: 1, date: DateTime(now.year, now.month, now.day), amount: 400, description: 'Tea', category: 'Misc', type: 'Want'),
    ]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set a monthly budget'));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), '1000');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('₹600 left'), findsOneWidget);
    expect(find.textContaining('Biggest want: Tea, ₹400'), findsOneWidget);
  });

  testWidgets('correcting a category teaches the app', (tester) async {
    await tester.pumpWidget(app([
      Expense(id: 1, date: DateTime.now(), amount: 99, description: 'Zumba', category: 'Misc', type: 'Want'),
    ]));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    expect(container.read(parserProvider).classify('zumba'), isNull);

    await tester.tap(find.text('Expenses').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zumba'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Personal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(container.read(parserProvider).classify('zumba class'), ('Personal', 'Need'));
    expect(container.read(expensesProvider).value!.single.category, 'Personal');
  });

  testWidgets('old Misc expenses can be moved in one go', (tester) async {
    await tester.pumpWidget(app([
      Expense(id: 1, date: DateTime.now(), amount: 80, description: 'Lunch', category: 'Misc', type: 'Want'),
      Expense(id: 2, date: DateTime.now(), amount: 10, description: 'Tea', category: 'Misc', type: 'Want'),
    ]));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Tidy up old Misc expenses'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Tidy up old Misc expenses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();
    final rows = container.read(expensesProvider).value!;
    expect([for (final e in rows) '${e.category}|${e.type}'], ['Personal|Need', 'Misc|Want']);
  });

  test('month insights compare with the same day last month', () {
    Expense e(int m, int d, double a, [String type = 'Need']) =>
        Expense(date: DateTime(2026, m, d), amount: a, description: 'Tea', category: 'Misc', type: type);
    final i = MonthInsights.from([
      e(11, 2, 100, 'Want'), e(11, 4, 50, 'Want'), e(11, 20, 999), // still in the future
      e(10, 3, 90), e(10, 30, 500), // after the 4th
    ], DateTime(2026, 11, 4, 21));
    expect((i.total, i.wants, i.topWantCount, i.vsLastMonth, i.daysLeft), (150, 150, 2, 60, 27));
  });

  test('every word in the list maps to a real category and type', () {
    for (final e in kLexicon.entries) {
      expect(kCategories, contains(e.value.$1), reason: e.key);
      expect(kTypes, contains(e.value.$2), reason: e.key);
    }
  });
}

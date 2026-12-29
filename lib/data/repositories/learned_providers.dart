import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/voice/parser/classifier.dart';
import '../../features/voice/parser/expense_lexicon.dart';
import '../../features/voice/parser/expense_parser.dart';
import '../db/app_database.dart';

/// Corrections the user made: phrase -> (category, Need/Want).
final learnedProvider = AsyncNotifierProvider<LearnedNotifier, Map<String, Label>>(LearnedNotifier.new);

class LearnedNotifier extends AsyncNotifier<Map<String, Label>> {
  @override
  Future<Map<String, Label>> build() async {
    try {
      return await AppDatabase.instance.learned();
    } catch (_) {
      return const {}; // logging must keep working without them
    }
  }

  Future<void> learn(String description, String category, String type) async {
    final key = ExpenseClassifier.keyFor(description);
    if (key.isEmpty) return;
    await AppDatabase.instance.learn(key, category, type);
    state = AsyncData({...?state.value, key: (category, type)});
  }

  Future<void> forget(String phrase) async {
    await AppDatabase.instance.forget(phrase);
    state = AsyncData({...?state.value}..remove(phrase));
  }
}

/// Parser that knows the built-in words plus everything learned so far.
final parserProvider = Provider<ExpenseParser>(
    (ref) => ExpenseParser(learned: ref.watch(learnedProvider).value ?? const {}));

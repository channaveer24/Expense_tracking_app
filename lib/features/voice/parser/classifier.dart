import 'expense_lexicon.dart';

/// Decides category and Need/Want from a cleaned-up description.
class ExpenseClassifier {
  /// [learned] holds the user's own corrections: phrase -> label.
  ExpenseClassifier({Map<String, Label> learned = const {}})
      : _learned = {for (final e in learned.entries) keyFor(e.key): e.value} {
    for (final e in kLexicon.entries) {
      _add(e.key, e.value);
    }
    _learned.forEach(_add); // the user's word beats the built-in one
  }

  final Map<String, Label> _learned;
  final Map<String, Label> _rules = {};
  int _longest = 1;

  void _add(String phrase, Label label) {
    final tokens = _tokens(phrase);
    if (tokens.isEmpty) return;
    _rules[tokens.join(' ')] = label;
    if (tokens.length > _longest) _longest = tokens.length;
  }

  /// The form under which a correction is remembered.
  static String keyFor(String description) =>
      description.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

  static final _connector = RegExp(r'\s(?:for|from|to|at|in|with|near|on|by)\s');

  /// null when nothing in [description] is recognised.
  Label? classify(String description) {
    final text = keyFor(description);
    if (text.isEmpty) return null;
    final exact = _learned[text];
    if (exact != null) return exact;
    // What was bought comes first, the rest is context: "cab to hospital"
    // is a cab, "tea at the restaurant" is tea.
    final parts = text.split(_connector);
    Label? weak;
    for (final part in parts) {
      final hit = _best(part);
      if (hit == null) continue;
      if (!hit.weak) return hit.label;
      weak ??= hit.label;
    }
    return weak;
  }

  ({Label label, bool weak})? _best(String text) {
    final t = _tokens(text);
    Label? strong, weak;
    var end = t.length;
    // Scan from the end: in "table lamp" or "chicken biryani" the last word
    // names the thing. Longer phrases are tried first.
    while (end > 0) {
      var step = 1;
      for (var n = end < _longest ? end : _longest; n >= 1; n--) {
        final phrase = t.sublist(end - n, end).join(' ');
        final label = _rules[phrase];
        if (label == null) continue;
        if (kWeakWords.contains(phrase) && !_learned.containsKey(phrase)) {
          weak ??= label;
        } else {
          strong ??= label;
        }
        step = n;
        break;
      }
      if (strong != null) return (label: strong, weak: false);
      end -= step;
    }
    return weak == null ? null : (label: weak, weak: true);
  }

  static List<String> _tokens(String s) => [
        for (final m in RegExp('[a-z0-9&]+').allMatches(s.toLowerCase())) _singular(m[0]!),
      ];

  static String _singular(String w) {
    if (w.length > 4 && RegExp('(ch|sh|x|ss)es\$').hasMatch(w)) return w.substring(0, w.length - 2);
    if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) return w.substring(0, w.length - 1);
    return w;
  }
}

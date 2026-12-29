import 'expense_lexicon.dart';
import 'protected_words.dart';

/// Fixes misspelt or misheard expense words: "vegitables" -> "vegetables",
/// "medicin" -> "medicine", "patrol" -> "petrol".
///
/// It only ever changes a word into one the app knows about, and leaves
/// alone anything that is already a real word ([kProtectedWords]) or that
/// the user has taught the app ([extraKnown]).
class SpellingCorrector {
  SpellingCorrector({Iterable<String> extraKnown = const []}) : _extra = extraKnown.toSet();

  final Set<String> _extra;

  /// Useful words that are not expenses themselves.
  static const _helpers = {
    'rupees', 'rupee', 'hundred', 'thousand', 'yesterday', 'today', 'spent', 'bought', 'paid',
    'phonepe', 'paytm', 'gpay', 'cash', 'card',
  };

  static final Set<String> _vocabulary = {
    for (final k in kLexicon.keys)
      for (final w in k.split(RegExp('[^a-z]+')))
        if (w.length >= 3) ...{w, if (w.length >= 4) _plural(w)},
    ..._helpers,
  };

  static final List<MapEntry<RegExp, String>> _phrases = [
    for (final e in kSoundsLike.entries) MapEntry(RegExp('\\b${e.key}\\b'), e.value),
  ];

  static final _word = RegExp('[a-z]+');

  /// Expects lower-case text.
  String correct(String text) {
    var t = text;
    for (final p in _phrases) {
      t = t.replaceAll(p.key, p.value);
    }
    return t.replaceAllMapped(_word, (m) {
      final w = m[0]!;
      if (_extra.contains(w) || kProtectedWords.contains(w)) return w;
      return suggest(w) ?? w;
    });
  }

  /// Closest known word, or null when [w] is fine or nothing is close.
  /// Ignores [kProtectedWords], which is generated from this function.
  static String? suggest(String w) {
    if (w.length < 4 || isKnown(w)) return null;
    final allowed = w.length >= 8 ? 2 : 1;
    String? best;
    var bestScore = 99;
    for (final v in _vocabulary) {
      // Mistakes rarely hit the first letter; short words need more care.
      if (v.length < 4 || v[0] != w[0] || (v.length - w.length).abs() > allowed) continue;
      // "mila" is probably a name, not "milk": four letters may only be
      // swapped around or have one missing.
      if (w.length == 4 && v.length <= 4 && !_isSwap(w, v)) continue;
      final d = _distance(w, v);
      if (d > allowed) continue;
      final score = d * 2 + (v.length == w.length ? 0 : 1);
      if (score < bestScore) {
        bestScore = score;
        best = v;
      }
    }
    return best;
  }

  static bool isKnown(String w) =>
      _vocabulary.contains(w) || (w.length == 4 && w.endsWith('s') && _vocabulary.contains(w.substring(0, 3)));

  static String _plural(String w) {
    if (RegExp(r'[^aeiou]y$').hasMatch(w)) return '${w.substring(0, w.length - 1)}ies';
    if (RegExp(r'(ch|sh|x|ss)$').hasMatch(w)) return '${w}es';
    return w.endsWith('s') ? w : '${w}s';
  }

  static bool _isSwap(String a, String b) => a.length == b.length && _distance(a, b) == 1 && _sorted(a) == _sorted(b);
  static String _sorted(String s) => (s.split('')..sort()).join();

  /// Edit distance where swapping two neighbouring letters counts as one.
  static int _distance(String a, String b) {
    var prev2 = <int>[];
    var prev = [for (var j = 0; j <= b.length; j++) j];
    for (var i = 1; i <= a.length; i++) {
      final cur = [i];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = prev[j - 1] + cost;
        if (prev[j] + 1 < v) v = prev[j] + 1;
        if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] && prev2[j - 2] + 1 < v) {
          v = prev2[j - 2] + 1;
        }
        cur.add(v);
      }
      prev2 = prev;
      prev = cur;
    }
    return prev[b.length];
  }
}

import 'dart:math';

/// Normalizes Japanese/English answers for fair offline grading,
/// including Katakana -> Hiragana conversion and punctuation/space removal.
class TextNormalizer {
  static final RegExp _stripPunctuation = RegExp(
    r'[\s\u3000.,!?;:"\x27()\[\]{}\-—–_~`^/\\|。、！？・「」『』（）【】…]+',
  );

  static String katakanaToHiragana(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      // Standard Katakana block (ァ..ヶ) -> Hiragana (ぁ..ゖ)
      if (rune >= 0x30A1 && rune <= 0x30F6) {
        buffer.writeCharCode(rune - 0x60);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static String normalize(String input) {
    final lower = input.trim().toLowerCase();
    final hira = katakanaToHiragana(lower);
    return hira.replaceAll(_stripPunctuation, '');
  }

  static double similarity(String a, String b) {
    final na = normalize(a);
    final nb = normalize(b);
    if (na.isEmpty && nb.isEmpty) return 1.0;
    if (na.isEmpty || nb.isEmpty) return 0.0;
    if (na == nb) return 1.0;

    final dist = _levenshtein(na, nb);
    final maxLen = max(na.length, nb.length);
    return (1.0 - (dist / maxLen)).clamp(0.0, 1.0);
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }

  /// Checks similarity against both [answer] and optional [furiganaPrompt].
  /// Returns `(isCorrect, bestScore)` using the 0.82 backend threshold for
  /// speaking / short_answer / word_blocks.
  static ({bool isCorrect, double score}) gradeOffline({
    required String questionType,
    required String answer,
    required String userInput,
    String? furiganaPrompt,
    String? selfGrade,
  }) {
    if (questionType == 'self_grade') {
      final correct = selfGrade == 'good';
      return (isCorrect: correct, score: correct ? 1.0 : (selfGrade == 'hard' ? 0.6 : 0.0));
    }

    if (questionType == 'mcq') {
      final exact = normalize(userInput) == normalize(answer);
      return (isCorrect: exact, score: exact ? 1.0 : 0.0);
    }

    var best = similarity(userInput, answer);
    if (furiganaPrompt != null && furiganaPrompt.trim().isNotEmpty) {
      best = max(best, similarity(userInput, furiganaPrompt));
    }
    return (isCorrect: best >= 0.82, score: best);
  }

  /// Strict target-language sanitization for STT transcripts:
  /// - In `en-US` mode, strips accidental Hiragana/Katakana/CJK/Hangul characters.
  /// - In `ja-JP` mode, preserves Japanese text verbatim (trimmed).
  static String sanitizeTranscriptForLanguage(String text, String localeId) {
    final trimmed = text.trim();
    if (localeId.toLowerCase().startsWith('en')) {
      final cleaned = trimmed
          .replaceAll(RegExp(r'[\u3040-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uAC00-\uD7AF\u3000-\u303F]+'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      return cleaned;
    }
    return trimmed;
  }
}

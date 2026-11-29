import 'dart:math' as math;
import '../models/ui_models.dart';

/// Result of matching a customer against contacts.
class CustomerMatchResult {
  final PersonItem? autoSelected;
  final List<ScoredCustomer> candidates;

  const CustomerMatchResult({
    required this.autoSelected,
    required this.candidates,
  });

  bool get hasAutoSelected => autoSelected != null;
}

class ScoredCustomer {
  final PersonItem person;
  final double score; // 0.0 to 1.0
  final bool phoneticMatch;

  const ScoredCustomer({
    required this.person,
    required this.score,
    this.phoneticMatch = false,
  });

  @override
  String toString() => 'ScoredCustomer(${person.name}, score: $score)';
}

/// Phonetic matcher for contacts in Indian shop environments.
class CustomerMatcher {
  static const double autoSelectThreshold = 0.85;

  static const Map<String, String> _consonants = {
    // Devanagari
    'क': 'k', 'ख': 'kh', 'ग': 'g', 'घ': 'gh', 'ङ': 'ng',
    'च': 'ch', 'छ': 'chh', 'ज': 'j', 'झ': 'jh', 'ञ': 'ny',
    'ट': 't', 'ठ': 'th', 'ड': 'd', 'ढ': 'dh', 'ण': 'n',
    'त': 't', 'थ': 'th', 'द': 'd', 'ध': 'dh', 'न': 'n',
    'प': 'p', 'फ': 'f', 'ब': 'b', 'भ': 'bh', 'म': 'm',
    'य': 'y', 'र': 'r', 'ल': 'l', 'व': 'v', 'श': 'sh', 'ष': 'sh', 'स': 's', 'ह': 'h',
    'ड़': 'd', 'ढ़': 'dh', 'क़': 'q', 'ख़': 'kh', 'ग़': 'gh', 'ज़': 'z', 'फ़': 'f',
    // Gujarati
    'ક': 'k', 'ખ': 'kh', 'ગ': 'g', 'ઘ': 'gh',
    'ચ': 'ch', 'છ': 'chh', 'જ': 'j', 'ઝ': 'jh',
    'ટ': 't', 'ઠ': 'th', 'ડ': 'd', 'ઢ': 'dh', 'ણ': 'n',
    'ત': 't', 'થ': 'th', 'દ': 'd', 'ધ': 'dh', 'ન': 'n',
    'પ': 'p', 'ફ': 'f', 'બ': 'b', 'ભ': 'bh', 'મ': 'm',
    'ય': 'y', 'ર': 'r', 'લ': 'l', 'વ': 'v', 'શ': 'sh', 'ષ': 'sh', 'સ': 's', 'હ': 'h', 'ળ': 'l',
  };

  static const Map<String, String> _vowels = {
    // Devanagari
    'अ': 'a', 'आ': 'a', 'इ': 'i', 'ई': 'i', 'उ': 'u', 'ऊ': 'u', 'ऋ': 'ri', 'ए': 'e', 'ऐ': 'ai', 'ओ': 'o', 'औ': 'au',
    // Gujarati
    'અ': 'a', 'આ': 'a', 'ઇ': 'i', 'ઈ': 'i', 'ઉ': 'u', 'ઊ': 'u', 'ઋ': 'ri', 'એ': 'e', 'ઐ': 'ai', 'ઓ': 'o', 'ઔ': 'au',
  };

  static const Map<String, String> _matras = {
    // Devanagari
    'ा': 'a', 'ि': 'i', 'ी': 'i', 'ु': 'u', 'ू': 'u', 'ृ': 'ri', 'े': 'e', 'ै': 'ai', 'ो': 'o', 'ौ': 'au', 'ं': 'n', 'ँ': 'n', 'ः': 'h',
    // Gujarati
    'ા': 'a', 'િ': 'i', 'ી': 'i', 'ુ': 'u', 'ૂ': 'u', 'ૃ': 'ri', 'ે': 'e', 'ૈ': 'ai', 'ો': 'o', 'ૌ': 'au', 'ં': 'n', 'ઃ': 'h',
  };

  static const Set<String> _virama = {'्', '્'};

  /// Transliterates Devanagari (Hindi) or Gujarati text into Latin alphabet phonetics.
  static String transliterateIndicToLatin(String text) {
    final buffer = StringBuffer();
    final runesList = text.runes.toList();

    for (var i = 0; i < runesList.length; i++) {
      final ch = String.fromCharCode(runesList[i]);
      final next = i + 1 < runesList.length ? String.fromCharCode(runesList[i + 1]) : null;

      if (_vowels.containsKey(ch)) {
        buffer.write(_vowels[ch]);
      } else if (_consonants.containsKey(ch)) {
        buffer.write(_consonants[ch]);
        if (next != null && _virama.contains(next)) {
          // Virama / Halant: consonant cluster without implicit vowel
          i++;
        } else if (next != null && _matras.containsKey(next)) {
          buffer.write(_matras[next]);
          i++;
        } else if (next != null && (_consonants.containsKey(next) || _vowels.containsKey(next))) {
          buffer.write('a');
        }
      } else if (_matras.containsKey(ch)) {
        buffer.write(_matras[ch]);
      } else {
        buffer.write(ch);
      }
    }

    return buffer.toString();
  }

  /// Phonetically normalizes a string:
  /// - Strips honorifics (bhai, ben, ji, kaka, etc.)
  /// - Maps equivalent vowels (ee -> i, oo -> u, aa -> a)
  /// - Maps equivalent consonants (w -> v, sh -> s, ph -> f, etc.)
  /// - Deduplicates repeated consonants (patell -> patel)
  static String normalizePhonetic(String str) {
    var s = str.toLowerCase();
    // Strip punctuation
    s = s.replaceAll(RegExp(r'[.,/#!$%^&*;:{}=\-_`~()]'), ' ');
    // Remove honorifics
    s = s.replaceAll(
      RegExp(r'\b(bhai|bhaiya|ben|kaka|uncle|aunty|seth|sethji|sheth|sahab|saab|ji|kumar|singh)\b', caseSensitive: false),
      ' ',
    );
    s = s.replaceAll(RegExp(r'(bhai|ben|kaka|seth|sheth|ji)$', caseSensitive: false), '');

    // Vowel equivalences
    s = s.replaceAll(RegExp(r'ee+'), 'i');
    s = s.replaceAll(RegExp(r'oo+'), 'u');
    s = s.replaceAll(RegExp(r'aa+'), 'a');

    // Consonants
    s = s.replaceAll('w', 'v');
    s = s.replaceAll('sh', 's');
    s = s.replaceAll('ph', 'f');
    s = s.replaceAll('kh', 'k');
    s = s.replaceAll('gh', 'g');
    s = s.replaceAll('bh', 'b');
    s = s.replaceAll('dh', 'd');
    s = s.replaceAll('th', 't');
    s = s.replaceAll(RegExp(r'ch+'), 'c');
    s = s.replaceAll('mehata', 'mehta');

    // Deduplicate double letters
    s = s.replaceAllMapped(RegExp(r'([a-z])\1+'), (m) => m.group(1)!);

    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Computes Levenshtein edit distance.
  static int calculateLevenshteinDistance(String a, String b) {
    final s1 = a.toLowerCase().trim();
    final s2 = b.toLowerCase().trim();

    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    var row = List<int>.generate(s2.length + 1, (i) => i);

    for (var i = 0; i < s1.length; i++) {
      var prev = i + 1;
      for (var j = 0; j < s2.length; j++) {
        final cost = s1[i] == s2[j] ? 0 : 1;
        final val = math.min(row[j + 1] + 1, math.min(prev + 1, row[j] + cost));
        row[j] = prev;
        prev = val;
      }
      row[s2.length] = prev;
    }

    return row[s2.length];
  }

  /// Double Metaphone key for regional phonetic comparison.
  static String doubleMetaphoneKey(String input) {
    if (input.trim().isEmpty) return '';
    var str = input.toUpperCase().trim();

    str = str
        .replaceAll('EE', 'I')
        .replaceAll('OO', 'U')
        .replaceAll('BH', 'B')
        .replaceAll('DH', 'D')
        .replaceAll('GH', 'G')
        .replaceAll('KH', 'K')
        .replaceAll('PH', 'F')
        .replaceAll('TH', 'T')
        .replaceAll('SH', 'S')
        .replaceAll(RegExp(r'[VW]'), 'B');

    final first = str[0];
    final rest = str.substring(1).replaceAll(RegExp(r'[AEIOUYH]'), '');
    final full = first + rest;
    return full.length > 5 ? full.substring(0, 5) : full;
  }

  /// Calculates phonetic match score (0.0 to 1.0) between spoken text and a customer contact.
  static double scoreContactMatch({
    required String transcript,
    String? candidateName,
    required String contactName,
  }) {
    final normContact = contactName.toLowerCase().trim();
    final phoneticContact = normalizePhonetic(contactName);

    // 1. Raw transcript exact containment
    final rawTrans = transcript.toLowerCase();
    if (rawTrans.contains(normContact)) {
      return 1.0;
    }

    // 2. Transliterate transcript if Indic script characters (Devanagari or Gujarati) exist
    final hasIndic = RegExp(r'[\u0900-\u097F\u0A80-\u0AFF]').hasMatch(transcript);
    final latinTranscript = hasIndic
        ? transliterateIndicToLatin(transcript).toLowerCase()
        : rawTrans;

    if (latinTranscript.contains(normContact)) {
      return 1.0;
    }

    // 3. Normalized phonetic check on full string
    final phoneticTranscript = normalizePhonetic(latinTranscript);
    if (phoneticContact.isNotEmpty && phoneticTranscript.contains(phoneticContact)) {
      return 0.98;
    }

    // 4. Token overlap of name parts (e.g. "vikram" and "mehta")
    final custParts = phoneticContact.split(RegExp(r'\s+')).where((p) => p.length >= 2).toList();
    if (custParts.length > 1) {
      final tWords = phoneticTranscript.split(RegExp(r'\s+'));
      final allPartsInTranscript = custParts.every((part) {
        return tWords.any((w) => w == part || w.contains(part) || part.contains(w));
      });
      if (allPartsInTranscript) {
        return 0.95;
      }
    }

    // 5. Check candidate name if available
    if (candidateName != null && candidateName.trim().isNotEmpty) {
      final normCand = candidateName.toLowerCase().trim();
      if (normCand == normContact) return 1.0;

      final candLatin = hasIndic
          ? transliterateIndicToLatin(candidateName).toLowerCase()
          : normCand;
      final candPhonetic = normalizePhonetic(candLatin);

      if (candPhonetic.isNotEmpty && candPhonetic == phoneticContact) {
        return 0.98;
      }

      // Levenshtein on candidate vs contact
      final dist = calculateLevenshteinDistance(candLatin, normContact);
      final maxLen = math.max(candLatin.length, normContact.length);
      if (maxLen > 0) {
        final levScore = (maxLen - dist) / maxLen;
        final d1 = doubleMetaphoneKey(candLatin);
        final d2 = doubleMetaphoneKey(normContact);
        final phoneticMatch = d1.isNotEmpty && d1 == d2;
        final combined = levScore * 0.6 + (phoneticMatch ? 0.4 : 0);
        if (combined > 0.8) return combined;
      }
    }

    // 6. First name phonetic match
    if (custParts.isNotEmpty) {
      final firstName = custParts[0];
      if (firstName.length >= 3) {
        final words = phoneticTranscript.split(RegExp(r'\s+'));
        if (words.any((w) => w == firstName || (w.length >= 4 && (w.startsWith(firstName) || firstName.startsWith(w))))) {
          return 0.85;
        }
      }
    }

    return 0.0;
  }

  /// Matches spoken text and parsed candidate name against a list of contacts.
  /// Automatically selects contact if confidence >= 0.85.
  static CustomerMatchResult match({
    required String transcript,
    String? candidateName,
    required List<PersonItem> contacts,
  }) {
    if (contacts.isEmpty) {
      return const CustomerMatchResult(autoSelected: null, candidates: []);
    }

    final scored = <ScoredCustomer>[];

    for (final contact in contacts) {
      final score = scoreContactMatch(
        transcript: transcript,
        candidateName: candidateName,
        contactName: contact.name,
      );

      final d1 = doubleMetaphoneKey(transcript);
      final d2 = doubleMetaphoneKey(contact.name);
      final phoneticMatch = d1.isNotEmpty && d1 == d2;

      scored.add(ScoredCustomer(
        person: contact,
        score: score,
        phoneticMatch: phoneticMatch,
      ));
    }

    // Sort descending by score
    scored.sort((a, b) => b.score.compareTo(a.score));

    PersonItem? autoSelected;
    if (scored.isNotEmpty && scored.first.score >= autoSelectThreshold) {
      autoSelected = scored.first.person;
    }

    return CustomerMatchResult(
      autoSelected: autoSelected,
      candidates: scored,
    );
  }
}

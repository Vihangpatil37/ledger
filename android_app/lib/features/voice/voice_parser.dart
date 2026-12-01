import '../models/ui_models.dart';

/// Intent parsed from voice speech transcripts in Hindi, Hinglish, Gujarati, and English.
class VoiceParsedIntent {
  final EntryType type;
  final int? amountPaise;
  final String? personName;
  final String? note;
  final double confidence;
  final String rawTranscript;

  const VoiceParsedIntent({
    required this.type,
    this.amountPaise,
    this.personName,
    this.note,
    required this.confidence,
    required this.rawTranscript,
  });

  /// Rupee amount helper (e.g. 150000 paise -> 1500.0)
  double? get amountRupees =>
      amountPaise != null ? amountPaise! / 100.0 : null;

  @override
  String toString() =>
      'VoiceParsedIntent(type: $type, amountPaise: $amountPaise, personName: $personName, note: $note, confidence: $confidence)';
}

/// Comprehensive Indic Voice Parser supporting Hindi, Hinglish, Gujarati, and English.
class VoiceParser {
  static const int maxPaise = 999999999; // ₹99,99,999.99

  static const Map<String, String> _devanagariDigits = {
    '०': '0', '१': '1', '२': '2', '३': '3', '४': '4',
    '५': '5', '६': '6', '७': '7', '८': '8', '९': '9',
  };

  static const Map<String, String> _gujaratiDigits = {
    '૦': '0', '૧': '1', '૨': '2', '૩': '3', '૪': '4',
    '૫': '5', '૬': '6', '૭': '7', '૮': '8', '૯': '9',
  };

  static const Map<String, int> _numberWords = {
    // English
    'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
    'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
    'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
    'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19, 'twenty': 20,
    'thirty': 30, 'forty': 40, 'fifty': 50, 'sixty': 60, 'seventy': 70,
    'eighty': 80, 'ninety': 90, 'hundred': 100, 'thousand': 1000,
    // Hinglish / Hindi Latin
    'ek': 1, 'do': 2, 'teen': 3, 'chaar': 4, 'char': 4,
    'paanch': 5, 'panch': 5, 'chhe': 6, 'che': 6, 'saat': 7,
    'aath': 8, 'nau': 9, 'das': 10, 'gyarah': 11, 'gyaarah': 11,
    'barah': 12, 'baarah': 12, 'terah': 13, 'chaudah': 14, 'choudah': 14,
    'pandrah': 15, 'solah': 16, 'satrah': 17, 'atharah': 18, 'athaarah': 18,
    'unnees': 19, 'unnis': 19, 'bees': 20, 'pachees': 25, 'tees': 30,
    'chaalis': 40, 'chalis': 40, 'pachaas': 50, 'pachas': 50, 'saath': 60,
    'sath': 60, 'sattar': 70, 'assi': 80, 'nabbe': 90, 'sau': 100,
    'so': 100, 'sai': 100, 'hazaar': 1000, 'hazar': 1000, 'hajar': 1000,
    'lakh': 100000, 'laakh': 100000, 'lac': 100000,
    // Devanagari Hindi
    'एक': 1, 'दो': 2, 'तीन': 3, 'चार': 4, 'पांच': 5,
    'पाँच': 5, 'छह': 6, 'छः': 6, 'सात': 7, 'आठ': 8,
    'नौ': 9, 'दस': 10, 'ग्यारह': 11, 'बारह': 12, 'तेरह': 13,
    'चौदह': 14, 'पंद्रह': 15, 'सोलह': 16, 'सत्रह': 17, 'अठारह': 18,
    'उन्नीस': 19, 'बीस': 20, 'पच्चीस': 25, 'तीस': 30, 'चालीस': 40,
    'पचास': 50, 'साठ': 60, 'सत्तर': 70, 'अस्सी': 80, 'नब्बे': 90,
    'सौ': 100, 'हज़ार': 1000, 'हजार': 1000, 'लाख': 100000,
    // Gujarati
    'એક': 1, 'બે': 2, 'ત્રણ': 3, 'ચાર': 4, 'પાંચ': 5,
    'છ': 6, 'સાત': 7, 'આઠ': 8, 'નવ': 9, 'દસ': 10,
    'અગિયાર': 11, 'બાર': 12, 'તેર': 13, 'ચૌદ': 14, 'પંદર': 15,
    'સોળ': 16, 'સત્તર': 17, 'અઢાર': 18, 'ઓગણીસ': 19, 'વીસ': 20,
    'પચ્ચીસ': 25, 'ત્રીસ': 30, 'ચાલીસ': 40, 'પચાસ': 50, 'સાઠ': 60,
    'સિત્તેર': 70, 'એંસી': 80, 'નેવું': 90, 'સો': 100, 'હજાર': 1000,
    'લાખ': 100000,
  };

  static final List<MapEntry<RegExp, int>> _compoundSpecials = [
    // 150
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:dedh|डेढ़|દોઢ)\s+(?:sau|so|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 150),
    // 250
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:dhai|dhayi|ढाई|અઢી)\s+(?:sau|so|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 250),
    // 125
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:sawa|सवा|સવા)\s+(?:sau|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 125),
    // 175
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:paune\s+do|पौने\s+दो|પોણા\s+બે)\s+(?:sau|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 175),
    // 275
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:paune\s+teen|पौने\s+तीन|પોણા\s+ત્રણ)\s+(?:sau|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 275),
    // 350
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:saadhe\s+teen|साढ़े\s+तीन|સાડા\s+ત્રણ)\s+(?:sau|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 350),
    // 450
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:saadhe\s+chaar|saadhe\s+char|साढ़े\s+चार|સાડા\s+ચાર)\s+(?:sau|सौ|સો)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 450),
    // 1500
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:dedh|डेढ़|દોઢ)\s+(?:hazaar|hazar|हज़ार|हजार|હજાર)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 1500),
    // 2500
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:dhai|ढाई|અઢી)\s+(?:hazaar|hazar|हज़ार|हजार|હજાર)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 2500),
    // 1250
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:sawa|सवा|સવા)\s+(?:hazaar|hazar|हज़ार|हजार|હજાર)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 1250),
    // 1750
    MapEntry(RegExp(r'(?:^|[\s\p{P}])(?:paune\s+do|पौने\s+दो|પોણા\s+બે)\s+(?:hazaar|hazar|हज़ार|हजार|હજાર)(?=$|[\s\p{P}])', unicode: true, caseSensitive: false), 1750),
  ];

  static const String _autoItems =
      r'(?:car\s*servicing|car\s*service|bike\s*servicing|bike\s*service|wheel\s*alignment|clutch\s*plate|brake\s*pad|engine\s*oil|oil\s*change|spare\s*parts|labour\s*charge|servicing|service|repairing|repair|puncture|battery|filter|washing|labour|tyre|સર્વિસિંગ|રિપેરિંગ|ઓઇલ|ટાયર|પંચર|બેટરી|મજૂરી|બ્રેક\s*પેડ|સ્પેર\s*પાર્ટ્સ|વોશિંગ|ગાડી|બાઇક|सर्विसिंग|रिपेयरिंग|तेल|मोबिल|ब्रेक\s*पैड|टायर|पंचर|बैटरी|मजदूरी|लेबर|क्लच\s*प्लेट|वाशिंग|गाड़ी)';

  static const String _flatmateItems =
      r'(?:room\s*rent|electricity\s*bill|water\s*bill|movie\s*tickets|cab\s*fare|rent|dinner|lunch|movie|tickets|party|petrol|diesel|wifi|grocery|split|લાઇટ\s*બિલ|રૂમ\s*ભાડું|ભાડું|જમવાનું|પિક્ચર|પેટ્રોલ|કરિયાણું|પાર્ટી|ભાગ|रूम\s*रेंट|किराया|खाना|डिनर|पिक्चर|टिकट|पार्टी|पेट्रोल|बिजली\s*बिल|राशन|कंट्रीब्यूशन)';

  static const String _vendorItems =
      r'(?:vendor\s*payment|supplier\s*bill|salary\s*advance|office\s*expense|client\s*payment|salary|advance|invoice|freight|courier|વેન્ડર\s*પેમેન્ટ|પગાર|એડવાન્સ|ઇન્વોઇસ|સપ્લાયર|બિલ|ઓફિસ\s*ખર્ચ|वेंडर\s*पेमेंट|सप्लायर\s*बिल|सैलरी|पगार|तनख्वाह|इनवॉइस|एडवांस|ऑफिस\s*खर्च)';

  static const String _retailItems =
      r'(?:chai\s*sutta|cutting\s*chai|masala\s*chai|bun\s*maska|maska\s*bun|vada\s*pav|water\s*bottle|pani\s*bottle|chai|tea|cutting|coffee|samosa|samose|kachori|biskut|biscuit|sutta|cigarette|cigratte|paratha|maggi|sandwich|poha|cold\s*drink|chips|namkeen)';

  static const String _physicalItems =
      '(?:$_autoItems|$_flatmateItems|$_vendorItems|$_retailItems)';

  static const String _paymentModes = r'(?:online|cash|gpay|phonepe|paytm|upi)';

  static final RegExp _itemRegex = RegExp(
    '(?:^|[\\s\\p{P}])(?:(?:(?:[1-9]|1[0-9]|20|ek|do|teen|chaar|paanch)\\s*(?:cup|plate|half|full|packet)?\\s*)?$_physicalItems|$_paymentModes)(?=\$|[\\s\\p{P}])',
    unicode: true,
    caseSensitive: false,
  );

  static const Set<String> _honorificWords = {
    'ji', 'bhai', 'ben', 'bhaiya', 'uncle', 'aunty', 'kaka', 'kaki',
    'seth', 'sethji', 'sheth', 'sahab', 'saab', 'sir', 'madam',
    'kumar', 'singh', 'ji bhai',
    'जी', 'भाई', 'भैया', 'अंकल', 'आंटी', 'काका', 'सेठ', 'साहब', 'सर',
    'જી', 'ભાઈ', 'બેન', 'કાકા', 'શેઠ',
  };

  static const Set<String> _firstPersonPronouns = {
    'mere', 'mujhe', 'humko', 'hamne', 'humne', 'maine', 'hamara',
    'humein', 'apne', 'apna', 'me', 'my', 'us', 'we', 'i',
    'mane', 'amne', 'મેં', 'મને', 'અમને', 'મારા', 'मैंने', 'मुझे', 'हमने', 'मेरे',
  };

  /// Normalizes Devanagari numerals (०-९) and Gujarati numerals (૦-૯) to standard ASCII digits.
  static String normalizeDigits(String text) {
    var result = text;
    // Replace Devanagari digits
    result = result.replaceAllMapped(RegExp(r'[०-९]'), (match) {
      return _devanagariDigits[match.group(0)] ?? match.group(0)!;
    });
    // Replace Gujarati digits
    result = result.replaceAllMapped(RegExp(r'[૦-૯]'), (match) {
      return _gujaratiDigits[match.group(0)] ?? match.group(0)!;
    });
    // Strip inner commas from numbers (e.g., "1,000" -> "1000", "1,50,000" -> "150000")
    result = result.replaceAllMapped(RegExp(r'(?<=\d),(?=\d)'), (match) => '');
    return result;
  }

  /// Checks whether a candidate person name is invalid (e.g. empty, pronoun, or honorific-only).
  static bool isInvalidOrHonorificOnly(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return true;

    final lower = trimmed.toLowerCase();
    // Check first person pronouns
    if (_firstPersonPronouns.contains(lower)) return true;
    if (RegExp(r'^(?:mere|mujhe|humko|hamne|maine|humein)\b', caseSensitive: false).hasMatch(lower)) {
      return true;
    }

    // Split into tokens
    final tokens = lower.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return true;

    // If ALL tokens are honorific words or pronouns, reject!
    final allHonorificOrPronoun = tokens.every(
      (t) => _honorificWords.contains(t) || _firstPersonPronouns.contains(t),
    );
    if (allHonorificOrPronoun) {
      return true;
    }

    return false;
  }

  /// Parses speech transcript into structured transaction intent.
  static VoiceParsedIntent parse(String transcript) {
    final raw = transcript.trim();
    final normalized = normalizeDigits(raw);

    final type = _parseTransactionType(normalized);
    final noteResult = _extractNote(normalized);
    final amountResult = _extractAmount(normalized, noteResult.matchedText);
    final personName = _extractPersonName(
      normalized,
      amountResult.matchedText,
      noteResult.matchedText,
    );

    // Calculate confidence
    double confidence = 0.5;
    if (amountResult.amountPaise != null && personName != null) {
      confidence = 0.95;
    } else if (amountResult.amountPaise != null) {
      confidence = 0.75;
    } else if (personName != null) {
      confidence = 0.65;
    } else {
      confidence = 0.20;
    }

    return VoiceParsedIntent(
      type: type,
      amountPaise: amountResult.amountPaise,
      personName: personName,
      note: noteResult.note,
      confidence: confidence,
      rawTranscript: raw,
    );
  }

  static EntryType _parseTransactionType(String text) {
    // 1. Customer gave money to shopkeeper: e.g. "X ne diye", "X ne mere ko 5000 diye", "X ne payment diya"
    // When a third person "ne" is the subject giving money to the shopkeeper -> RECEIVED
    if (RegExp(
          r'(?:ne|ने|ને)\s+(?:mere\s+ko|mujhe|humko|hamne|humein|મને|અમને|હમને|હમે|મને|मेरे\s+को|मुझे)?\s*.*(?:diye?|diya|de\s+diye|paid|payment|jama|aaya|mila|mile|lidha|lidhu|दिए|दिया|पेमेंट|जमा|आया|मिला|લીધા)',
          caseSensitive: false,
          unicode: true,
        ).hasMatch(text) &&
        !RegExp(r'(?:maine|humne|hamne|મેં|मैंने|हमने)\s+.*(?:udhar|diya|aapya)', caseSensitive: false, unicode: true).hasMatch(text) &&
        !RegExp(r'(?:^|[\s\p{P}])(?:udhar\s+diya|aapya)', caseSensitive: false, unicode: true).hasMatch(text)) {
      return EntryType.received;
    }

    final gaveRegex = RegExp(
      r'(?:^|[\s\p{P}])(?:udhar|udhaari|diya|diye|de\s+diya|baaki|baki|le\s+gaya|lena\s+hai|khata|likho|likh\s+do|gave|given|lent|due|borrowed|transfer|transferred|transfer\s+kiya|bheja|sent|chukavya|moklya|aapya|aapiya|aapyu|उधार|उधारी|दिया|दिए|दे\s+दिया|बाकी|ले\s+गया|लिखो|लिख\s+दो|भेजा|ट्रांसफर|આપ્યા|આપિયા|આપ્યું|ચૂકવ્યા|મોકલ્યા|બાકી|ઉધાર)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    );

    final receivedRegex = RegExp(
      r'(?:^|[\s\p{P}])(?:jama|aaya|aaye|aavya|mila|mile|malya|malyo|received|receive|got|collected|settle|settled|vasooli|wasuli|credit|credited|deposit|lidha|lidhu|rokda|cash\s*aaya|payment\s*mila|paid\s*to\s*me|જમા|લીધા|લીધું|વસૂલ|મળ્યા|આવ્યા|રોકડા|जमा|आया|आए|मिला|मिले|पेमेंट\s*मिला|वसूल|वसूली)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    );

    // Preposition cues e.g. "Got from X", "received from Suresh"
    if (RegExp(r'(?:^|[\s\p{P}])(?:got|received)\s+.*?\s+from\b', caseSensitive: false).hasMatch(text) ||
        RegExp(r'(?:^|[\s\p{P}])from\b', caseSensitive: false).hasMatch(text)) {
      return EntryType.received;
    }

    if (receivedRegex.hasMatch(text) &&
        !RegExp(r'(?:^|[\s\p{P}])udhar\s+diya(?=$|[\s\p{P}])', caseSensitive: false, unicode: true).hasMatch(text)) {
      return EntryType.received;
    }

    if (gaveRegex.hasMatch(text)) {
      return EntryType.gave;
    }

    // Default in ledger context is Udhar (GAVE)
    return EntryType.gave;
  }

  static ({String? note, String? matchedText}) _extractNote(String text) {
    // 1. English 'for ...' pattern e.g. 'for car servicing', 'for samosa'
    final forMatch = RegExp(
      r'(?:^|[\s\p{P}])for\s+([a-zA-Z0-9\u0900-\u097F\u0A80-\u0AFF\s]+?)(?=\s+(?:to|from|by|\d|rs|rupaye|rupees|$)|$)',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (forMatch != null && forMatch.group(1)?.trim().isNotEmpty == true) {
      return (note: forMatch.group(1)!.trim(), matchedText: forMatch.group(0)!.trim());
    }

    // 2. Hindi: "<Note> ke liye / के लिए" e.g. "Ramesh bhai ko car servicing ke liye 4500 diya"
    final keLiyeMatch = RegExp(
      r'(?:^|[\s\p{P}])([a-zA-Z0-9\u0900-\u097F\s]+?)\s+(?:ke\s+liye|के\s+लिए)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (keLiyeMatch != null && keLiyeMatch.group(1)?.trim().isNotEmpty == true) {
      final rawCand = keLiyeMatch.group(1)!.trim();
      final noteCand = rawCand.replaceAll(RegExp(r'^.*?\s+(?:ko|se|ne|को|से|ने)\s+', caseSensitive: false, unicode: true), '').trim();
      if (noteCand.isNotEmpty && !isInvalidOrHonorificOnly(noteCand)) {
        return (note: noteCand, matchedText: keLiyeMatch.group(0)!.trim());
      }
    }

    // 3. Hindi/Gujarati: "<Note> ka / ki / mate / na / માટે / ના"
    // e.g. "Suresh se room rent ka 6000 mila", "Ramesh bhai ne car servicing na 4500 aapya", "room rent na 7000 malya"
    final prepNoteMatch = RegExp(
      r'(?:^|[\s\p{P}])([a-zA-Z0-9\u0900-\u097F\u0A80-\u0AFF\s]+?)\s+(?:ka|ki|mate|na|का|की|માટે|ના)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (prepNoteMatch != null && prepNoteMatch.group(1)?.trim().isNotEmpty == true) {
      final rawCand = prepNoteMatch.group(1)!.trim();
      final noteCand = rawCand.replaceAll(RegExp(r'^.*?\s+(?:ko|se|ne|પાસેથી|pasethi|को|से|ने)\s+', caseSensitive: false, unicode: true), '').trim();
      if (noteCand.isNotEmpty && !isInvalidOrHonorificOnly(noteCand)) {
        return (note: noteCand, matchedText: prepNoteMatch.group(0)!.trim());
      }
    }

    // 4. Physical / Industry items dictionary match (garage, flatmates, company/vendor, retail)
    final itemMatch = _itemRegex.firstMatch(text);
    if (itemMatch != null && itemMatch.group(0)?.trim().isNotEmpty == true) {
      final rawMatch = itemMatch.group(0)!.trim();
      return (note: rawMatch, matchedText: rawMatch);
    }

    return (note: null, matchedText: null);
  }

  static ({int? amountPaise, String? matchedText}) _extractAmount(
    String text,
    String? noteText,
  ) {
    // 1. Compound specials (dedh sau, dhai sau, etc.)
    for (final compound in _compoundSpecials) {
      final m = compound.key.firstMatch(text);
      if (m != null) {
        final paise = compound.value * 100;
        return (amountPaise: paise <= maxPaise ? paise : maxPaise, matchedText: m.group(0)!.trim());
      }
    }

    // 2. Multipliers: e.g. "do hazaar", "paanch sau", "तीन सौ", "૫ સો", "2 hazaar"
    final multRegex = RegExp(
      r'(?:^|[\s\p{P}])([0-9]+|ek|do|teen|chaar|char|paanch|panch|chhe|che|saat|aath|nau|das|एक|दो|तीन|चार|पांच|पाँच|छह|सात|आठ|नौ|दस|એક|બે|ત્રણ|ચાર|પાંચ|છ|સાત|આઠ|નવ|દસ)\s+(hazaar|hazar|हज़ार|हजार|હજાર|sau|so|सौ|સો|lakh|laakh|लाख|લાખ)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    );
    final multMatch = multRegex.firstMatch(text);
    if (multMatch != null) {
      final unitRaw = multMatch.group(1)!.toLowerCase();
      final multRaw = multMatch.group(2)!.toLowerCase();

      final int u = int.tryParse(unitRaw) ?? _numberWords[unitRaw] ?? 1;
      int multiplier = 100;
      if (RegExp(r'hazaar|hazar|हज़ार|हजार|હજાર', caseSensitive: false).hasMatch(multRaw)) {
        multiplier = 1000;
      } else if (RegExp(r'lakh|laakh|लाख|લાખ', caseSensitive: false).hasMatch(multRaw)) {
        multiplier = 100000;
      }

      final totalRupees = u * multiplier;
      final paise = totalRupees * 100;
      return (amountPaise: paise <= maxPaise ? paise : null, matchedText: multMatch.group(0)!.trim());
    }

    // 3. Digits with currency markers (₹50, 50 rs, 50 rupaye, etc.)
    final currDigitRegex = RegExp(
      r'(?:₹|rs\.?|inr)?\s*(\d+(?:\.\d{1,2})?)\s*(?:rs|rupaye|rupay|rupees|roopaye|रुपये|रुपए|રૂપિયા|રૂ|\/-)',
      caseSensitive: false,
      unicode: true,
    );
    final currMatch = currDigitRegex.firstMatch(text);
    if (currMatch != null) {
      final val = double.tryParse(currMatch.group(1)!);
      if (val != null) {
        final paise = (val * 100).round();
        return (amountPaise: paise <= maxPaise ? paise : null, matchedText: currMatch.group(0)!.trim());
      }
    }

    // 4. Standalone digits (ignore digits in the note, e.g. "2" in "2 chai")
    var textForDigits = text;
    if (noteText != null) {
      textForDigits = textForDigits.replaceFirst(noteText, ' ');
    }
    final digitMatch = RegExp(r'(?:^|[\s\p{P}])(\d+(?:\.\d{1,2})?)(?=$|[\s\p{P}])', unicode: true).firstMatch(textForDigits);
    if (digitMatch != null) {
      final val = double.tryParse(digitMatch.group(1)!);
      if (val != null) {
        final paise = (val * 100).round();
        return (amountPaise: paise <= maxPaise ? paise : null, matchedText: digitMatch.group(1)!.trim());
      }
    }

    // 5. Standalone number words from dictionary (sau, hazaar, pachaas, bees, etc.)
    for (final entry in _numberWords.entries) {
      final escapedKey = RegExp.escape(entry.key);
      final wordRegex = RegExp(
        '(?:^|[\\s\\p{P}])$escapedKey(?=\$|[\\s\\p{P}])',
        caseSensitive: false,
        unicode: true,
      );
      if (wordRegex.hasMatch(textForDigits)) {
        final paise = entry.value * 100;
        return (amountPaise: paise <= maxPaise ? paise : null, matchedText: entry.key);
      }
    }

    return (amountPaise: null, matchedText: null);
  }

  static String? _extractPersonName(
    String text,
    String? amountText,
    String? noteText,
  ) {
    // 1. "Vikram Mehta ne / ने / ને ..."
    final neMatch = RegExp(
      r'(?:^|[\s\p{P}])([a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+(?:\s+[a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+){0,2}(?:\s+(?:ji|bhai|bhaiya|uncle|sir|aunty|ben|kaka))?)\s+(?:ne|ने|ને)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (neMatch != null) {
      final cand = neMatch.group(1)?.trim();
      if (cand != null && !isInvalidOrHonorificOnly(cand)) {
        return _cleanPersonName(cand);
      }
    }

    // 2. "Ramesh Kumar ko / को / ને ..."
    final koMatch = RegExp(
      r'(?:^|[\s\p{P}])([a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+(?:\s+[a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+){0,2}(?:\s+(?:ji|bhai|bhaiya|uncle|sir|aunty|ben|kaka))?)\s+(?:ko|को)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (koMatch != null) {
      final cand = koMatch.group(1)?.trim();
      if (cand != null && !isInvalidOrHonorificOnly(cand)) {
        return _cleanPersonName(cand);
      }
    }

    // 3. "Suresh Sharma se / से / પાસેથી / pasethi ..."
    final seMatch = RegExp(
      r'(?:^|[\s\p{P}])([a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+(?:\s+[a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+){0,2}(?:\s+(?:ji|bhai|bhaiya|uncle|sir|aunty|ben|kaka))?)\s+(?:se|से|પાસેથી|pasethi)(?=$|[\s\p{P}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (seMatch != null) {
      final cand = seMatch.group(1)?.trim();
      if (cand != null && !isInvalidOrHonorificOnly(cand)) {
        return _cleanPersonName(cand);
      }
    }

    // 4. "to Amit Sharma", "from Rajesh", "by Rahul"
    final toFromMatch = RegExp(
      r'(?:^|[\s\p{P}])(?:to|from|by)\s+([a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+(?:\s+[a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+){0,2}(?:\s+(?:ji|bhai|sir))?)',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(text);
    if (toFromMatch != null) {
      final rawCand = toFromMatch.group(1);
      if (rawCand != null) {
        final cand = rawCand.replaceAll(RegExp(r'\s+(?:for|on|at|in)\s+.*$', caseSensitive: false), '').trim();
        if (!isInvalidOrHonorificOnly(cand)) {
          return _cleanPersonName(cand);
        }
      }
    }

    // 5. Residual method: strip amount, currency, note, and stop words
    var residual = text;
    if (amountText != null) {
      residual = residual.replaceFirst(amountText, ' ');
    }
    residual = residual.replaceAll(
      RegExp(r'(?:₹|rs\.?|inr|rupees?|rupaye?|rupay|roopaye?|roopay|रुपये|रुपए|रु|રૂપિયા|રૂ|\/-)', caseSensitive: false, unicode: true),
      ' ',
    );
    if (noteText != null) {
      residual = residual.replaceFirst(noteText, ' ');
    }

    // Remove common action and stop words
    residual = residual.replaceAll(
      RegExp(
        r'(?:^|[\s\p{P}])(?:mere\s+ko|mujhe|humko|hamne|humne|maine|humein|udhar|udhaari|diya|diye|de|baaki|baki|le|gaya|lena|hai|khata|likho|likh|do|gave|given|lent|due|borrowed|jama|aaya|aaye|mila|mile|received|receive|got|paid|payment|settle|settled|vasooli|wasuli|credit|credited|to|from|by|for|in|at|on|ka|ki|ke|ko|se|ne|pe|par|me|mein|online|cash|account|bank|transfer|kiya|bheja|sent|chukavya|moklya|malya|aavya|aapya|lidha|ઉધાર|આપ્યા|લીધા|બાકી|જમા|આવ્યા|મળ્યા|ટ્રાન્સફર|મોકલ્યા|ચૂકવ્યા|उधार|उधारी|दिया|दिए|बाकी|ले|गया|जमा|आया|आए|मिला|मिले|पेमेंट|वसूल|को|से|ने|है|था|थी|का|की|के|किया)(?=$|[\s\p{P}])',
        caseSensitive: false,
        unicode: true,
      ),
      ' ',
    );

    residual = residual.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (residual.isNotEmpty && !isInvalidOrHonorificOnly(residual)) {
      return _cleanPersonName(residual);
    }

    return null;
  }

  static String _cleanPersonName(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    // If Latin alphabet, title case each word
    if (RegExp(r'^[a-zA-Z\s]+$').hasMatch(trimmed)) {
      return trimmed.split(' ').map((word) {
        if (word.isEmpty) return '';
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      }).join(' ');
    }
    return trimmed;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/features/models/ui_models.dart';
import 'package:android_app/features/voice/voice_parser.dart';
import 'package:android_app/features/voice/customer_matcher.dart';

void main() {
  group('VoiceParser - Indic Numerals & Digit Normalization', () {
    test('normalizes Devanagari numerals to ASCII digits', () {
      expect(VoiceParser.normalizeDigits('०१२३४५६७८९'), '0123456789');
      expect(VoiceParser.normalizeDigits('रमेश ५० रुपये'), 'रमेश 50 रुपये');
      expect(VoiceParser.normalizeDigits('१५०० जमा'), '1500 जमा');
    });

    test('normalizes Gujarati numerals to ASCII digits', () {
      expect(VoiceParser.normalizeDigits('૦૧૨૩૪૫૬૭૮૯'), '0123456789');
      expect(VoiceParser.normalizeDigits('વિક્રમ ૫૦૦૦ આપ્યા'), 'વિક્રમ 5000 આપ્યા');
      expect(VoiceParser.normalizeDigits('૨૫૦ જમા'), '250 જમા');
    });

    test('strips inner commas from numeric values', () {
      expect(VoiceParser.normalizeDigits('1,000'), '1000');
      expect(VoiceParser.normalizeDigits('10,000'), '10000');
      expect(VoiceParser.normalizeDigits('1,50,000'), '150000');
      expect(VoiceParser.normalizeDigits('१,०००'), '1000');
      expect(VoiceParser.normalizeDigits('૧,૦૦૦'), '1000');
      expect(VoiceParser.normalizeDigits('५,००,०००'), '500000');
    });
  });

  group('VoiceParser - Debit (GAVE / Udhar) Transactions', () {
    test('parses debit transactions with person, amount, and note', () {
      final r1 = VoiceParser.parse('Ramesh 2 chai 40 rupaye baaki');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 4000);
      expect(r1.amountRupees, 40.0);
      expect(r1.personName, 'Ramesh');
      expect(r1.note, '2 chai');
      expect(r1.confidence, greaterThanOrEqualTo(0.9));

      final r2 = VoiceParser.parse('Ramesh ko 50 rupaye udhar diya');
      expect(r2.type, EntryType.gave);
      expect(r2.amountPaise, 5000);
      expect(r2.personName, 'Ramesh');
      expect(r2.note, isNull);

      final r3 = VoiceParser.parse('Sonu 3 cup chai 60 diya');
      expect(r3.type, EntryType.gave);
      expect(r3.amountPaise, 6000);
      expect(r3.personName, 'Sonu');
      expect(r3.note, '3 cup chai');

      final r4 = VoiceParser.parse('Chai sutta 60 rupaye Sharma ji baaki');
      expect(r4.type, EntryType.gave);
      expect(r4.amountPaise, 6000);
      expect(r4.personName, 'Sharma Ji');
      expect(r4.note?.toLowerCase(), 'chai sutta');

      final r5 = VoiceParser.parse('Pappu 5 chai 100 rs udhar');
      expect(r5.type, EntryType.gave);
      expect(r5.amountPaise, 10000);
      expect(r5.personName, 'Pappu');
      expect(r5.note, '5 chai');
    });

    test('parses English debit formats', () {
      final res = VoiceParser.parse('Gave 100 to Amit for samosa');
      expect(res.type, EntryType.gave);
      expect(res.amountPaise, 10000);
      expect(res.personName, 'Amit');
      expect(res.note, 'samosa');
    });

    test('parses Hindi Devanagari debit statements', () {
      final r1 = VoiceParser.parse('रमेश को 50 रुपये उधार दिए');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 5000);
      expect(r1.personName, 'रमेश');
    });

    test('parses Gujarati debit statements with aapya', () {
      final r1 = VoiceParser.parse('જીગ્નેશ પટેલ ૫૦૦ આપ્યા');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 50000);
      expect(r1.personName, 'જીગ્નેશ પટેલ');
    });
  });

  group('VoiceParser - Credit (RECEIVED / Jama) Transactions', () {
    test('parses credit transactions with person, amount, and source cues', () {
      final r1 = VoiceParser.parse('Suresh se 200 jama mila');
      expect(r1.type, EntryType.received);
      expect(r1.amountPaise, 20000);
      expect(r1.personName, 'Suresh');
      expect(r1.note, isNull);

      final r2 = VoiceParser.parse('Vikram payment 500 online aaya');
      expect(r2.type, EntryType.received);
      expect(r2.amountPaise, 50000);
      expect(r2.personName, 'Vikram');
      expect(r2.note, 'online');

      final r2b = VoiceParser.parse('Vikram Mehta ne mere ko 5000 rupees diye');
      expect(r2b.type, EntryType.received);
      expect(r2b.amountPaise, 500000);
      expect(r2b.personName, 'Vikram Mehta');

      final r3 = VoiceParser.parse('Got 500 from Rajesh');
      expect(r3.type, EntryType.received);
      expect(r3.amountPaise, 50000);
      expect(r3.personName, 'Rajesh');

      final r4 = VoiceParser.parse('Mahesh 1500 received');
      expect(r4.type, EntryType.received);
      expect(r4.amountPaise, 150000);
      expect(r4.personName, 'Mahesh');

      final r5 = VoiceParser.parse('Paanch sau rupaye jama Deepak');
      expect(r5.type, EntryType.received);
      expect(r5.amountPaise, 50000);
      expect(r5.personName, 'Deepak');
    });

    test('parses Hindi Devanagari credit statements', () {
      final r1 = VoiceParser.parse('सुरेश 100 जमा');
      expect(r1.type, EntryType.received);
      expect(r1.amountPaise, 10000);
      expect(r1.personName, 'सुरेश');

      final r2 = VoiceParser.parse('मुकेश डेढ़ सौ रुपये जमा');
      expect(r2.type, EntryType.received);
      expect(r2.amountPaise, 15000);
      expect(r2.personName, 'मुकेश');
    });

    test('parses Gujarati credit statements with lidha / jama', () {
      final r1 = VoiceParser.parse('વિક્રમ પાસેથી ૫૦૦ લીધા');
      expect(r1.type, EntryType.received);
      expect(r1.amountPaise, 50000);
      expect(r1.personName, 'વિક્રમ');
    });
  });

  group('VoiceParser - Spoken Indian Multipliers & Compound Specials', () {
    test('handles compound specials (dedh sau, dhai sau, hazaar, etc.)', () {
      final r1 = VoiceParser.parse('Mukesh ko dedh sau rupaye udhar');
      expect(r1.amountPaise, 15000);
      expect(r1.type, EntryType.gave);
      expect(r1.personName, 'Mukesh');

      final r2 = VoiceParser.parse('Dhai sau jama by Rahul');
      expect(r2.amountPaise, 25000);
      expect(r2.type, EntryType.received);
      expect(r2.personName, 'Rahul');

      final r3 = VoiceParser.parse('Pawan do hazaar rupaye diya');
      expect(r3.amountPaise, 200000);
      expect(r3.type, EntryType.gave);
      expect(r3.personName, 'Pawan');

      final r4 = VoiceParser.parse('Sawa hazaar jama by Amit');
      expect(r4.amountPaise, 125000);
      expect(r4.type, EntryType.received);
      expect(r4.personName, 'Amit');
    });

    test('handles Devanagari and Gujarati compound specials', () {
      final r1 = VoiceParser.parse('रमेश को ढाई हज़ार रुपये दिए');
      expect(r1.amountPaise, 250000);
      expect(r1.personName, 'रमेश');

      final r2 = VoiceParser.parse('મુકેશ દોઢ સો રૂપિયા જમા');
      expect(r2.amountPaise, 15000);
      expect(r2.type, EntryType.received);
      expect(r2.personName, 'મુકેશ');
    });
  });

  group('VoiceParser - Rejection of Honorific-Only Names', () {
    test('rejects isolated honorific words as customer names', () {
      expect(VoiceParser.isInvalidOrHonorificOnly('bhai'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('ji'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('uncle'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('bhaiya'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('bhaiya ji'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('seth'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('sir'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('kaka'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('भाई'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('जी'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('કાકા'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('ભાઈ'), isTrue);
    });

    test('rejects first-person pronouns as customer names', () {
      expect(VoiceParser.isInvalidOrHonorificOnly('mere'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('mujhe'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('humko'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('maine'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('mane'), isTrue);
      expect(VoiceParser.isInvalidOrHonorificOnly('મને'), isTrue);
    });

    test('accepts real customer names that contain honorifics as suffixes', () {
      expect(VoiceParser.isInvalidOrHonorificOnly('Sharma Ji'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Jignesh Bhai'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Ramesh Bhaiya'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Gupta Uncle'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Kaka Patel'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Rajesh'), isFalse);
      expect(VoiceParser.isInvalidOrHonorificOnly('Vikram Mehta'), isFalse);
    });

    test('does not assign honorific-only candidate to personName', () {
      final r1 = VoiceParser.parse('Bhai ko 100 udhar diya');
      expect(r1.amountPaise, 10000);
      expect(r1.personName, isNull);

      final r2 = VoiceParser.parse('Uncle 500 jama');
      expect(r2.amountPaise, 50000);
      expect(r2.personName, isNull);

      final r3 = VoiceParser.parse('Sharma ji 100 udhar');
      expect(r3.amountPaise, 10000);
      expect(r3.personName, 'Sharma Ji');
    });
  });

  group('CustomerMatcher - Multilingual Phonetic Matching', () {
    final customers = [
      const PersonItem(id: '1', name: 'Vikram Mehta', balancePaise: 0),
      const PersonItem(id: '2', name: 'Jignesh Patel', balancePaise: 0),
      const PersonItem(id: '3', name: 'Ramesh Kumar', balancePaise: 0),
      const PersonItem(id: '4', name: 'Suresh Sharma', balancePaise: 0),
    ];

    test('matches English customer names from Gujarati spoken transcript', () {
      final m1 = CustomerMatcher.match(
        transcript: 'વિક્રમ મહેતા ને ૫૦૦૦ આપ્યા',
        contacts: customers,
      );
      expect(m1.autoSelected?.name, 'Vikram Mehta');
      expect(m1.hasAutoSelected, isTrue);

      final m2 = CustomerMatcher.match(
        transcript: 'જીગ્નેશ પટેલ ૫૦૦ ઉધાર',
        contacts: customers,
      );
      expect(m2.autoSelected?.name, 'Jignesh Patel');
    });

    test('matches English customer names from Hindi spoken transcript', () {
      final m1 = CustomerMatcher.match(
        transcript: 'रमेश कुमार को 200 उधार',
        contacts: customers,
      );
      expect(m1.autoSelected?.name, 'Ramesh Kumar');

      final m2 = CustomerMatcher.match(
        transcript: 'सुरेश शर्मा 500 जमा',
        contacts: customers,
      );
      expect(m2.autoSelected?.name, 'Suresh Sharma');
    });

    test('matches Hinglish transcript with honorific suffix (Jigneshbhai -> Jignesh Patel)', () {
      final m1 = CustomerMatcher.match(
        transcript: 'Jigneshbhai ne 500 diye',
        candidateName: 'Jigneshbhai',
        contacts: customers,
      );
      expect(m1.autoSelected?.name, 'Jignesh Patel');
      expect(m1.candidates.first.score, greaterThanOrEqualTo(0.85));
    });

    test('does not auto-select if confidence is below 0.85', () {
      final m = CustomerMatcher.match(
        transcript: 'Unknown stranger 500 diya',
        candidateName: 'Unknown Stranger',
        contacts: customers,
      );
      expect(m.autoSelected, isNull);
      expect(m.hasAutoSelected, isFalse);
    });
  });

  group('VoiceParser - 3-Language Multi-Industry Tests', () {
    test('English Auto Garage & Flatmate statements', () {
      final r1 = VoiceParser.parse('Car service 4500 gave to Ramesh');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 450000);
      expect(r1.personName, 'Ramesh');
      expect(r1.note?.toLowerCase(), 'car service');

      final r2 = VoiceParser.parse('Room rent 8000 received from Suresh');
      expect(r2.type, EntryType.received);
      expect(r2.amountPaise, 800000);
      expect(r2.personName, 'Suresh');
      expect(r2.note?.toLowerCase(), 'room rent');
    });

    test('Hindi / Hinglish Auto Garage, Flatmate & Vendor statements', () {
      final r1 = VoiceParser.parse('Ramesh bhai ko car servicing ke liye 4500 diya');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 450000);
      expect(r1.personName, 'Ramesh Bhai');
      expect(r1.note?.toLowerCase(), 'car servicing');

      final r2 = VoiceParser.parse('Suresh se room rent ka 6000 mila');
      expect(r2.type, EntryType.received);
      expect(r2.amountPaise, 600000);
      expect(r2.personName, 'Suresh');
      expect(r2.note?.toLowerCase(), 'room rent');

      final r3 = VoiceParser.parse('Vendor payment 15000 bank transfer kiya');
      expect(r3.type, EntryType.gave);
      expect(r3.amountPaise, 1500000);
      expect(r3.note?.toLowerCase(), 'vendor payment');
    });

    test('Gujarati Auto Garage & Flatmate statements', () {
      final r1 = VoiceParser.parse('Ramesh bhai ne car servicing na 4500 aapya');
      expect(r1.type, EntryType.gave);
      expect(r1.amountPaise, 450000);
      expect(r1.personName, 'Ramesh Bhai');
      expect(r1.note?.toLowerCase(), 'car servicing');

      final r2 = VoiceParser.parse('Suresh bhai પાસેથી room rent na 7000 malya');
      expect(r2.type, EntryType.received);
      expect(r2.amountPaise, 700000);
      expect(r2.personName, 'Suresh Bhai');
      expect(r2.note?.toLowerCase(), 'room rent');
    });
  });
}

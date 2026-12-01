import '../../core/dates.dart';
import '../../core/money.dart';
import '../models/entry_model.dart';
import '../models/enums.dart';
import '../models/person_model.dart';
import '../models/profile_model.dart';
import 'overdue_service.dart';

class WhatsAppService {
  /// Normalizes a stored phone into wa.me digits.
  static String? normalizeWaPhone(String? phone, [String defaultCode = '91']) {
    if (phone == null) return null;
    final digits = phone.replaceAll(RegExp(r'[\s\-().]'), '').replaceAll(RegExp(r'^\+'), '');
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    if (digits.length == 10) return defaultCode + digits;
    if (digits.length == 11 && digits.startsWith('0')) {
      return defaultCode + digits.substring(1);
    }
    if (digits.length >= 11 && digits.length <= 15) return digits;
    return null;
  }

  /// Builds universal WhatsApp link.
  static String universalWaLink(String message, [String? waNumber]) {
    final encoded = Uri.encodeComponent(message);
    if (waNumber != null && waNumber.trim().isNotEmpty) {
      final normalized = normalizeWaPhone(waNumber) ?? waNumber.trim();
      return 'https://wa.me/$normalized?text=$encoded';
    }
    return 'https://api.whatsapp.com/send?text=$encoded';
  }

  static String _normalizeLang(String? languageCode) {
    final code = (languageCode ?? 'en').trim().toLowerCase();
    if (code == 'hi' || code == 'gu') return code;
    return 'en';
  }

  /// Generates a polite payment reminder message using FIFO overdue logic in [languageCode] ('en', 'hi', 'gu').
  ///
  /// Fixes the naive lifetime-sum bug by using exact chronological FIFO loan matching.
  static String reminderMessage({
    required PersonModel person,
    required List<EntryModel> entries,
    ProfileModel? profile,
    DateTime? referenceDate,
    String languageCode = 'en',
  }) {
    final lang = _normalizeLang(languageCode);
    final active = entries.where((e) => !e.isDeleted).toList();

    final gaveTotalPaise = active
        .where((e) => e.type == EntryType.gave)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final receivedTotalPaise = active
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final netBalancePaise = gaveTotalPaise - receivedTotalPaise;
    final overdueResult = OverdueService.calculateOverdue(active, referenceDate: referenceDate);

    String overdueNotice = '';
    if (overdueResult.isOverdue && overdueResult.oldestOverdueEntry?.dueDate != null) {
      final oldestDue = overdueResult.oldestOverdueEntry!.dueDate!;
      final days = overdueResult.daysOverdue;
      if (lang == 'hi') {
        overdueNotice = '⚠️ *समय सीमा समाप्त:* $oldestDue तक वादा था ($days दिन की देरी)';
      } else if (lang == 'gu') {
        overdueNotice = '⚠️ *બાકી મુદત:* $oldestDue સુધીની મુદત હતી ($days દિવસ મોડું)';
      } else {
        final dayLabel = days == 1 ? 'day' : 'days';
        overdueNotice = '⚠️ *Overdue:* Due on $oldestDue (Overdue by $days $dayLabel)';
      }
    }

    // Broken promise to pay takes highest priority notice
    if (person.promiseDate != null && Dates.isOverdue(person.promiseDate, referenceDate)) {
      if (lang == 'hi') {
        overdueNotice =
            '⚠️ *वादा याद दिलाना:* ${person.promiseDate} तक वादा था, कृपया हिसाब चुकता करें';
      } else if (lang == 'gu') {
        overdueNotice =
            '⚠️ *વાયદાની યાદ:* ${person.promiseDate} સુધીમાં હિસાબ કરવાનો વાયદો હતો, કૃપા કરીને ચૂકવો';
      } else {
        overdueNotice =
            '⚠️ *Promise Reminder:* Promised by ${person.promiseDate}, please clear the balance';
      }
    }

    final customerName = person.name.trim();
    final ownerName = (profile?.shopName?.trim().isNotEmpty ?? false)
        ? profile!.shopName!.trim()
        : profile?.upiName?.trim();
    final upiId = profile?.upiId?.trim();

    final sections = <String>[];

    // 1. Header
    final reminderTitle = lang == 'hi'
        ? 'लेजर रिमाइंडर'
        : (lang == 'gu' ? 'લેજર રિમાઇન્ડર' : 'Ledger Reminder');
    final header = (ownerName != null && ownerName.isNotEmpty)
        ? '📋 *$reminderTitle* · $ownerName'
        : '📋 *$reminderTitle*';
    sections.add(header);

    // 2. Salutation
    if (lang == 'hi') {
      sections.add('नमस्ते *$customerName* जी,\nआपके खाते का ताज़ा हिसाब:');
    } else if (lang == 'gu') {
      sections.add('નમસ્તે *$customerName* જી,\nતમારા ખાતાનો તાજો હિસાબ:');
    } else {
      sections.add('Hello *$customerName*,\nHere is your latest ledger summary:');
    }

    // 3. Balance & Totals
    final balanceLines = lang == 'hi'
        ? [
            '💰 *कुल बकाया:* *${Money.formatInr(netBalancePaise)}*',
            '📊 कुल उधार: ${Money.formatInr(gaveTotalPaise)} | कुल जमा: ${Money.formatInr(receivedTotalPaise)}',
          ]
        : (lang == 'gu'
            ? [
                '💰 *કુલ બાકી:* *${Money.formatInr(netBalancePaise)}*',
                '📊 કુલ ઉધાર: ${Money.formatInr(gaveTotalPaise)} | કુલ જમા: ${Money.formatInr(receivedTotalPaise)}',
              ]
            : [
                '💰 *Balance Due:* *${Money.formatInr(netBalancePaise)}*',
                '📊 Total Given: ${Money.formatInr(gaveTotalPaise)} | Total Received: ${Money.formatInr(receivedTotalPaise)}',
              ]);
    if (overdueNotice.isNotEmpty) {
      balanceLines.add(overdueNotice);
    }
    sections.add(balanceLines.join('\n'));

    // 4. Online payment details
    if (upiId != null && upiId.isNotEmpty && netBalancePaise > 0) {
      final upiLines = lang == 'hi'
          ? [
              '💳 *ऑनलाइन भुगतान के लिए:*',
              'UPI ID: *$upiId*',
              if (ownerName != null && ownerName.isNotEmpty) 'नाम: $ownerName',
              '_(Google Pay, PhonePe, Paytm या किसी भी UPI ऐप से भुगतान करें)_',
            ]
          : (lang == 'gu'
              ? [
                  '💳 *ઓનલાઇન પેમેન્ટ માટે:*',
                  'UPI ID: *$upiId*',
                  if (ownerName != null && ownerName.isNotEmpty) 'નામ: $ownerName',
                  '_(Google Pay, PhonePe, Paytm કે કોઈપણ UPI એપથી પેમેન્ટ કરો)_',
                ]
              : [
                  '💳 *Pay via UPI:*',
                  'UPI ID: *$upiId*',
                  if (ownerName != null && ownerName.isNotEmpty) 'Name: $ownerName',
                  '_(Pay using Google Pay, PhonePe, Paytm, or any UPI app)_',
                ]);
      sections.add(upiLines.join('\n'));
    }

    // 5. Professional closing
    final closingLines = lang == 'hi'
        ? [
            'कृपया बकाया राशि का भुगतान समय पर करें और खाता अपडेट रखें।',
            'धन्यवाद!',
          ]
        : (lang == 'gu'
            ? [
                'કૃપા કરીને બાકી રકમ સમયસર ચૂકવો અને ખાતું અપડેટ રાખો.',
                'આભાર!',
              ]
            : [
                'Please settle the pending amount on time.',
                'Thank you!',
              ]);
    if (ownerName != null && ownerName.isNotEmpty) {
      closingLines.add('— *$ownerName*');
    }
    sections.add(closingLines.join('\n'));

    return sections.join('\n\n');
  }

  /// Builds a human-readable ledger statement message with transaction history in [languageCode].
  static String statementMessage({
    required PersonModel person,
    required List<EntryModel> entries,
    ProfileModel? profile,
    int? limit,
    int? openingBalancePaise,
    DateTime? referenceDate,
    String languageCode = 'en',
  }) {
    final lang = _normalizeLang(languageCode);
    final active = entries.where((e) => !e.isDeleted).toList();

    final gaveTotalPaise = active
        .where((e) => e.type == EntryType.gave)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final receivedTotalPaise = active
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final netBalancePaise = gaveTotalPaise - receivedTotalPaise;

    final customerName = person.name.trim();
    final ownerName = (profile?.shopName?.trim().isNotEmpty ?? false)
        ? profile!.shopName!.trim()
        : profile?.upiName?.trim();
    final upiId = profile?.upiId?.trim();

    final entriesToShow = (limit != null && limit > 0 && limit < active.length)
        ? active.sublist(0, limit)
        : active;

    String statusLabel;
    if (lang == 'hi') {
      statusLabel = netBalancePaise > 0
          ? 'बाकी उधार (लेना बाकी)'
          : (netBalancePaise < 0 ? 'एडवांस जमा' : 'चुकता');
    } else if (lang == 'gu') {
      statusLabel = netBalancePaise > 0
          ? 'બાકી ઉધાર (લેવાના બાકી)'
          : (netBalancePaise < 0 ? 'એડવાન્સ જમા' : 'ચૂકતે');
    } else {
      statusLabel = netBalancePaise > 0
          ? 'Balance Due'
          : (netBalancePaise < 0 ? 'Advance Credit' : 'Settled');
    }

    final todayIst = Dates.todayIst(referenceDate);
    const separator = '━━━━━━━━━━━━━━━━━━━━';

    final lines = <String>[
      lang == 'hi'
          ? '📒 *खाता विवरण: $customerName*'
          : (lang == 'gu'
              ? '📒 *ખાતાની વિગત: $customerName*'
              : '📒 *Ledger Statement: $customerName*'),
      lang == 'hi'
          ? 'दिनांक: $todayIst'
          : (lang == 'gu' ? 'તારીખ: $todayIst' : 'Date: $todayIst'),
    ];

    if (ownerName != null && ownerName.isNotEmpty) {
      lines.add(lang == 'hi'
          ? 'दुकान / खाता: $ownerName'
          : (lang == 'gu' ? 'દુકાન / ખાતું: $ownerName' : 'Account: $ownerName'));
    }

    lines.add(separator);
    lines.add(lang == 'hi'
        ? '💰 *कुल शेष:* *${Money.formatInr(netBalancePaise.abs())}* ($statusLabel)'
        : (lang == 'gu'
            ? '💰 *ચોખ્ખું બેલેન્સ:* *${Money.formatInr(netBalancePaise.abs())}* ($statusLabel)'
            : '💰 *Net Balance:* *${Money.formatInr(netBalancePaise.abs())}* ($statusLabel)'));
    lines.add(lang == 'hi'
        ? '📊 कुल उधार: ${Money.formatInr(gaveTotalPaise)} | कुल जमा: ${Money.formatInr(receivedTotalPaise)}'
        : (lang == 'gu'
            ? '📊 કુલ ઉધાર: ${Money.formatInr(gaveTotalPaise)} | કુલ જમા: ${Money.formatInr(receivedTotalPaise)}'
            : '📊 Total Given: ${Money.formatInr(gaveTotalPaise)} | Total Received: ${Money.formatInr(receivedTotalPaise)}'));

    if (openingBalancePaise != null) {
      lines.add(lang == 'hi'
          ? 'प्रारंभिक शेष: ${Money.formatInr(openingBalancePaise)}'
          : (lang == 'gu'
              ? 'શરૂઆતનું બેલેન્સ: ${Money.formatInr(openingBalancePaise)}'
              : 'Opening Balance: ${Money.formatInr(openingBalancePaise)}'));
    }

    lines.add(separator);
    lines.add(lang == 'hi'
        ? '📋 *पिछले लेनदेन:*'
        : (lang == 'gu' ? '📋 *પાછલા વ્યવહારો:*' : '📋 *Transaction History:*'));

    if (entriesToShow.isEmpty) {
      lines.add(lang == 'hi'
          ? '(कोई लेनदेन दर्ज नहीं है)'
          : (lang == 'gu' ? '(કોઈ વ્યવહાર નોંધાયેલ નથી)' : '(No transactions recorded)'));
    } else {
      for (final entry in entriesToShow) {
        final typeStr = lang == 'hi'
            ? (entry.type == EntryType.gave ? 'उधार' : 'जमा')
            : (lang == 'gu'
                ? (entry.type == EntryType.gave ? 'ઉધાર' : 'જમા')
                : (entry.type == EntryType.gave ? 'Given' : 'Received'));
        final noteStr = entry.note != null && entry.note!.isNotEmpty ? ' - ${entry.note}' : '';
        final dueStr = entry.dueDate != null && entry.dueDate!.isNotEmpty ? ' [Due: ${entry.dueDate}]' : '';
        final dateStr = Dates.formatDate(Dates.nowIst(entry.createdAt));
        lines.add('• $dateStr: $typeStr ${Money.formatInr(entry.amountPaise)}$noteStr$dueStr');
      }
    }

    if (limit != null && limit > 0 && active.length > limit) {
      final remaining = active.length - limit;
      lines.add(lang == 'hi'
          ? '... और $remaining पिछले लेनदेन'
          : (lang == 'gu'
              ? '... અને $remaining પાછલા વ્યવહારો'
              : '... and $remaining earlier transactions'));
    }

    lines.add(separator);

    if (upiId != null && upiId.isNotEmpty) {
      final nameSuffix = (ownerName != null && ownerName.isNotEmpty) ? ' ($ownerName)' : '';
      lines.add('💳 *UPI ID:* $upiId$nameSuffix');
    }

    lines.add(lang == 'hi'
        ? '_Ledger ऐप से साझा किया गया_'
        : (lang == 'gu' ? '_Ledger એપ દ્વારા શેર કરેલ_' : '_Shared via Ledger_'));

    return lines.join('\n');
  }

  /// Builds follow-up reminder message for home queue items in [languageCode] ('en', 'hi', 'gu').
  static String buildFollowUpMessage({
    required String customerName,
    required int balancePaise,
    required FollowUpUrgency urgency,
    String? promiseDate,
    ProfileModel? profile,
    String languageCode = 'en',
  }) {
    final lang = _normalizeLang(languageCode);
    final name = customerName.trim();
    final ownerName = (profile?.shopName?.trim().isNotEmpty ?? false)
        ? profile!.shopName!.trim()
        : profile?.upiName?.trim();
    final upiId = profile?.upiId?.trim();

    final lines = <String>[];
    final reminderTitle = lang == 'hi'
        ? 'लेजर रिमाइंडर'
        : (lang == 'gu' ? 'લેજર રિમાઇન્ડર' : 'Ledger Reminder');
    final header = (ownerName != null && ownerName.isNotEmpty)
        ? '📋 *$reminderTitle* · $ownerName'
        : '📋 *$reminderTitle*';
    lines.add(header);

    switch (urgency) {
      case FollowUpUrgency.brokenPromise:
        if (lang == 'hi') {
          final dateText = promiseDate != null ? ' $promiseDate तक' : '';
          lines.add('नमस्ते *$name* जी,\nआपने$dateText हिसाब करने का वादा किया था।');
        } else if (lang == 'gu') {
          final dateText = promiseDate != null ? ' $promiseDate સુધીમાં' : '';
          lines.add('નમસ્તે *$name* જી,\nતમે$dateText હિસાબ કરવાનો વાયદો કર્યો હતો.');
        } else {
          final dateText = promiseDate != null ? ' by $promiseDate' : '';
          lines.add('Hello *$name*,\nYou had promised to settle the balance$dateText.');
        }
        break;
      case FollowUpUrgency.overdue:
        if (lang == 'hi') {
          lines.add('नमस्ते *$name* जी,\nआपका पिछला बकाया समय सीमा से अधिक हो गया है।');
        } else if (lang == 'gu') {
          lines.add('નમસ્તે *$name* જી,\nતમારું પાછલું બાકી ઉધાર મુદત વીતી ગયું છે.');
        } else {
          lines.add('Hello *$name*,\nYour previous balance is now overdue.');
        }
        break;
      case FollowUpUrgency.dueToday:
        if (lang == 'hi') {
          lines.add('नमस्ते *$name* जी,\nआपका बकाया हिसाब आज देय है।');
        } else if (lang == 'gu') {
          lines.add('નમસ્તે *$name* જી,\nતમારો બાકી હિસાબ આજે ચૂકવવાનો છે.');
        } else {
          lines.add('Hello *$name*,\nYour balance is due today.');
        }
        break;
      case FollowUpUrgency.dueSoon:
        if (lang == 'hi') {
          lines.add('नमस्ते *$name* जी,\nआपके खाते की ताज़ा स्थिति:');
        } else if (lang == 'gu') {
          lines.add('નમસ્તે *$name* જી,\nતમારા ખાતાની તાજી વિગત:');
        } else {
          lines.add('Hello *$name*,\nHere is your current account balance:');
        }
        break;
    }

    if (lang == 'hi') {
      lines.add('💰 *कुल बकाया:* *${Money.formatInr(balancePaise)}*');
    } else if (lang == 'gu') {
      lines.add('💰 *કુલ બાકી:* *${Money.formatInr(balancePaise)}*');
    } else {
      lines.add('💰 *Total Due:* *${Money.formatInr(balancePaise)}*');
    }

    if (upiId != null && upiId.isNotEmpty && balancePaise > 0) {
      final nameSuffix = (ownerName != null && ownerName.isNotEmpty) ? ' ($ownerName)' : '';
      if (lang == 'hi') {
        lines.add('💳 *UPI से भेजें:* $upiId$nameSuffix');
      } else if (lang == 'gu') {
        lines.add('💳 *UPI થી મોકલો:* $upiId$nameSuffix');
      } else {
        lines.add('💳 *Pay via UPI:* $upiId$nameSuffix');
      }
    }

    if (lang == 'hi') {
      lines.add('कृपया समय पर भुगतान करके खाता अपडेट रखें।\nधन्यवाद!');
    } else if (lang == 'gu') {
      lines.add('કૃપા કરીને સમયસર ચૂકવણી કરીને ખાતું અપડેટ રાખો.\nઆભાર!');
    } else {
      lines.add('Please settle the balance on time.\nThank you!');
    }
    return lines.join('\n\n');
  }
}

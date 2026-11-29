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

  /// Generates a respectful Hinglish payment reminder message using FIFO overdue logic.
  ///
  /// Fixes the naive lifetime-sum bug by using exact chronological FIFO loan matching.
  static String reminderMessage({
    required PersonModel person,
    required List<EntryModel> entries,
    ProfileModel? profile,
    DateTime? referenceDate,
  }) {
    final active = entries.where((e) => !e.isDeleted).toList();

    final gaveTotalPaise = active
        .where((e) => e.type == EntryType.gave)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final receivedTotalPaise = active
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final netBalancePaise = gaveTotalPaise - receivedTotalPaise;

    // FIFO overdue calculation eliminates the naive sum(overdueGave) > sum(received) bug
    final overdueResult = OverdueService.calculateOverdue(
      active,
      referenceDate: referenceDate,
    );

    String overdueNotice = '';
    if (overdueResult.isOverdue && overdueResult.oldestOverdueEntry?.dueDate != null) {
      final oldestDue = overdueResult.oldestOverdueEntry!.dueDate!;
      final days = overdueResult.daysOverdue;
      final dayLabel = days == 1 ? 'day' : 'days';
      overdueNotice = '⚠️ *Overdue:* $oldestDue tak wada tha (Overdue by $days $dayLabel)';
    }

    // Broken promise to pay takes highest priority notice
    if (person.promiseDate != null && Dates.isOverdue(person.promiseDate, referenceDate)) {
      overdueNotice =
          '⚠️ *Wada Yaad Dihani:* ${person.promiseDate} tak wada tha, kripya hisab clear karein';
    }

    final customerName = person.name.trim();
    final ownerName = (profile?.shopName?.trim().isNotEmpty ?? false)
        ? profile!.shopName!.trim()
        : profile?.upiName?.trim();
    final upiId = profile?.upiId?.trim();

    final sections = <String>[];

    // 1. Header
    final header = (ownerName != null && ownerName.isNotEmpty)
        ? '📋 *Khata Reminder* · $ownerName'
        : '📋 *Khata Reminder*';
    sections.add(header);

    // 2. Salutation
    sections.add('Namaste *$customerName* ji,\nAapke khate ka taaza hisab:');

    // 3. Balance & Totals
    final balanceLines = [
      '💰 *Baaki Udhar:* *${Money.formatInr(netBalancePaise)}*',
      '📊 Kul Udhar: ${Money.formatInr(gaveTotalPaise)} | Kul Jama: ${Money.formatInr(receivedTotalPaise)}',
    ];
    if (overdueNotice.isNotEmpty) {
      balanceLines.add(overdueNotice);
    }
    sections.add(balanceLines.join('\n'));

    // 4. Online payment details
    if (upiId != null && upiId.isNotEmpty && netBalancePaise > 0) {
      final upiLines = [
        '💳 *Online Payment ke liye:*',
        'UPI ID: *$upiId*',
      ];
      if (ownerName != null && ownerName.isNotEmpty) {
        upiLines.add('Naam: $ownerName');
      }
      upiLines.add(
        '_(Google Pay, PhonePe, Paytm ya kisi bhi UPI app se pay kar sakte hain)_',
      );
      sections.add(upiLines.join('\n'));
    }

    // 5. Professional closing
    final closingLines = [
      'Kripya baaki rashi ka bhugtan samay par karein aur khata update rakhein.',
      'Kisi bhi sawal ke liye sampark karein.',
      'Dhanyawad!',
    ];
    if (ownerName != null && ownerName.isNotEmpty) {
      closingLines.add('— *$ownerName*');
    }
    sections.add(closingLines.join('\n'));

    return sections.join('\n\n');
  }

  /// Builds a human-readable ledger statement message with transaction history.
  static String statementMessage({
    required PersonModel person,
    required List<EntryModel> entries,
    ProfileModel? profile,
    int? limit,
    int? openingBalancePaise,
    DateTime? referenceDate,
  }) {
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

    String statusHinglish = 'Chukte (Settled)';
    if (netBalancePaise > 0) {
      statusHinglish = 'Baaki Udhar (Lene baaki)';
    } else if (netBalancePaise < 0) {
      statusHinglish = 'Advance Deposit (Jama rashi)';
    }

    final todayIst = Dates.todayIst(referenceDate);
    const separator = '━━━━━━━━━━━━━━━━━━━━';

    final lines = <String>[
      '📒 *Khata Statement: $customerName*',
      'Tarikh: $todayIst',
    ];

    if (ownerName != null && ownerName.isNotEmpty) {
      lines.add('Dukan / Malik: $ownerName');
    }

    lines.add(separator);
    lines.add('💰 *Net Balance:* *${Money.formatInr(netBalancePaise.abs())}* ($statusHinglish)');
    lines.add('📊 Kul Udhar: ${Money.formatInr(gaveTotalPaise)} | Kul Jama: ${Money.formatInr(receivedTotalPaise)}');

    if (openingBalancePaise != null) {
      lines.add('Opening Balance: ${Money.formatInr(openingBalancePaise)} (Pichhla Baaki)');
    }

    lines.add(separator);
    lines.add('📋 *Pichhle Vyavahar (Transaction History):*');

    if (entriesToShow.isEmpty) {
      lines.add('(Koi vyavahar darj nahi hai)');
    } else {
      for (final entry in entriesToShow) {
        final typeStr = entry.type == EntryType.gave ? 'Udhar' : 'Jama';
        final noteStr = entry.note != null && entry.note!.isNotEmpty ? ' - ${entry.note}' : '';
        final dueStr = entry.dueDate != null && entry.dueDate!.isNotEmpty ? ' [Due: ${entry.dueDate}]' : '';
        final dateStr = Dates.formatDate(Dates.nowIst(entry.createdAt));
        lines.add('• $dateStr: $typeStr ${Money.formatInr(entry.amountPaise)}$noteStr$dueStr');
      }
    }

    if (limit != null && limit > 0 && active.length > limit) {
      lines.add('... aur ${active.length - limit} pichhle vyavahar');
    }

    lines.add(separator);

    if (upiId != null && upiId.isNotEmpty) {
      final nameSuffix = (ownerName != null && ownerName.isNotEmpty) ? ' ($ownerName)' : '';
      lines.add('💳 *UPI ID:* $upiId$nameSuffix');
    }

    lines.add('_Shared via Chai Ledger_');

    return lines.join('\n');
  }

  /// Builds follow-up reminder message for home queue items.
  static String buildFollowUpMessage({
    required String customerName,
    required int balancePaise,
    required FollowUpUrgency urgency,
    String? promiseDate,
    ProfileModel? profile,
  }) {
    final name = customerName.trim();
    final ownerName = (profile?.shopName?.trim().isNotEmpty ?? false)
        ? profile!.shopName!.trim()
        : profile?.upiName?.trim();
    final upiId = profile?.upiId?.trim();

    final lines = <String>[];
    final header = (ownerName != null && ownerName.isNotEmpty)
        ? '📋 *Khata Reminder* · $ownerName'
        : '📋 *Khata Reminder*';
    lines.add(header);

    switch (urgency) {
      case FollowUpUrgency.brokenPromise:
        final dateText = promiseDate != null ? ' $promiseDate tak' : '';
        lines.add('Namaste *$name* ji,\nAapne$dateText hisab karne ka wada kiya tha.');
        break;
      case FollowUpUrgency.overdue:
        lines.add('Namaste *$name* ji,\nAapka pichhla udhar overdue ho chuka hai.');
        break;
      case FollowUpUrgency.dueToday:
        lines.add('Namaste *$name* ji,\nAapka udhar hisab aaj due hai.');
        break;
      case FollowUpUrgency.dueSoon:
        lines.add('Namaste *$name* ji,\nAapke hisab ki taaza sthiti:');
        break;
    }

    lines.add('💰 *Kul Baaki:* *${Money.formatInr(balancePaise)}*');

    if (upiId != null && upiId.isNotEmpty && balancePaise > 0) {
      final nameSuffix = (ownerName != null && ownerName.isNotEmpty) ? ' ($ownerName)' : '';
      lines.add('💳 *UPI se bhejein:* $upiId$nameSuffix');
    }

    lines.add('Kripya samay par bhugtan karke khata update rakhein.\nDhanyawad!');
    return lines.join('\n\n');
  }
}

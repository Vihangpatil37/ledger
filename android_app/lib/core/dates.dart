/// Strict calendar and IST date utilities.
///
/// IST is UTC+05:30. All date math and comparisons for ledger entries,
/// overdue loans, and promises must be evaluated in IST.
class Dates {
  static const Duration istOffset = Duration(hours: 5, minutes: 30);
  static final RegExp _dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Returns current DateTime in Indian Standard Time (UTC+05:30).
  static DateTime nowIst([DateTime? referenceDate]) {
    final utc = (referenceDate ?? DateTime.now()).toUtc();
    return utc.add(istOffset);
  }

  /// Returns today's date in IST formatted as YYYY-MM-DD.
  static String todayIst([DateTime? referenceDate]) {
    return formatDate(nowIst(referenceDate));
  }

  /// Formats a DateTime object as YYYY-MM-DD.
  static String formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Validates that a string is a real calendar date in YYYY-MM-DD format (no leap day or month overflow).
  static bool isValidDateString(String dateStr) {
    final trimmed = dateStr.trim();
    if (!_dateRegex.hasMatch(trimmed)) return false;

    final parts = trimmed.split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.any((p) => p == null)) return false;

    final year = parts[0]!;
    final month = parts[1]!;
    final day = parts[2]!;

    if (month < 1 || month > 12) return false;
    if (day < 1 || day > 31) return false;

    // Strict round-trip validation using DateTime.utc
    final parsed = DateTime.utc(year, month, day);
    return parsed.year == year && parsed.month == month && parsed.day == day;
  }

  /// Parses YYYY-MM-DD into a UTC DateTime representing the start of the day.
  /// Throws [FormatException] if invalid.
  static DateTime parseDate(String dateStr) {
    if (!isValidDateString(dateStr)) {
      throw FormatException('Invalid calendar date string (expected YYYY-MM-DD): $dateStr');
    }
    final parts = dateStr.trim().split('-').map(int.parse).toList();
    return DateTime.utc(parts[0], parts[1], parts[2]);
  }

  /// Tries to parse YYYY-MM-DD into a UTC DateTime.
  /// Returns `null` if invalid.
  static DateTime? tryParseDate(String? dateStr) {
    if (dateStr == null || !isValidDateString(dateStr)) return null;
    try {
      return parseDate(dateStr);
    } catch (_) {
      return null;
    }
  }

  /// Returns true if [dueDateStr] is strictly in the past relative to today in IST.
  static bool isOverdue(String? dueDateStr, [DateTime? referenceDate]) {
    if (dueDateStr == null || dueDateStr.isEmpty) return false;
    final today = todayIst(referenceDate);
    return dueDateStr.compareTo(today) < 0;
  }

  /// Difference in days between [dateStr] and reference today in IST.
  /// Positive -> future, negative -> past, 0 -> today.
  static int daysDiffFromToday(String dateStr, [DateTime? referenceDate]) {
    final target = parseDate(dateStr);
    final today = parseDate(todayIst(referenceDate));
    return target.difference(today).inDays;
  }

  /// Quick promise preset: today + 2 days
  static String promisePlus2Days([DateTime? ref]) {
    final d = nowIst(ref).add(const Duration(days: 2));
    return formatDate(d);
  }

  /// Quick promise preset: today + 3 days
  static String promisePlus3Days([DateTime? ref]) {
    final d = nowIst(ref).add(const Duration(days: 3));
    return formatDate(d);
  }

  /// Quick promise preset: upcoming Friday
  static String promiseThisFriday([DateTime? ref]) {
    final current = nowIst(ref);
    final weekday = current.weekday; // 1 = Monday, 5 = Friday, 7 = Sunday
    int daysUntilFriday;
    if (weekday < 5) {
      daysUntilFriday = 5 - weekday;
    } else {
      // If Friday, Saturday, or Sunday, advance to next Friday
      daysUntilFriday = (12 - weekday) % 7;
      if (daysUntilFriday == 0) daysUntilFriday = 7;
    }
    return formatDate(current.add(Duration(days: daysUntilFriday)));
  }

  /// Quick promise preset: today + 1 week (7 days)
  static String promisePlus1Week([DateTime? ref]) {
    final d = nowIst(ref).add(const Duration(days: 7));
    return formatDate(d);
  }

  /// Range preset: 1st of current IST month
  static String startOfCurrentMonth([DateTime? ref]) {
    final current = nowIst(ref);
    return '${current.year.toString().padLeft(4, '0')}-${current.month.toString().padLeft(2, '0')}-01';
  }

  /// Range preset: today - 30 days
  static String thirtyDaysAgo([DateTime? ref]) {
    final current = nowIst(ref);
    return formatDate(current.subtract(const Duration(days: 30)));
  }

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  /// Formats a YYYY-MM-DD string into a human-friendly label (e.g. "Today", "Yesterday", or "1 Dec 2026").
  static String formatDisplayDate(String? dateStr, [DateTime? ref]) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    final parsed = tryParseDate(dateStr);
    if (parsed == null) return dateStr;

    final today = parseDate(todayIst(ref));
    final diff = parsed.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == -1) return 'Yesterday';
    if (diff == 1) return 'Tomorrow';

    return '${parsed.day} ${_months[parsed.month - 1]} ${parsed.year}';
  }

  /// Formats today's IST date for the dashboard header (e.g. "Tue, 1 Dec 2026").
  static String formatTodayHeader([DateTime? ref]) {
    final current = nowIst(ref);
    final weekday = _weekdays[current.weekday - 1];
    final month = _months[current.month - 1];
    return '$weekday, ${current.day} $month ${current.year}';
  }
}

import '../../core/money.dart';
import '../../domain/models/enums.dart' show PaymentMode;

export '../../domain/models/enums.dart' show PaymentMode;

enum EntryType { gave, received }

class BookItem {
  final String id;
  final String name;

  const BookItem({
    required this.id,
    required this.name,
  });
}

enum ReliabilityTier { excellent, moderate, risky, newContact }

class ReliabilityScore {
  final int score;
  final ReliabilityTier tier;
  final String label;
  final int onTimeRate;
  final int avgRepayDays;
  final int totalSettledCount;
  final int brokenPromisesCount;

  const ReliabilityScore({
    required this.score,
    required this.tier,
    required this.label,
    required this.onTimeRate,
    required this.avgRepayDays,
    required this.totalSettledCount,
    required this.brokenPromisesCount,
  });

  static const ReliabilityScore defaultNew = ReliabilityScore(
    score: 100,
    tier: ReliabilityTier.newContact,
    label: 'New',
    onTimeRate: 100,
    avgRepayDays: 0,
    totalSettledCount: 0,
    brokenPromisesCount: 0,
  );
}

class PersonItem {
  final String id;
  final String bookId;
  final String name;
  final String? phone;
  final int balancePaise; // positive = they owe you (Udhar), negative = you owe them (Jama)
  final bool isOverdue;
  final ReliabilityScore reliability;
  final String? lastRemindedAt;
  final String? promiseDate;
  final String? promiseNote;

  const PersonItem({
    required this.id,
    this.bookId = 'default',
    required this.name,
    this.phone,
    required this.balancePaise,
    this.isOverdue = false,
    this.reliability = ReliabilityScore.defaultNew,
    this.lastRemindedAt,
    this.promiseDate,
    this.promiseNote,
  });

  String get formattedBalance => Money.formatInr(balancePaise);
  bool get isSettled => balancePaise == 0;
  bool get isDebtor => balancePaise > 0;
  bool get isCreditor => balancePaise < 0;

  PersonItem copyWith({
    String? id,
    String? bookId,
    String? name,
    String? phone,
    int? balancePaise,
    bool? isOverdue,
    ReliabilityScore? reliability,
    String? lastRemindedAt,
    String? promiseDate,
    String? promiseNote,
  }) {
    return PersonItem(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      balancePaise: balancePaise ?? this.balancePaise,
      isOverdue: isOverdue ?? this.isOverdue,
      reliability: reliability ?? this.reliability,
      lastRemindedAt: lastRemindedAt ?? this.lastRemindedAt,
      promiseDate: promiseDate ?? this.promiseDate,
      promiseNote: promiseNote ?? this.promiseNote,
    );
  }
}

class EntryItem {
  final String id;
  final String personId;
  final String personName;
  final EntryType type;
  final int amountPaise;
  final PaymentMode? paymentMode;
  final String? note;
  final String? dueDate;
  final String createdAt;
  final String? editedAt;
  final int runningBalancePaise;

  const EntryItem({
    required this.id,
    required this.personId,
    this.personName = '',
    required this.type,
    required this.amountPaise,
    this.paymentMode,
    this.note,
    this.dueDate,
    required this.createdAt,
    this.editedAt,
    this.runningBalancePaise = 0,
  });

  String get formattedAmount => Money.formatInr(amountPaise);
  String get formattedRunningBalance => Money.formatInr(runningBalancePaise);
}

enum FollowUpUrgency {
  brokenPromise,
  overdue,
  dueToday,
  dueSoon,
}

class FollowUpQueueItem {
  final String personId;
  final String name;
  final String? phone;
  final int balancePaise;
  final FollowUpUrgency urgency;
  final String urgencyLabel;
  final int urgencyDays;
  final String? promiseDate;
  final String? promiseNote;
  final String? lastRemindedAt;
  final ReliabilityScore reliability;
  final String? waHref;

  const FollowUpQueueItem({
    required this.personId,
    required this.name,
    this.phone,
    required this.balancePaise,
    required this.urgency,
    required this.urgencyLabel,
    required this.urgencyDays,
    this.promiseDate,
    this.promiseNote,
    this.lastRemindedAt,
    this.reliability = ReliabilityScore.defaultNew,
    this.waHref,
  });

  String get formattedBalance => Money.formatInr(balancePaise);
}

class HomeSummaryData {
  final int youllGetPaise;
  final int youllGivePaise;
  final int netBalancePaise;
  final int debtorsCount;
  final int creditorsCount;
  final int settledCount;
  final int overdueCount;
  final List<PersonItem> rows;
  final List<EntryItem> recentEntries;
  final List<FollowUpQueueItem> followUps;

  const HomeSummaryData({
    required this.youllGetPaise,
    required this.youllGivePaise,
    required this.netBalancePaise,
    required this.debtorsCount,
    required this.creditorsCount,
    required this.settledCount,
    required this.overdueCount,
    required this.rows,
    required this.recentEntries,
    required this.followUps,
  });

  String get formattedYoullGet => Money.formatInr(youllGetPaise);
  String get formattedYoullGive => Money.formatInr(youllGivePaise);
  String get formattedNetBalance => Money.formatInr(netBalancePaise);

  static const empty = HomeSummaryData(
    youllGetPaise: 0,
    youllGivePaise: 0,
    netBalancePaise: 0,
    debtorsCount: 0,
    creditorsCount: 0,
    settledCount: 0,
    overdueCount: 0,
    rows: [],
    recentEntries: [],
    followUps: [],
  );
}

enum TrashKind { person, entry }

class TrashItemData {
  final String id;
  final TrashKind kind;
  final String title;
  final String? subtitle;
  final int? amountPaise;
  final String deletedAt;
  final int daysRemaining;
  final String? personId;

  const TrashItemData({
    required this.id,
    required this.kind,
    required this.title,
    this.subtitle,
    this.amountPaise,
    required this.deletedAt,
    required this.daysRemaining,
    this.personId,
  });
}

class ProfileData {
  final String shopName;
  final String? upiId;
  final String? upiName;
  final String? byoGroqKey;
  final String language;
  final String themeMode;
  final String activeBookId;
  final bool blockScreenshots;
  final String? proxyBaseUrl;

  const ProfileData({
    this.shopName = 'Personal Khata',
    this.upiId,
    this.upiName,
    this.byoGroqKey,
    this.language = 'system',
    this.themeMode = 'system',
    this.activeBookId = 'default',
    this.blockScreenshots = false,
    this.proxyBaseUrl,
  });

  ProfileData copyWith({
    String? shopName,
    String? upiId,
    String? upiName,
    String? byoGroqKey,
    String? language,
    String? themeMode,
    String? activeBookId,
    bool? blockScreenshots,
    String? proxyBaseUrl,
    bool clearUpiId = false,
    bool clearUpiName = false,
    bool clearByoGroqKey = false,
    bool clearProxyBaseUrl = false,
  }) {
    return ProfileData(
      shopName: shopName ?? this.shopName,
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      upiName: clearUpiName ? null : (upiName ?? this.upiName),
      byoGroqKey: clearByoGroqKey ? null : (byoGroqKey ?? this.byoGroqKey),
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      activeBookId: activeBookId ?? this.activeBookId,
      blockScreenshots: blockScreenshots ?? this.blockScreenshots,
      proxyBaseUrl: clearProxyBaseUrl ? null : (proxyBaseUrl ?? this.proxyBaseUrl),
    );
  }
}

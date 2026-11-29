import '../../core/dates.dart';
import 'enums.dart';

class PromiseModel {
  final String id;
  final String personId;
  final String promiseDate;
  final String? note;
  final PromiseStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  const PromiseModel({
    required this.id,
    required this.personId,
    required this.promiseDate,
    this.note,
    required this.status,
    required this.createdAt,
    this.resolvedAt,
  });

  bool get isPending => status == PromiseStatus.pending;
  bool get isKept => status == PromiseStatus.kept;
  bool get isBroken => status == PromiseStatus.broken;
  bool get isRescheduled => status == PromiseStatus.rescheduled;

  PromiseModel copyWith({
    String? id,
    String? personId,
    String? promiseDate,
    String? note,
    bool clearNote = false,
    PromiseStatus? status,
    DateTime? createdAt,
    DateTime? resolvedAt,
    bool clearResolvedAt = false,
  }) {
    return PromiseModel(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      promiseDate: promiseDate ?? this.promiseDate,
      note: clearNote ? null : (note ?? this.note),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: clearResolvedAt ? null : (resolvedAt ?? this.resolvedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'personId': personId,
      'promiseDate': promiseDate,
      'note': note,
      'status': status.value,
      'createdAt': createdAt.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  factory PromiseModel.fromJson(Map<String, dynamic> json) {
    String pDate = json['promiseDate'] as String;
    if (pDate.contains('T')) {
      pDate = Dates.formatDate(DateTime.tryParse(pDate) ?? DateTime.now());
    }

    return PromiseModel(
      id: json['id'] as String,
      personId: json['personId'] as String,
      promiseDate: pDate,
      note: json['note'] as String?,
      status: PromiseStatus.fromString(json['status'] as String? ?? 'PENDING'),
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.tryParse(json['resolvedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PromiseModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'PromiseModel(id: $id, personId: $personId, date: $promiseDate, status: ${status.value})';
}

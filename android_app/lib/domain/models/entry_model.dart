import '../../core/dates.dart';
import 'enums.dart';

class EntryModel {
  final String id;
  final String personId;
  final EntryType type;
  final int amountPaise;
  final PaymentMode? paymentMode;
  final String? note;
  final String? dueDate;
  final DateTime? editedAt;
  final DateTime? deletedAt;
  final String? deletedBatch;
  final DateTime createdAt;

  const EntryModel({
    required this.id,
    required this.personId,
    required this.type,
    required this.amountPaise,
    this.paymentMode,
    this.note,
    this.dueDate,
    this.editedAt,
    this.deletedAt,
    this.deletedBatch,
    required this.createdAt,
  });

  bool get isDeleted => deletedAt != null;

  EntryModel copyWith({
    String? id,
    String? personId,
    EntryType? type,
    int? amountPaise,
    PaymentMode? paymentMode,
    bool clearPaymentMode = false,
    String? note,
    bool clearNote = false,
    String? dueDate,
    bool clearDueDate = false,
    DateTime? editedAt,
    bool clearEditedAt = false,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    String? deletedBatch,
    bool clearDeletedBatch = false,
    DateTime? createdAt,
  }) {
    return EntryModel(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      paymentMode: clearPaymentMode ? null : (paymentMode ?? this.paymentMode),
      note: clearNote ? null : (note ?? this.note),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      editedAt: clearEditedAt ? null : (editedAt ?? this.editedAt),
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      deletedBatch: clearDeletedBatch ? null : (deletedBatch ?? this.deletedBatch),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'personId': personId,
      'type': type.value,
      'amountPaise': amountPaise,
      'paymentMode': paymentMode?.value,
      'note': note,
      'dueDate': dueDate,
      'editedAt': editedAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBatch': deletedBatch,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory EntryModel.fromJson(Map<String, dynamic> json) {
    // Support both amountPaise and web v2 amountCents migration
    final int amount = (json['amountPaise'] as num?)?.toInt() ??
        (json['amountCents'] as num?)?.toInt() ??
        0;

    String? due = json['dueDate'] as String?;
    if (due != null && due.contains('T')) {
      due = Dates.formatDate(DateTime.tryParse(due) ?? DateTime.now());
    }

    return EntryModel(
      id: json['id'] as String,
      personId: json['personId'] as String,
      type: EntryType.fromString(json['type'] as String),
      amountPaise: amount,
      paymentMode: PaymentMode.tryFromString(json['paymentMode'] as String?),
      note: json['note'] as String?,
      dueDate: due,
      editedAt: json['editedAt'] != null
          ? DateTime.tryParse(json['editedAt'] as String)
          : null,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
      deletedBatch: json['deletedBatch'] as String?,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is EntryModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'EntryModel(id: $id, type: ${type.value}, amountPaise: $amountPaise, dueDate: $dueDate)';
}

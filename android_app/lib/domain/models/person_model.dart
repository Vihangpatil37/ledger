import '../../core/dates.dart';

class PersonModel {
  final String id;
  final String bookId;
  final String name;
  final String? phone;
  final String? promiseDate;
  final String? promiseNote;
  final DateTime? lastRemindedAt;
  final DateTime? deletedAt;
  final String? deletedBatch;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PersonModel({
    required this.id,
    this.bookId = 'default',
    required this.name,
    this.phone,
    this.promiseDate,
    this.promiseNote,
    this.lastRemindedAt,
    this.deletedAt,
    this.deletedBatch,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDeleted => deletedAt != null;

  PersonModel copyWith({
    String? id,
    String? bookId,
    String? name,
    String? phone,
    bool clearPhone = false,
    String? promiseDate,
    bool clearPromiseDate = false,
    String? promiseNote,
    bool clearPromiseNote = false,
    DateTime? lastRemindedAt,
    bool clearLastRemindedAt = false,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    String? deletedBatch,
    bool clearDeletedBatch = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PersonModel(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      name: name ?? this.name,
      phone: clearPhone ? null : (phone ?? this.phone),
      promiseDate: clearPromiseDate ? null : (promiseDate ?? this.promiseDate),
      promiseNote: clearPromiseNote ? null : (promiseNote ?? this.promiseNote),
      lastRemindedAt: clearLastRemindedAt ? null : (lastRemindedAt ?? this.lastRemindedAt),
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      deletedBatch: clearDeletedBatch ? null : (deletedBatch ?? this.deletedBatch),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookId': bookId,
      'name': name,
      'phone': phone,
      'promiseDate': promiseDate,
      'promiseNote': promiseNote,
      'lastRemindedAt': lastRemindedAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBatch': deletedBatch,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PersonModel.fromJson(Map<String, dynamic> json) {
    return PersonModel(
      id: json['id'] as String,
      bookId: (json['bookId'] as String?)?.trim().isNotEmpty == true
          ? (json['bookId'] as String).trim()
          : 'default',
      name: json['name'] as String,
      phone: json['phone'] as String?,
      promiseDate: json['promiseDate'] != null ? Dates.formatDate(DateTime.tryParse(json['promiseDate'] as String) ?? DateTime.now()) : null,
      promiseNote: json['promiseNote'] as String?,
      lastRemindedAt: json['lastRemindedAt'] != null
          ? DateTime.tryParse(json['lastRemindedAt'] as String)
          : null,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
      deletedBatch: json['deletedBatch'] as String?,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? (DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PersonModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'PersonModel(id: $id, name: $name, phone: $phone)';
}

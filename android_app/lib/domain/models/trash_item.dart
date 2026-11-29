import 'enums.dart';

class TrashItem {
  final String id;
  final TrashItemType type;
  final String name;
  final String? details;
  final int? amountPaise;
  final DateTime deletedAt;
  final int daysLeft;
  final String? personId;

  const TrashItem({
    required this.id,
    required this.type,
    required this.name,
    this.details,
    this.amountPaise,
    required this.deletedAt,
    required this.daysLeft,
    this.personId,
  });

  bool get isPerson => type == TrashItemType.person;
  bool get isEntry => type == TrashItemType.entry;

  @override
  String toString() =>
      'TrashItem(id: $id, type: ${type.value}, name: $name, daysLeft: $daysLeft)';
}

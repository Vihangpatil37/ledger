import 'package:uuid/uuid.dart';

/// UUID generator wrapper for Chai Ledger entities.
class Ids {
  static const Uuid _uuid = Uuid();

  /// Generates a new random UUID v4 string.
  static String newId() => _uuid.v4();
}

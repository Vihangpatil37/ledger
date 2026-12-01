import 'package:flutter_contacts/flutter_contacts.dart';

/// Data extracted from a picked device contact.
class PickedContact {
  final String name;
  final List<String> phones;

  const PickedContact({
    required this.name,
    required this.phones,
  });
}

/// Outcome of a contact picker request.
enum ContactPickerStatus {
  picked,
  cancelled,
  permissionDenied,
}

/// Result returned by [ContactPickerService.pickContact].
class ContactPickerResult {
  final ContactPickerStatus status;
  final PickedContact? contact;

  const ContactPickerResult.picked(PickedContact this.contact)
      : status = ContactPickerStatus.picked;

  const ContactPickerResult.cancelled()
      : status = ContactPickerStatus.cancelled,
        contact = null;

  const ContactPickerResult.permissionDenied()
      : status = ContactPickerStatus.permissionDenied,
        contact = null;
}

/// Service for requesting read-only contacts permission and picking a contact
/// via the native OS contact picker.
class ContactPickerService {
  Future<ContactPickerResult> pickContact() async {
    final permission =
        await FlutterContacts.permissions.request(PermissionType.read);
    if (permission != PermissionStatus.granted &&
        permission != PermissionStatus.limited) {
      return const ContactPickerResult.permissionDenied();
    }

    final contact = await FlutterContacts.native.showPicker(
      properties: {ContactProperty.name, ContactProperty.phone},
    );
    if (contact == null) {
      return const ContactPickerResult.cancelled();
    }

    final displayName = (contact.displayName ?? '').trim();
    final structuredName =
        '${contact.name?.first ?? ''} ${contact.name?.last ?? ''}'.trim();
    final name = displayName.isNotEmpty ? displayName : structuredName;

    final phones = contact.phones
        .map((p) => p.number.trim())
        .where((n) => n.isNotEmpty)
        .toList();

    return ContactPickerResult.picked(
      PickedContact(name: name, phones: phones),
    );
  }
}

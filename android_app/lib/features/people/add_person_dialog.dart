import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/phone.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Dialog for adding or editing a person/contact.
class AddPersonDialog extends ConsumerStatefulWidget {
  final PersonItem? personToEdit;

  const AddPersonDialog({super.key, this.personToEdit});

  static Future<void> show(BuildContext context, {PersonItem? personToEdit}) {
    return showDialog(
      context: context,
      builder: (context) => AddPersonDialog(personToEdit: personToEdit),
    );
  }

  @override
  ConsumerState<AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends ConsumerState<AddPersonDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.personToEdit?.name ?? '');
    _phoneController = TextEditingController(text: widget.personToEdit?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty) {
      return;
    }

    if (phone.isNotEmpty && !PhoneUtils.isValidIndianPhone(phone)) {
      setState(() {
        _phoneError = l10n.form_phoneInvalid;
      });
      return;
    }

    if (widget.personToEdit != null) {
      ref.read(peopleProvider.notifier).updatePerson(
        widget.personToEdit!.id,
        name,
        phone.isEmpty ? null : phone,
      );
    } else {
      ref.read(peopleProvider.notifier).addPerson(
        name,
        phone.isEmpty ? null : phone,
      );
    }

    Navigator.pop(context);
  }

  void _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.form_deletePerson),
        content: Text(l10n.form_deletePersonWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(l10n.form_deletePerson),
          ),
        ],
      ),
    );

    if (confirmed == true && widget.personToEdit != null) {
      ref.read(peopleProvider.notifier).deletePerson(widget.personToEdit!.id);
      if (mounted) {
        Navigator.pop(context); // close dialog
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.personToEdit != null;

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        isEditing ? l10n.person_editPerson : l10n.form_addContactTitle,
        style: TextStyle(color: colors.ink, fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? '' : l10n.form_addContactSubtitle,
                style: TextStyle(color: colors.ink.withAlpha(160), fontSize: 13),
              ),
              if (!isEditing) const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                style: TextStyle(color: colors.ink),
                decoration: InputDecoration(
                  labelText: l10n.form_fullName,
                  hintText: l10n.form_fullNamePlaceholder,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: TextStyle(color: colors.ink),
                decoration: InputDecoration(
                  labelText: l10n.form_phone,
                  hintText: l10n.form_phonePlaceholder,
                  helperText: l10n.form_phoneHelp,
                  errorText: _phoneError,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                onChanged: (_) {
                  if (_phoneError != null) {
                    setState(() => _phoneError = null);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (isEditing)
          TextButton(
            onPressed: _delete,
            style: TextButton.styleFrom(foregroundColor: colors.debit),
            child: Text(l10n.form_deletePerson),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.common_cancel),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.ink,
            foregroundColor: colors.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(isEditing ? l10n.form_savePerson : l10n.form_createPerson),
        ),
      ],
    );
  }
}

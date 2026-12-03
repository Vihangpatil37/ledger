import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';

/// Modal for recording or updating a customer's Promise to Pay date and note.
class PromiseModal extends ConsumerStatefulWidget {
  final String personId;

  const PromiseModal({super.key, required this.personId});

  static Future<void> show(BuildContext context, {required String personId}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: PromiseModal(personId: personId),
      ),
    );
  }

  @override
  ConsumerState<PromiseModal> createState() => _PromiseModalState();
}

class _PromiseModalState extends ConsumerState<PromiseModal> {
  String? _selectedDate;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final person = ref.read(peopleProvider).firstWhere(
      (p) => p.id == widget.personId,
    );
    _selectedDate = person.promiseDate ?? Dates.promisePlus2Days();
    _noteController = TextEditingController(text: person.promiseNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate != null ? (DateTime.tryParse(_selectedDate!) ?? now) : now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = Dates.formatDate(picked);
      });
    }
  }

  void _save() {
    if (_selectedDate == null) return;
    ref.read(peopleProvider.notifier).setPromise(
      widget.personId,
      _selectedDate!,
      _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );
    Navigator.pop(context);
  }

  void _clear() {
    ref.read(peopleProvider.notifier).clearPromise(widget.personId);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;

    final preset2d = Dates.promisePlus2Days();
    final preset3d = Dates.promisePlus3Days();
    final presetFriday = Dates.promiseThisFriday();
    final preset1w = Dates.promisePlus1Week();

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.rule,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.promise_title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.promise_subtitle,
            style: TextStyle(fontSize: 13, color: colors.ink.withAlpha(150)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Preset Chips
          Text(
            'Quick Presets',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colors.ink),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PresetButton(
                label: '+2 Days ($preset2d)',
                date: preset2d,
                isSelected: _selectedDate == preset2d,
                onTap: () => setState(() => _selectedDate = preset2d),
                colors: colors,
              ),
              _PresetButton(
                label: '+3 Days ($preset3d)',
                date: preset3d,
                isSelected: _selectedDate == preset3d,
                onTap: () => setState(() => _selectedDate = preset3d),
                colors: colors,
              ),
              _PresetButton(
                label: 'Friday ($presetFriday)',
                date: presetFriday,
                isSelected: _selectedDate == presetFriday,
                onTap: () => setState(() => _selectedDate = presetFriday),
                colors: colors,
              ),
              _PresetButton(
                label: '+1 Week ($preset1w)',
                date: preset1w,
                isSelected: _selectedDate == preset1w,
                onTap: () => setState(() => _selectedDate = preset1w),
                colors: colors,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Custom Date Picker
          InkWell(
            onTap: _pickCustomDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: colors.rule),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_outlined, size: 20, color: colors.focus),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedDate != null ? 'Promise: $_selectedDate' : 'Select custom date',
                      style: TextStyle(
                        color: colors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Note Field
          TextField(
            controller: _noteController,
            style: TextStyle(color: colors.ink),
            decoration: InputDecoration(
              labelText: l10n.promise_noteLabel,
              hintText: 'e.g. Promised after salary deposit',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _clear,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.debit,
                    side: BorderSide(color: colors.debit),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(l10n.promise_clear),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.ink,
                    foregroundColor: colors.paper,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(l10n.promise_save),
                ),
              ),
            ],
          ),
        ],
        ),
        ),
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  final String label;
  final String date;
  final bool isSelected;
  final VoidCallback onTap;
  final KhataColors colors;

  const _PresetButton({
    required this.label,
    required this.date,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.focusLight : colors.paper,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? colors.focus : colors.rule),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? colors.focus : colors.ink,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

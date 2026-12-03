import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/amount_calculator.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Modal bottom sheet for creating or editing a transaction entry.
class EntryFormSheet extends ConsumerStatefulWidget {
  final String? initialPersonId;
  final EntryItem? entryToEdit;

  const EntryFormSheet({
    super.key,
    this.initialPersonId,
    this.entryToEdit,
  });

  static Future<void> show(
    BuildContext context, {
    String? personId,
    EntryItem? entryToEdit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: EntryFormSheet(
          initialPersonId: personId,
          entryToEdit: entryToEdit,
        ),
      ),
    );
  }

  @override
  ConsumerState<EntryFormSheet> createState() => _EntryFormSheetState();
}

class _EntryFormSheetState extends ConsumerState<EntryFormSheet> {
  late EntryType _type;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  String? _selectedPersonId;
  PaymentMode? _paymentMode;
  String? _dueDate;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.entryToEdit;
    _type = edit?.type ?? EntryType.gave;
    _selectedPersonId = edit?.personId ?? widget.initialPersonId;
    _paymentMode = edit?.paymentMode;
    _amountController = TextEditingController(
      text: edit != null ? Money.formatPaise(edit.amountPaise) : '',
    );
    _noteController = TextEditingController(text: edit?.note ?? '');
    _dueDate = edit?.dueDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _dueDate != null ? DateTime.tryParse(_dueDate!) ?? now : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      setState(() {
        _dueDate = Dates.formatDate(picked);
      });
    }
  }

  void _insertOperator(String op) {
    HapticFeedback.selectionClick();
    final text = _amountController.text;
    if (text.isEmpty) return;
    final last = text[text.length - 1];
    final nextText = '+-*/×÷−'.contains(last)
        ? '${text.substring(0, text.length - 1)}$op'
        : '$text$op';
    _amountController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    setState(() => _errorMessage = null);
  }

  void _applyCalculation() {
    final evaluated = AmountCalculator.evaluateToPaise(_amountController.text);
    if (evaluated == null) {
      setState(() => _errorMessage = 'Enter a valid calculation');
      return;
    }
    HapticFeedback.selectionClick();
    final formatted = Money.formatPaise(evaluated);
    _amountController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() => _errorMessage = null);
  }

  void _save() {
    final amountText = _amountController.text.trim();

    if (_selectedPersonId == null || _selectedPersonId!.isEmpty) {
      setState(() => _errorMessage = 'Please select a contact');
      return;
    }

    int? paise = AmountCalculator.evaluateToPaise(amountText);
    if (paise == null) {
      try {
        paise = Money.parsePaise(amountText);
      } catch (e) {
        setState(() => _errorMessage = e.toString().replaceFirst('FormatException: ', ''));
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final people = ref.read(peopleProvider);
    final person = people.firstWhere(
      (p) => p.id == _selectedPersonId,
      orElse: () => people.first,
    );

    try {
      HapticFeedback.mediumImpact();
      if (widget.entryToEdit != null) {
        ref.read(entriesProvider.notifier).editEntry(
          id: widget.entryToEdit!.id,
          type: _type,
          amountPaise: paise,
          paymentMode: _paymentMode,
          note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          dueDate: _dueDate,
        );
      } else {
        ref.read(entriesProvider.notifier).addEntry(
          personId: person.id,
          personName: person.name,
          type: _type,
          amountPaise: paise,
          paymentMode: _paymentMode,
          note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          dueDate: _dueDate,
        );
      }

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final people = ref.watch(peopleProvider);
    final isEditing = widget.entryToEdit != null;

    if (people.isNotEmpty &&
        (_selectedPersonId == null || !people.any((p) => p.id == _selectedPersonId))) {
      _selectedPersonId = people.first.id;
    }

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
              isEditing ? l10n.entry_editEntry : l10n.entry_saveEntry,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Person Selector (if not preselected or if creating new)
            if (widget.initialPersonId == null && people.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                value: _selectedPersonId,
                dropdownColor: colors.surface,
                style: TextStyle(color: colors.ink, fontSize: 16),
                decoration: InputDecoration(
                  labelText: l10n.voice_customer,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                items: people.map((p) {
                  return DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedPersonId = val),
              ),
              const SizedBox(height: 16),
            ],

            // Type Toggle: GAVE (Udhar) vs RECEIVED (Jama)
            Container(
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.rule),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = EntryType.gave),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == EntryType.gave ? colors.debit : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${l10n.entry_gave} (${l10n.entry_gaveHint})',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _type == EntryType.gave ? Colors.white : colors.debit,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = EntryType.received),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == EntryType.received ? colors.credit : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${l10n.entry_received} (${l10n.entry_receivedHint})',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _type == EntryType.received ? Colors.white : colors.credit,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Amount Input + Inline Calculator
            TextField(
              key: const Key('entry_amount_field'),
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _errorMessage = null),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFeatures: KhataTheme.tabularFigures,
                color: _type == EntryType.gave ? colors.debit : colors.credit,
              ),
              decoration: InputDecoration(
                labelText: l10n.entry_amount,
                prefixText: '₹ ',
                prefixStyle: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _type == EntryType.gave ? colors.debit : colors.credit,
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                hintText: '0.00',
              ),
            ),
            if (AmountCalculator.hasOperator(_amountController.text)) ...[
              const SizedBox(height: 6),
              Builder(builder: (context) {
                final previewPaise = AmountCalculator.evaluateToPaise(_amountController.text);
                return Row(
                  children: [
                    Icon(
                      Icons.calculate_outlined,
                      size: 16,
                      color: previewPaise != null ? colors.focus : colors.debit,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      previewPaise != null
                          ? '= ${Money.formatInr(previewPaise)}'
                          : 'Invalid expression',
                      key: const Key('entry_calc_preview'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: KhataTheme.tabularFigures,
                        color: previewPaise != null ? colors.focus : colors.debit,
                      ),
                    ),
                  ],
                );
              }),
            ],
            const SizedBox(height: 8),
            // Inline Calculator Operator Bar
            Row(
              children: [
                for (final op in ['+', '−', '×', '÷'])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: OutlinedButton(
                        key: Key('calc_op_$op'),
                        onPressed: () => _insertOperator(op),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: BorderSide(color: colors.rule),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          op,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colors.ink),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: FilledButton.tonal(
                    key: const Key('calc_op_equals'),
                    onPressed: _applyCalculation,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      backgroundColor: colors.focusLight,
                      foregroundColor: colors.focus,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text(
                      '=',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [100, 500, 1000, 2000].map((rupees) {
                final label = rupees >= 1000 ? '+₹${rupees ~/ 1000},000' : '+₹$rupees';
                return ActionChip(
                  label: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                      fontFeatures: KhataTheme.tabularFigures,
                    ),
                  ),
                  backgroundColor: colors.paper,
                  side: BorderSide(color: colors.rule),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    final currentPaise = AmountCalculator.evaluateToPaise(_amountController.text.trim()) ?? 0;
                    final nextPaise = (currentPaise + rupees * 100).clamp(0, Money.maxPaise);
                    final nextRupees = nextPaise / 100;
                    _amountController.text = nextPaise % 100 == 0
                        ? (nextPaise ~/ 100).toString()
                        : nextRupees.toStringAsFixed(2);
                    setState(() => _errorMessage = null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Payment Mode Tags (Optional: Cash / UPI / Bank)
            Wrap(
              spacing: 8,
              children: PaymentMode.values.map((mode) {
                final selected = _paymentMode == mode;
                return ChoiceChip(
                  key: Key('payment_mode_${mode.value}'),
                  label: Text(mode.label),
                  selected: selected,
                  selectedColor: colors.focusLight,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? colors.focus : colors.ink,
                  ),
                  side: BorderSide(color: selected ? colors.focus : colors.rule),
                  onSelected: (isSel) {
                    HapticFeedback.selectionClick();
                    setState(() => _paymentMode = isSel ? mode : null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Note Input
            TextField(
              controller: _noteController,
              style: TextStyle(color: colors.ink),
              decoration: InputDecoration(
                labelText: l10n.entry_note,
                hintText: l10n.entry_notePlaceholder,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),

            // Due Date Picker Button
            InkWell(
              onTap: _pickDueDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.rule),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 20, color: colors.focus),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _dueDate != null
                            ? '${l10n.person_dueOn}: $_dueDate'
                            : l10n.entry_dueDate,
                        style: TextStyle(
                          color: _dueDate != null ? colors.ink : colors.ink.withAlpha(150),
                          fontWeight: _dueDate != null ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (_dueDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => setState(() => _dueDate = null),
                      ),
                  ],
                ),
              ),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: colors.debit, fontSize: 13),
              ),
            ],

            const SizedBox(height: 20),

            // Save Button
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _type == EntryType.gave ? colors.debit : colors.credit,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _isSaving ? l10n.entry_saving : (isEditing ? l10n.entry_saveChanges : l10n.entry_saveEntry),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

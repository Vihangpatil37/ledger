import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/services/upi_service.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Modal for settling an outstanding balance (supports 100% full, 50% half, or custom amount, plus UPI QR code).
class SettleModal extends ConsumerStatefulWidget {
  final PersonItem person;

  const SettleModal({super.key, required this.person});

  static Future<void> show(BuildContext context, {required PersonItem person}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SettleModal(person: person),
      ),
    );
  }

  @override
  ConsumerState<SettleModal> createState() => _SettleModalState();
}

class _SettleModalState extends ConsumerState<SettleModal> {
  late SettleSplits _splits;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  bool _showQr = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _splits = Money.calculateSettleSplits(widget.person.balancePaise);
    _amountController = TextEditingController(text: _splits.fullAmount);
    _noteController = TextEditingController(text: 'Paid via Cash / UPI');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _selectSplit(String amount) {
    setState(() {
      _amountController.text = amount;
      _errorMessage = null;
    });
  }

  void _confirmSettle() {
    int paise;
    try {
      paise = Money.parsePaise(_amountController.text);
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('FormatException: ', ''));
      return;
    }

    // If person is debtor (balance > 0), they are paying you -> RECEIVED
    // If person is creditor (balance < 0), you are paying them -> GAVE
    final isDebtor = widget.person.balancePaise > 0;
    final entryType = isDebtor ? EntryType.received : EntryType.gave;

    HapticFeedback.mediumImpact();
    ref.read(entriesProvider.notifier).addEntry(
      personId: widget.person.id,
      personName: widget.person.name,
      type: entryType,
      amountPaise: paise,
      note: _noteController.text.trim().isEmpty ? 'Settlement' : _noteController.text.trim(),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(profileProvider);

    final currentAmount = _amountController.text.trim();
    final parsedPaise = Money.tryParsePaise(currentAmount);
    final upiUri = profile.upiId != null
        ? UpiService.buildUpiUri(
            pa: profile.upiId!,
            pn: profile.upiName ?? profile.shopName,
            amountPaise: parsedPaise,
            tn: 'Khata Settlement',
          )
        : null;
    final hasUpi = upiUri != null;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
              '${l10n.settle_title} ${widget.person.name}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Outstanding Balance: ${widget.person.formattedBalance}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: widget.person.balancePaise > 0 ? colors.debit : colors.credit,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Split Buttons (100% Full and 50% Half)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _selectSplit(_splits.fullAmount),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: currentAmount == _splits.fullAmount ? colors.focusLight : Colors.transparent,
                      side: BorderSide(
                        color: currentAmount == _splits.fullAmount ? colors.focus : colors.rule,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      '${l10n.settle_fullOption} (₹${_splits.fullAmount})',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: currentAmount == _splits.fullAmount ? colors.focus : colors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _selectSplit(_splits.halfAmount),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: currentAmount == _splits.halfAmount ? colors.focusLight : Colors.transparent,
                      side: BorderSide(
                        color: currentAmount == _splits.halfAmount ? colors.focus : colors.rule,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      '${l10n.settle_halfOption} (₹${_splits.halfAmount})',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: currentAmount == _splits.halfAmount ? colors.focus : colors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Custom Settlement Amount
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.ink),
              decoration: InputDecoration(
                labelText: l10n.settle_customAmount,
                prefixText: '₹ ',
                prefixStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.ink),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (_) => setState(() => _errorMessage = null),
            ),
            const SizedBox(height: 12),

            // Note / Payment Method
            TextField(
              controller: _noteController,
              style: TextStyle(color: colors.ink),
              decoration: InputDecoration(
                labelText: l10n.settle_note,
                hintText: l10n.settle_notePlaceholder,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),

            // QR Code Section
            if (hasUpi) ...[
              InkWell(
                onTap: () => setState(() => _showQr = !_showQr),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_2, color: colors.focus),
                      const SizedBox(width: 8),
                      Text(
                        _showQr ? l10n.settle_hideQr : l10n.settle_showQr,
                        style: TextStyle(
                          color: colors.focus,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showQr) ...[
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.rule),
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: upiUri,
                          version: QrVersions.auto,
                          size: 180.0,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Scan with GPay, PhonePe, Paytm, BHIM',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                        Text(
                          'UPI: ${profile.upiId}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.rule),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: colors.ink.withAlpha(150)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${l10n.settle_noOwnerUpi} ${l10n.settle_setUpiInSettings}',
                        style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(160)),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: colors.debit, fontSize: 13),
              ),
            ],

            const SizedBox(height: 20),

            // Confirm Button
            ElevatedButton(
              onPressed: _confirmSettle,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                l10n.settle_confirmBtn,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

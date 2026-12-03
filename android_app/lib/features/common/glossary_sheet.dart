import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// Bottom sheet explaining core ledger terms ("You'll get" vs "Advance (Jama)").
class GlossarySheet extends StatelessWidget {
  const GlossarySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const GlossarySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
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
              l10n.glossary_title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 16),
            _TermRow(
              color: colors.debit,
              bgColor: colors.debitLight,
              icon: Icons.arrow_upward,
              text: l10n.glossary_youllGet,
              inkColor: colors.ink,
            ),
            const SizedBox(height: 12),
            _TermRow(
              color: colors.credit,
              bgColor: colors.creditLight,
              icon: Icons.arrow_downward,
              text: l10n.glossary_advanceJama,
              inkColor: colors.ink,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                minimumSize: const Size(0, 48),
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TermRow extends StatelessWidget {
  final Color color;
  final Color bgColor;
  final IconData icon;
  final String text;
  final Color inkColor;

  const _TermRow({
    required this.color,
    required this.bgColor,
    required this.icon,
    required this.text,
    required this.inkColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: bgColor,
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: inkColor, height: 1.4),
          ),
        ),
      ],
    );
  }
}

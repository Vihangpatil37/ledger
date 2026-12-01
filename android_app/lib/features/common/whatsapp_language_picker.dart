import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// Prompts the user to pick a WhatsApp message language ('en', 'hi', 'gu').
/// Returns null if dismissed/cancelled.
Future<String?> showWhatsAppLanguagePicker(
  BuildContext context, {
  required String currentLanguageCode,
}) {
  final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
  final l10n = AppLocalizations.of(context)!;

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  l10n.whatsapp_chooseLanguage,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
              ),
              const Divider(height: 1),
              _LanguageOptionTile(
                tileKey: const Key('wa_lang_en'),
                label: 'English',
                code: 'en',
                isCurrent: currentLanguageCode == 'en',
                colors: colors,
                onTap: () => Navigator.pop(ctx, 'en'),
              ),
              _LanguageOptionTile(
                tileKey: const Key('wa_lang_hi'),
                label: 'हिन्दी (Hindi)',
                code: 'hi',
                isCurrent: currentLanguageCode == 'hi',
                colors: colors,
                onTap: () => Navigator.pop(ctx, 'hi'),
              ),
              _LanguageOptionTile(
                tileKey: const Key('wa_lang_gu'),
                label: 'ગુજરાતી (Gujarati)',
                code: 'gu',
                isCurrent: currentLanguageCode == 'gu',
                colors: colors,
                onTap: () => Navigator.pop(ctx, 'gu'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _LanguageOptionTile extends StatelessWidget {
  final Key tileKey;
  final String label;
  final String code;
  final bool isCurrent;
  final KhataColors colors;
  final VoidCallback onTap;

  const _LanguageOptionTile({
    required this.tileKey,
    required this.label,
    required this.code,
    required this.isCurrent,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: tileKey,
      leading: Icon(
        Icons.translate,
        color: isCurrent ? colors.whatsapp : colors.ink.withAlpha(150),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: colors.ink,
          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isCurrent
          ? Icon(Icons.check_circle, color: colors.whatsapp, size: 20)
          : Icon(Icons.chevron_right, color: colors.ink.withAlpha(120)),
      onTap: onTap,
    );
  }
}

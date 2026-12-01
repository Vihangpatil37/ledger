import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Screen displaying soft-deleted contacts and entries eligible for 30-day restoration or permanent purge.
class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  Future<void> _confirmPurge(BuildContext context, WidgetRef ref, TrashItemData item) async {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.trash_confirm_purge_title),
        content: Text(l10n.trash_confirm_purge_message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: colors.debit, foregroundColor: Colors.white),
            child: Text(l10n.trash_purge),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(trashProvider.notifier).purgeItem(item.id);
    }
  }

  Future<void> _confirmEmptyTrash(BuildContext context, WidgetRef ref) async {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.trash_confirm_empty_title),
        content: Text(l10n.trash_confirm_empty_message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: colors.debit, foregroundColor: Colors.white),
            child: Text(l10n.trash_emptyBtn),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(trashProvider.notifier).emptyTrash();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final trashItems = ref.watch(trashProvider);

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: Text(l10n.trash_title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: colors.paper,
        actions: [
          if (trashItems.isNotEmpty)
            TextButton.icon(
              onPressed: () => _confirmEmptyTrash(context, ref),
              icon: const Icon(Icons.delete_forever, size: 18),
              label: Text(l10n.trash_emptyBtn),
              style: TextButton.styleFrom(foregroundColor: colors.debit),
            ),
        ],
      ),
      body: trashItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline, size: 64, color: colors.ink.withAlpha(100)),
                  const SizedBox(height: 16),
                  Text(
                    l10n.trash_empty,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.ink.withAlpha(180),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.trash_subtitle,
                    style: TextStyle(fontSize: 13, color: colors.ink.withAlpha(140)),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: trashItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = trashItems[idx];
                final isPerson = item.kind == TrashKind.person;

                return Card(
                  elevation: 0,
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: colors.rule),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: colors.paper,
                          child: Icon(
                            isPerson ? Icons.person_outline : Icons.receipt_long_outlined,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: colors.ink,
                                ),
                              ),
                              if (item.subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle!,
                                  style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: colors.debitLight,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '${item.daysRemaining} ${l10n.trash_daysLeft}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: colors.debit,
                                      ),
                                    ),
                                  ),
                                  if (item.amountPaise != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      Money.formatInr(item.amountPaise!),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: colors.ink,
                                        fontFeatures: KhataTheme.tabularFigures,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () => ref.read(trashProvider.notifier).restoreItem(item.id),
                              icon: const Icon(Icons.restore, size: 16),
                              label: Text(l10n.trash_restore),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.focus,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_forever_outlined, size: 20),
                              color: colors.debit,
                              tooltip: l10n.trash_purge,
                              onPressed: () => _confirmPurge(context, ref, item),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

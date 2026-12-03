import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/dates.dart';
import '../../core/phone.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart' as domain_enums;
import '../../domain/models/profile_model.dart';
import '../../domain/services/whatsapp_service.dart';
import '../../l10n/app_localizations.dart';
import '../common/glossary_sheet.dart';
import '../common/whatsapp_language_picker.dart';
import '../entry/entry_form_sheet.dart';
import '../models/ui_models.dart';
import '../people/add_person_dialog.dart';
import '../person_detail/promise_modal.dart';
import '../providers.dart';
import 'book_switcher_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _launchWhatsApp(BuildContext context, WidgetRef ref, FollowUpQueueItem item) async {
    if (item.phone == null || item.phone!.isEmpty) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.error_noPhone ?? 'No phone number saved for contact')),
      );
      return;
    }

    final digits = PhoneUtils.toWaMeDigits(item.phone);
    if (digits == null) return;

    final selectedLang = await showWhatsAppLanguagePicker(
      context,
      currentLanguageCode: ref.read(localeProvider).languageCode,
    );
    if (selectedLang == null) return;

    final profileData = ref.read(profileProvider);
    final profileModel = ProfileModel(
      id: 'default',
      shopName: profileData.shopName,
      upiId: profileData.upiId,
      upiName: profileData.upiName,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    domain_enums.FollowUpUrgency domainUrgency;
    switch (item.urgency) {
      case FollowUpUrgency.brokenPromise:
        domainUrgency = domain_enums.FollowUpUrgency.brokenPromise;
        break;
      case FollowUpUrgency.overdue:
        domainUrgency = domain_enums.FollowUpUrgency.overdue;
        break;
      case FollowUpUrgency.dueToday:
        domainUrgency = domain_enums.FollowUpUrgency.dueToday;
        break;
      case FollowUpUrgency.dueSoon:
        domainUrgency = domain_enums.FollowUpUrgency.dueSoon;
        break;
    }

    final rawMsg = WhatsAppService.buildFollowUpMessage(
      customerName: item.name,
      balancePaise: item.balancePaise,
      urgency: domainUrgency,
      promiseDate: item.promiseDate,
      profile: profileModel,
      languageCode: selectedLang,
    );

    final msg = Uri.encodeComponent(rawMsg);
    final url = Uri.parse('https://wa.me/$digits?text=$msg');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      ref.read(peopleProvider.notifier).recordReminded(item.personId);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final summary = ref.watch(homeSummaryProvider);
    final profile = ref.watch(profileProvider);
    final books = ref.watch(booksProvider);
    final activeBook = books.where((b) => b.id == profile.activeBookId).firstOrNull ??
        (books.isNotEmpty ? books.first : const BookItem(id: 'default', name: 'Personal'));
    final todayHeader = Dates.formatTodayHeader();

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ledger',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: InkWell(
                    key: const Key('book_switcher_pill'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => BookSwitcherSheet.show(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: colors.focus.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.focus.withAlpha(70), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              activeBook.name,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colors.focus,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(Icons.arrow_drop_down, size: 16, color: colors.focus),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              profile.shopName.trim().isNotEmpty
                  ? '${profile.shopName.trim()} • $todayHeader'
                  : todayHeader,
              style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: colors.paper,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.nav_settings,
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(peopleProvider.notifier).loadFromDb();
          await ref.read(entriesProvider.notifier).loadFromDb();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Totals Card
              _TotalsCard(summary: summary, colors: colors, l10n: l10n),
              const SizedBox(height: 16),

              // 2. Quick Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('home_add_person_btn'),
                      onPressed: () => AddPersonDialog.show(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.surface,
                        foregroundColor: colors.ink,
                        elevation: 0,
                        side: BorderSide(color: colors.rule),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.person_add_outlined, size: 20),
                      label: Text(
                        l10n.nav_addPerson,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('home_add_entry_btn'),
                      onPressed: () => EntryFormSheet.show(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.ink,
                        foregroundColor: colors.paper,
                        elevation: 0,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      label: Text(
                        l10n.person_quickEntry.replaceFirst(RegExp(r'^\+\s*'), ''),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Overdue Counter Banner
              if (summary.overdueCount > 0) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.debitLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.debit.withAlpha(50)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: colors.debit, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${summary.overdueCount} overdue loan${summary.overdueCount > 1 ? 's' : ''} require immediate attention',
                          style: TextStyle(
                            color: colors.debit,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(homeFilterProvider.notifier).state = 'OVERDUE';
                          context.go('/people');
                        },
                        style: TextButton.styleFrom(foregroundColor: colors.debit),
                        child: const Text('View All', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 4. Follow-up Queue
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.queue_title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (summary.followUps.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: colors.debit,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${summary.followUps.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              if (summary.followUps.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.rule),
                  ),
                  child: Text(
                    l10n.queue_empty,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.ink.withAlpha(160), fontSize: 13),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: summary.followUps.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final item = summary.followUps[idx];
                    return _FollowUpCard(
                      item: item,
                      colors: colors,
                      l10n: l10n,
                      onRemind: () => _launchWhatsApp(context, ref, item),
                      onPromise: () => PromiseModal.show(context, personId: item.personId),
                    );
                  },
                ),

              const SizedBox(height: 24),

              // 5. Recent Transactions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.home_recentActivity,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/people'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.person_backToPeople),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (summary.recentEntries.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.rule),
                  ),
                  child: Text(
                    l10n.home_noRecentActivity,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.ink.withAlpha(160), fontSize: 13),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: summary.recentEntries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final entry = summary.recentEntries[idx];
                    return _RecentEntryCard(entry: entry, colors: colors);
                  },
                ),

              const SizedBox(height: 88),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final HomeSummaryData summary;
  final KhataColors colors;
  final AppLocalizations l10n;

  const _TotalsCard({
    required this.summary,
    required this.colors,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.rule),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.home_youllGet,
                        style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(160)),
                      ),
                      const SizedBox(height: 4),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: FittedBox(
                          key: ValueKey(summary.formattedYoullGet),
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            summary.formattedYoullGet,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colors.debit,
                              fontFeatures: KhataTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${summary.debtorsCount} contact${summary.debtorsCount == 1 ? '' : 's'}',
                        style: TextStyle(fontSize: 11, color: colors.ink.withAlpha(140)),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 50, color: colors.rule),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.home_youllGive,
                        style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(160)),
                      ),
                      const SizedBox(height: 4),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: FittedBox(
                          key: ValueKey(summary.formattedYoullGive),
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            summary.formattedYoullGive,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colors.credit,
                              fontFeatures: KhataTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${summary.creditorsCount} contact${summary.creditorsCount == 1 ? '' : 's'}',
                        style: TextStyle(fontSize: 11, color: colors.ink.withAlpha(140)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          l10n.home_netBalance,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        key: const Key('home_glossary_btn'),
                        icon: Icon(Icons.info_outline, size: 18, color: colors.ink.withAlpha(150)),
                        tooltip: l10n.glossary_infoTooltip,
                        onPressed: () => GlossarySheet.show(context),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    summary.formattedNetBalance,
                    key: ValueKey(summary.formattedNetBalance),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: summary.netBalancePaise >= 0 ? colors.debit : colors.credit,
                      fontFeatures: KhataTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  final FollowUpQueueItem item;
  final KhataColors colors;
  final AppLocalizations l10n;
  final VoidCallback onRemind;
  final VoidCallback onPromise;

  const _FollowUpCard({
    required this.item,
    required this.colors,
    required this.l10n,
    required this.onRemind,
    required this.onPromise,
  });

  @override
  Widget build(BuildContext context) {
    final isBroken = item.urgency == FollowUpUrgency.brokenPromise;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: isBroken ? colors.debit.withAlpha(80) : colors.rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => context.push('/people/${item.personId}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colors.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isBroken ? colors.debitLight : colors.warningLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isBroken ? l10n.queue_brokenPromise : l10n.due_overdue,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isBroken ? colors.debit : colors.warning,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.formattedBalance,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colors.debit,
                        fontFeatures: KhataTheme.tabularFigures,
                      ),
                    ),
                  ),
                  if (item.promiseDate != null)
                    Text(
                      'Promised: ${Dates.formatDisplayDate(item.promiseDate)}',
                      style: TextStyle(fontSize: 11, color: colors.ink.withAlpha(140)),
                    ),
                ],
              ),
              if (item.promiseNote != null && item.promiseNote!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.promiseNote!,
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: colors.ink.withAlpha(150),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: onPromise,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.focus,
                      side: BorderSide(color: colors.focus),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: const Size(0, 40),
                    ),
                    icon: const Icon(Icons.event, size: 16),
                    label: Text(l10n.queue_setPromise, style: const TextStyle(fontSize: 12)),
                  ),
                  ElevatedButton.icon(
                    onPressed: onRemind,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.whatsapp,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: const Size(0, 40),
                    ),
                    icon: const Icon(Icons.chat, size: 16),
                    label: Text(l10n.queue_remindWhatsApp, style: const TextStyle(fontSize: 12)),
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

class _RecentEntryCard extends StatelessWidget {
  final EntryItem entry;
  final KhataColors colors;

  const _RecentEntryCard({required this.entry, required this.colors});

  @override
  Widget build(BuildContext context) {
    final isGave = entry.type == EntryType.gave;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () => context.push('/people/${entry.personId}'),
        leading: CircleAvatar(
          backgroundColor: isGave ? colors.debitLight : colors.creditLight,
          child: Icon(
            isGave ? Icons.arrow_upward : Icons.arrow_downward,
            color: isGave ? colors.debit : colors.credit,
            size: 20,
          ),
        ),
        title: Text(
          entry.personName,
          style: TextStyle(fontWeight: FontWeight.bold, color: colors.ink),
        ),
        subtitle: Text(
          '${Dates.formatDisplayDate(entry.createdAt)}'
          '${entry.paymentMode != null ? ' · ${entry.paymentMode!.label}' : ''}'
          '${entry.note != null && entry.note!.isNotEmpty ? ' · ${entry.note}' : ''}',
          style: TextStyle(color: colors.ink.withAlpha(140), fontSize: 12),
        ),
        trailing: Text(
          '${isGave ? '-' : '+'}${entry.formattedAmount}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: isGave ? colors.debit : colors.credit,
            fontFeatures: KhataTheme.tabularFigures,
          ),
        ),
      ),
    );
  }
}

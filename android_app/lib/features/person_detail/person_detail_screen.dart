import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/phone.dart';
import '../../core/theme.dart';
import '../../domain/models/entry_model.dart';
import '../../domain/models/enums.dart' as domain_enums;
import '../../domain/models/person_model.dart';
import '../../domain/models/profile_model.dart';
import '../../domain/services/whatsapp_service.dart';
import '../../l10n/app_localizations.dart';
import '../common/glossary_sheet.dart';
import '../common/whatsapp_language_picker.dart';
import '../entry/entry_form_sheet.dart';
import '../models/ui_models.dart';
import '../people/add_person_dialog.dart';
import '../providers.dart';
import 'promise_modal.dart';
import 'settle_modal.dart';

class PersonDetailScreen extends ConsumerStatefulWidget {
  final String personId;

  const PersonDetailScreen({super.key, required this.personId});

  @override
  ConsumerState<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends ConsumerState<PersonDetailScreen> {
  String _dateFilter = 'ALL'; // ALL, THIS_MONTH, LAST_30_DAYS
  PaymentMode? _paymentModeFilter; // null = ALL

  Future<void> _launchWhatsApp(PersonItem person, List<EntryItem> entries) async {
    final l10n = AppLocalizations.of(context)!;
    if (person.phone == null || person.phone!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.error_noPhone)),
      );
      return;
    }

    final digits = PhoneUtils.toWaMeDigits(person.phone);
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
    final personModel = PersonModel(
      id: person.id,
      name: person.name,
      phone: person.phone,
      promiseDate: person.promiseDate,
      promiseNote: person.promiseNote,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    final entryModels = entries
        .map((e) => EntryModel(
              id: e.id,
              personId: e.personId,
              type: e.type == EntryType.gave
                  ? domain_enums.EntryType.gave
                  : domain_enums.EntryType.received,
              amountPaise: e.amountPaise,
              note: e.note,
              dueDate: e.dueDate,
              createdAt: Dates.tryParseDate(e.createdAt) ?? DateTime.now(),
            ))
        .toList();

    final message = WhatsAppService.reminderMessage(
      person: personModel,
      entries: entryModels,
      profile: profileModel,
      languageCode: selectedLang,
    );
    final url = Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(message)}');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      ref.read(peopleProvider.notifier).recordReminded(person.id);
    }
  }

  void _confirmDeleteEntry(EntryItem entry) async {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.entry_deleteEntry),
        content: Text(l10n.entry_confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: colors.debit, foregroundColor: Colors.white),
            child: Text(l10n.entry_deleteEntry),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(entriesProvider.notifier).deleteEntry(entry.id);
    }
  }

  List<EntryItem> _filterEntries(List<EntryItem> entries) {
    final today = Dates.nowIst();
    return entries.where((e) {
      if (_paymentModeFilter != null && e.paymentMode != _paymentModeFilter) {
        return false;
      }
      if (_dateFilter == 'ALL') return true;
      final date = Dates.tryParseDate(e.createdAt);
      if (date == null) return true;

      if (_dateFilter == 'THIS_MONTH') {
        return date.year == today.year && date.month == today.month;
      } else if (_dateFilter == 'LAST_30_DAYS') {
        return today.difference(date).inDays <= 30;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;

    final people = ref.watch(peopleProvider);
    final allEntries = ref.watch(entriesProvider);

    final person = people.firstWhere(
      (p) => p.id == widget.personId,
      orElse: () => PersonItem(id: widget.personId, name: 'Contact', balancePaise: 0),
    );

    final personEntries = allEntries.where((e) => e.personId == widget.personId).toList();
    final displayedEntries = _filterEntries(personEntries);

    int gaveTotal = 0;
    int receivedTotal = 0;
    for (final e in personEntries) {
      if (e.type == EntryType.gave) {
        gaveTotal = (gaveTotal + e.amountPaise).toInt();
      } else {
        receivedTotal = (receivedTotal + e.amountPaise).toInt();
      }
    }

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: colors.paper,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.person_editPerson,
            onPressed: () => AddPersonDialog.show(context, personToEdit: person),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Contact Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.rule),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: colors.paper,
                        child: Text(
                          person.name.isNotEmpty ? person.name[0].toUpperCase() : '?',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colors.ink),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              person.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              person.phone != null ? PhoneUtils.formatIndianPhone(person.phone!) : l10n.person_noPhone,
                              style: TextStyle(fontSize: 13, color: colors.ink.withAlpha(150)),
                            ),
                          ],
                        ),
                      ),
                      // Reliability score pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.focusLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colors.focus.withAlpha(40)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${person.reliability.score}%',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: colors.focus,
                              ),
                            ),
                            Text(
                              person.reliability.label,
                              style: TextStyle(fontSize: 10, color: colors.focus),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (person.promiseDate != null) ...[
                    const Divider(height: 24),
                    Row(
                      children: [
                        Icon(Icons.event, size: 18, color: colors.focus),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Promise: ${Dates.formatDisplayDate(person.promiseDate)}',
                            style: TextStyle(fontWeight: FontWeight.bold, color: colors.focus, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (person.promiseNote != null)
                          Expanded(
                            child: Text(
                              ' (${person.promiseNote})',
                              style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Balance Card
            Card(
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
                                l10n.entry_gave,
                                style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Money.formatInr(gaveTotal),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: colors.debit,
                                    fontFeatures: KhataTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 40, color: colors.rule),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.entry_received,
                                style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Money.formatInr(receivedTotal),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: colors.credit,
                                    fontFeatures: KhataTheme.tabularFigures,
                                  ),
                                ),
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
                                  l10n.person_runningBalance,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: colors.ink,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                key: const Key('person_glossary_btn'),
                                icon: Icon(Icons.info_outline, size: 18, color: colors.ink.withAlpha(150)),
                                tooltip: l10n.glossary_infoTooltip,
                                onPressed: () => GlossarySheet.show(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          person.formattedBalance,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFeatures: KhataTheme.tabularFigures,
                            color: person.balancePaise > 0
                                ? colors.debit
                                : (person.balancePaise < 0 ? colors.credit : colors.ink),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Quick Actions: Settle, Promise, WhatsApp, Quick Entry
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => SettleModal.show(context, person: person),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.focus,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(
                      l10n.person_settleBalance,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => PromiseModal.show(context, personId: person.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.ink,
                      side: BorderSide(color: colors.rule),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(
                      l10n.queue_promise,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _launchWhatsApp(person, personEntries),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.whatsapp,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.chat, size: 18),
                    label: Text(
                      l10n.person_remindWhatsApp,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => EntryFormSheet.show(context, personId: person.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.ink,
                      foregroundColor: colors.paper,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      l10n.person_quickEntry.replaceFirst(RegExp(r'^\+\s*'), ''),
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Date Range Filter
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.person_activityHistory,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colors.ink),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _dateFilter,
                  dropdownColor: colors.surface,
                  underline: const SizedBox(),
                  style: TextStyle(color: colors.focus, fontWeight: FontWeight.bold, fontSize: 13),
                  items: [
                    DropdownMenuItem(value: 'ALL', child: Text(l10n.person_rangeAll)),
                    DropdownMenuItem(value: 'THIS_MONTH', child: Text(l10n.person_rangeThisMonth)),
                    DropdownMenuItem(value: 'LAST_30_DAYS', child: Text(l10n.person_rangeLast30Days)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _dateFilter = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Payment Mode Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    key: const Key('filter_mode_ALL'),
                    label: Text(l10n.person_rangeAll),
                    selected: _paymentModeFilter == null,
                    selectedColor: colors.focusLight,
                    onSelected: (_) => setState(() => _paymentModeFilter = null),
                  ),
                  const SizedBox(width: 6),
                  for (final mode in PaymentMode.values) ...[
                    FilterChip(
                      key: Key('filter_mode_${mode.value}'),
                      label: Text(mode.label),
                      selected: _paymentModeFilter == mode,
                      selectedColor: colors.focusLight,
                      onSelected: (_) => setState(() => _paymentModeFilter = mode),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            if (_paymentModeFilter != null || _dateFilter != 'ALL') ...[
              const SizedBox(height: 6),
              Builder(builder: (context) {
                final fGave = displayedEntries
                    .where((e) => e.type == EntryType.gave)
                    .fold<int>(0, (s, e) => s + e.amountPaise);
                final fRecv = displayedEntries
                    .where((e) => e.type == EntryType.received)
                    .fold<int>(0, (s, e) => s + e.amountPaise);
                return Text(
                  'Filtered: ${l10n.entry_gave} ${Money.formatInr(fGave)} • ${l10n.entry_received} ${Money.formatInr(fRecv)}',
                  key: const Key('person_filtered_totals'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: KhataTheme.tabularFigures,
                    color: colors.ink.withAlpha(180),
                  ),
                );
              }),
            ],
            const SizedBox(height: 8),

            // Entries List
            if (displayedEntries.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.rule),
                ),
                child: Text(
                  l10n.person_noEntriesInRange,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.ink.withAlpha(160), fontSize: 14),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayedEntries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final entry = displayedEntries[idx];
                  final isGave = entry.type == EntryType.gave;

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
                            radius: 18,
                            backgroundColor: isGave ? colors.debitLight : colors.creditLight,
                            child: Icon(
                              isGave ? Icons.arrow_upward : Icons.arrow_downward,
                              color: isGave ? colors.debit : colors.credit,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      isGave ? l10n.entry_gave : l10n.entry_received,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isGave ? colors.debit : colors.credit,
                                      ),
                                    ),
                                    if (entry.paymentMode != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: colors.focusLight,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          entry.paymentMode!.label,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: colors.focus,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (entry.editedAt != null) ...[
                                      const SizedBox(width: 4),
                                      Text(
                                        l10n.person_edited,
                                        style: TextStyle(fontSize: 10, color: colors.ink.withAlpha(120)),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  Dates.formatDisplayDate(entry.createdAt),
                                  style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(140)),
                                ),
                                if (entry.note != null && entry.note!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.note!,
                                    style: TextStyle(fontSize: 12, color: colors.ink),
                                  ),
                                ],
                                if (entry.dueDate != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${l10n.person_dueOn}: ${Dates.formatDisplayDate(entry.dueDate)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Dates.isOverdue(entry.dueDate) ? colors.debit : colors.focus,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${isGave ? '-' : '+'}${entry.formattedAmount}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isGave ? colors.debit : colors.credit,
                                  fontFeatures: KhataTheme.tabularFigures,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    color: colors.ink.withAlpha(140),
                                    onPressed: () => EntryFormSheet.show(
                                      context,
                                      personId: person.id,
                                      entryToEdit: entry,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 16),
                                    color: colors.debit,
                                    onPressed: () => _confirmDeleteEntry(entry),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 88),
          ],
        ),
        ),
        ),
      ),
    );
  }
}

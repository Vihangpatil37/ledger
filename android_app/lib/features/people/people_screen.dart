import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/phone.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';
import 'add_person_dialog.dart';

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final people = ref.watch(filteredPeopleProvider);
    final currentFilter = ref.watch(homeFilterProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: Text(l10n.home_directoryTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: colors.paper,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            tooltip: l10n.nav_addPerson,
            onPressed: () => AddPersonDialog.show(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              key: const Key('people_search_field'),
              controller: _searchController,
              style: TextStyle(color: colors.ink),
              decoration: InputDecoration(
                hintText: l10n.home_searchPlaceholder,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        key: const Key('people_search_clear'),
                        icon: const Icon(Icons.close, size: 20),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.rule),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.rule),
                ),
              ),
              onChanged: (val) => ref.read(searchQueryProvider.notifier).state = val,
            ),
          ),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              children: [
                _FilterChip(
                  label: l10n.home_filterAll,
                  isSelected: currentFilter == 'ALL',
                  onSelected: () => ref.read(homeFilterProvider.notifier).state = 'ALL',
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: l10n.home_filterDebtors,
                  isSelected: currentFilter == 'DEBTORS',
                  onSelected: () => ref.read(homeFilterProvider.notifier).state = 'DEBTORS',
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: l10n.home_filterCreditors,
                  isSelected: currentFilter == 'CREDITORS',
                  onSelected: () => ref.read(homeFilterProvider.notifier).state = 'CREDITORS',
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: l10n.home_filterOverdue,
                  isSelected: currentFilter == 'OVERDUE',
                  onSelected: () => ref.read(homeFilterProvider.notifier).state = 'OVERDUE',
                  colors: colors,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: l10n.home_filterSettled,
                  isSelected: currentFilter == 'SETTLED',
                  onSelected: () => ref.read(homeFilterProvider.notifier).state = 'SETTLED',
                  colors: colors,
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Contacts List
          Expanded(
            child: people.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_search_outlined, size: 54, color: colors.ink.withAlpha(100)),
                        const SizedBox(height: 12),
                        Text(
                          l10n.home_noPeopleFound,
                          style: TextStyle(color: colors.ink.withAlpha(160), fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => AddPersonDialog.show(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.ink,
                            foregroundColor: colors.paper,
                          ),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.home_addPersonBtn),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: people.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final person = people[index];
                      return _PersonCard(person: person, colors: colors);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: isKeyboardOpen
          ? null
          : FloatingActionButton(
              key: const Key('add_person_fab'),
              onPressed: () => AddPersonDialog.show(context),
              backgroundColor: colors.ink,
              foregroundColor: colors.paper,
              tooltip: l10n.form_addContactTitle,
              child: const Icon(Icons.person_add),
            ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;
  final KhataColors colors;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      backgroundColor: colors.surface,
      selectedColor: colors.focusLight,
      labelStyle: TextStyle(
        color: isSelected ? colors.focus : colors.ink,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      side: BorderSide(color: isSelected ? colors.focus : colors.rule),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}

class _PersonCard extends StatelessWidget {
  final PersonItem person;
  final KhataColors colors;

  const _PersonCard({required this.person, required this.colors});

  Color _tierColor(ReliabilityTier tier) {
    switch (tier) {
      case ReliabilityTier.excellent:
        return colors.credit;
      case ReliabilityTier.moderate:
        return colors.warning;
      case ReliabilityTier.risky:
        return colors.debit;
      case ReliabilityTier.newContact:
        return colors.focus;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = person.name.isNotEmpty
        ? person.name.trim().split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join()
        : '?';

    Color balanceColor;
    String balanceSubtitle;
    if (person.balancePaise > 0) {
      balanceColor = colors.debit;
      balanceSubtitle = "You'll get";
    } else if (person.balancePaise < 0) {
      balanceColor = colors.credit;
      balanceSubtitle = "Advance (Jama)";
    } else {
      balanceColor = colors.ink.withAlpha(140);
      balanceSubtitle = "Settled";
    }

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => context.push('/people/${person.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: colors.paper,
                child: Text(
                  initials.toUpperCase(),
                  style: TextStyle(fontWeight: FontWeight.bold, color: colors.ink),
                ),
              ),
              const SizedBox(width: 12),

              // Name, Phone, Badges
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        Text(
                          person.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: colors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Reliability badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _tierColor(person.reliability.tier).withAlpha(25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            person.reliability.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _tierColor(person.reliability.tier),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      person.phone != null
                          ? PhoneUtils.formatIndianPhone(person.phone!)
                          : 'No phone',
                      style: TextStyle(color: colors.ink.withAlpha(150), fontSize: 13),
                    ),
                    if (person.isOverdue) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colors.debitLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Overdue',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.debit,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Balance amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    person.formattedBalance,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: balanceColor,
                      fontFeatures: KhataTheme.tabularFigures,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    balanceSubtitle,
                    style: TextStyle(fontSize: 11, color: colors.ink.withAlpha(140)),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: colors.ink.withAlpha(140),
                tooltip: 'Edit contact',
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: const EdgeInsets.all(8),
                onPressed: () => AddPersonDialog.show(context, personToEdit: person),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

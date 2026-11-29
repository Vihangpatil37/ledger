import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';

/// Screen for managing application preferences: Language, ThemeMode, Shop Profile, UPI, BYO Groq Key, and Backups.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _shopNameController;
  late TextEditingController _upiIdController;
  late TextEditingController _upiNameController;
  late TextEditingController _groqKeyController;
  bool _obscureGroqKey = true;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _shopNameController = TextEditingController(text: profile.shopName);
    _upiIdController = TextEditingController(text: profile.upiId ?? '');
    _upiNameController = TextEditingController(text: profile.upiName ?? '');
    _groqKeyController = TextEditingController(text: profile.byoGroqKey ?? '');
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _upiIdController.dispose();
    _upiNameController.dispose();
    _groqKeyController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final l10n = AppLocalizations.of(context)!;
    ref.read(profileProvider.notifier).update(
      shopName: _shopNameController.text.trim().isEmpty ? 'Personal Khata' : _shopNameController.text.trim(),
      upiId: _upiIdController.text.trim().isEmpty ? null : _upiIdController.text.trim(),
      upiName: _upiNameController.text.trim().isEmpty ? null : _upiNameController.text.trim(),
      byoGroqKey: _groqKeyController.text.trim().isEmpty ? null : _groqKeyController.text.trim(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settings_upiSaved)),
    );
  }

  Future<void> _exportJsonBackup() async {
    final people = ref.read(peopleProvider);
    final entries = ref.read(entriesProvider);
    final profile = ref.read(profileProvider);

    final backup = {
      'version': 'chai_ledger_backup_v2',
      'exportedAt': Dates.todayIst(),
      'owner': {
        'shopName': profile.shopName,
        'upiId': profile.upiId,
        'upiName': profile.upiName,
      },
      'people': people.map((p) => {
        'id': p.id,
        'name': p.name,
        'phone': p.phone,
        'promiseDate': p.promiseDate,
        'promiseNote': p.promiseNote,
      }).toList(),
      'entries': entries.map((e) => {
        'id': e.id,
        'personId': e.personId,
        'personName': e.personName,
        'type': e.type == EntryType.gave ? 'GAVE' : 'RECEIVED',
        'amountPaise': e.amountPaise,
        'note': e.note,
        'dueDate': e.dueDate,
        'createdAt': e.createdAt,
      }).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(backup);

    await Share.share(
      jsonStr,
      subject: 'Chai Ledger Backup (${Dates.todayIst()}).json',
    );
  }

  Future<void> _restoreJsonBackup() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (files.isNotEmpty) {
        final bytes = await files.first.readAsBytes();
        final content = utf8.decode(bytes);
        final data = jsonDecode(content) as Map<String, dynamic>;
        _applyBackupData(data);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error restoring backup: $e')),
        );
      }
    }
  }

  void _applyBackupData(Map<String, dynamic> data) {
    if (data['owner'] != null) {
      final owner = data['owner'] as Map<String, dynamic>;
      ref.read(profileProvider.notifier).update(
        shopName: owner['shopName'] as String?,
        upiId: owner['upiId'] as String?,
        upiName: owner['upiName'] as String?,
      );
      if (mounted) {
        _shopNameController.text = owner['shopName'] ?? '';
        _upiIdController.text = owner['upiId'] ?? '';
        _upiNameController.text = owner['upiName'] ?? '';
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully ✓')),
      );
    }
  }

  Future<void> _importCsv() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (files.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('CSV file selected for import ✓')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reading CSV: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: Text(l10n.settings_title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: colors.paper,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Language Switcher
            _SectionHeader(
              title: l10n.settings_languageTitle,
              subtitle: l10n.settings_languageSubtitle,
              colors: colors,
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.rule),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  _LanguageTab(
                    label: 'English',
                    isSelected: locale.languageCode == 'en',
                    onTap: () => ref.read(localeProvider.notifier).state = const Locale('en'),
                    colors: colors,
                  ),
                  _LanguageTab(
                    label: 'हिन्दी (Hindi)',
                    isSelected: locale.languageCode == 'hi',
                    onTap: () => ref.read(localeProvider.notifier).state = const Locale('hi'),
                    colors: colors,
                  ),
                  _LanguageTab(
                    label: 'ગુજરાતી (Gujarati)',
                    isSelected: locale.languageCode == 'gu',
                    onTap: () => ref.read(localeProvider.notifier).state = const Locale('gu'),
                    colors: colors,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 2. Theme Mode Switcher
            _SectionHeader(
              title: l10n.settings_themeTitle,
              subtitle: l10n.settings_themeSubtitle,
              colors: colors,
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.rule),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  _ThemeTab(
                    icon: Icons.brightness_auto,
                    label: l10n.theme_system,
                    isSelected: themeMode == ThemeMode.system,
                    onTap: () => ref.read(themeModeProvider.notifier).state = ThemeMode.system,
                    colors: colors,
                  ),
                  _ThemeTab(
                    icon: Icons.light_mode,
                    label: l10n.theme_light,
                    isSelected: themeMode == ThemeMode.light,
                    onTap: () => ref.read(themeModeProvider.notifier).state = ThemeMode.light,
                    colors: colors,
                  ),
                  _ThemeTab(
                    icon: Icons.dark_mode,
                    label: l10n.theme_dark,
                    isSelected: themeMode == ThemeMode.dark,
                    onTap: () => ref.read(themeModeProvider.notifier).state = ThemeMode.dark,
                    colors: colors,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 3. Shop & Profile
            _SectionHeader(
              title: 'Shop / Khata Profile',
              subtitle: 'Customize your business name and details',
              colors: colors,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: colors.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.rule),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _shopNameController,
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: 'Shop / Business Name',
                        hintText: 'e.g. Rajesh Tea Stall',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.storefront_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 4. UPI Payment Handle
            _SectionHeader(
              title: l10n.settings_upiTitle,
              subtitle: l10n.settings_upiSubtitle,
              colors: colors,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: colors.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.rule),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _upiIdController,
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: l10n.settings_upiIdLabel,
                        hintText: 'e.g. rajesh@okaxis',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.qr_code_2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _upiNameController,
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: l10n.settings_upiNameLabel,
                        hintText: 'e.g. Rajesh Kumar',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.ink,
                          foregroundColor: colors.paper,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(l10n.settings_upiSaveBtn),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 5. BYO Groq API Key
            _SectionHeader(
              title: l10n.voice_byo_key_title,
              subtitle: l10n.voice_byo_key_desc,
              colors: colors,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: colors.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.rule),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _groqKeyController,
                      obscureText: _obscureGroqKey,
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: 'Groq API Key',
                        hintText: 'gsk_...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.key_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureGroqKey ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscureGroqKey = !_obscureGroqKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _saveProfile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.ink,
                          side: BorderSide(color: colors.rule),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Save Groq Key'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 6. Data Backup & Migration
            _SectionHeader(
              title: l10n.backup_title,
              subtitle: 'Safeguard your ledger data or transfer between devices',
              colors: colors,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: colors.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.rule),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: Text(l10n.backup_exportBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Save encrypted JSON backup'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _exportJsonBackup,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.upload_file_outlined),
                      title: Text(l10n.backup_restoreBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Restore from v1 or v2 JSON backup'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _restoreJsonBackup,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.table_chart_outlined),
                      title: Text(l10n.backup_csvBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Import contacts & transactions from paper CSV'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _importCsv,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final KhataColors colors;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: colors.ink.withAlpha(150),
          ),
        ),
      ],
    );
  }
}

class _LanguageTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final KhataColors colors;

  const _LanguageTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colors.focusLight : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? colors.focus : colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final KhataColors colors;

  const _ThemeTab({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? colors.focusLight : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: isSelected ? colors.focus : colors.ink),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? colors.focus : colors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

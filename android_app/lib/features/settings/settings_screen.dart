import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../domain/services/backup_service.dart';
import '../../domain/services/update_service.dart';
import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../voice/transcription_gateway.dart';

/// Screen for managing application preferences: Language, ThemeMode, Shop Profile, UPI, BYO Groq Key, and Backups.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _shopNameController;
  late FocusNode _shopNameFocusNode;
  late TextEditingController _upiIdController;
  late TextEditingController _upiNameController;
  late TextEditingController _groqKeyController;
  late FocusNode _groqFocusNode;
  late TextEditingController _proxyUrlController;
  late FocusNode _proxyFocusNode;
  bool _obscureGroqKey = true;
  bool _checkingUpdates = false;
  bool _testingGroqKey = false;
  String? _groqError;
  String? _proxyError;
  String? _groqTestStatus;
  Timer? _subtitleDebounce;
  Timer? _subtitleSavedIndicatorTimer;
  Timer? _groqDebounce;
  Timer? _proxyDebounce;
  bool _subtitleSaved = false;

  Future<void> _checkForUpdates() async {
    if (_checkingUpdates) return;
    setState(() => _checkingUpdates = true);
    try {
      final result = await UpdateService().checkForUpdates();
      if (!mounted) return;
      if (result.isFailure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.errorOrNull?.message ?? 'Update check failed')),
        );
        return;
      }
      final info = result.dataOrNull!;
      if (!info.hasUpdate) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('You are on the latest version (v${info.currentVersion}) ✓')),
        );
        return;
      }
      final targetUrl = info.apkDownloadUrl ?? info.releaseUrl;
      final download = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Update Available (v${info.latestVersion})'),
          content: Text(
            'A newer version v${info.latestVersion} is available on GitHub (current: v${info.currentVersion}).\n\n'
            'Download and install the new APK?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Download APK'),
            ),
          ],
        ),
      );
      if (download == true) {
        final uri = Uri.parse(targetUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } finally {
      if (mounted) setState(() => _checkingUpdates = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _shopNameController = TextEditingController(text: profile.shopName);
    _shopNameFocusNode = FocusNode()..addListener(_onSubtitleFocusChanged);
    _upiIdController = TextEditingController(text: profile.upiId ?? '');
    _upiNameController = TextEditingController(text: profile.upiName ?? '');
    _groqKeyController = TextEditingController(text: profile.byoGroqKey ?? '');
    _groqFocusNode = FocusNode()..addListener(_onGroqFocusChanged);
    _proxyUrlController = TextEditingController(text: profile.proxyBaseUrl ?? '');
    _proxyFocusNode = FocusNode()..addListener(_onProxyFocusChanged);
  }

  @override
  void dispose() {
    _subtitleDebounce?.cancel();
    _subtitleSavedIndicatorTimer?.cancel();
    _groqDebounce?.cancel();
    _proxyDebounce?.cancel();
    _shopNameFocusNode.removeListener(_onSubtitleFocusChanged);
    _shopNameFocusNode.dispose();
    _groqFocusNode.removeListener(_onGroqFocusChanged);
    _groqFocusNode.dispose();
    _proxyFocusNode.removeListener(_onProxyFocusChanged);
    _proxyFocusNode.dispose();
    _shopNameController.dispose();
    _upiIdController.dispose();
    _upiNameController.dispose();
    _groqKeyController.dispose();
    _proxyUrlController.dispose();
    super.dispose();
  }

  static final RegExp _groqKeyRegex = RegExp(r'^gsk_\S+$');

  void _onGroqFocusChanged() {
    if (!_groqFocusNode.hasFocus) {
      _groqDebounce?.cancel();
      _saveGroqKey();
    }
  }

  void _onGroqKeyChanged(String value) {
    final cleaned = value.replaceAll(RegExp(r'\s+'), '');
    if (cleaned != value) {
      _groqKeyController.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
    }
    _groqDebounce?.cancel();
    if (_groqTestStatus != null || _groqError != null) {
      setState(() {
        _groqTestStatus = null;
        _groqError = null;
      });
    }
    _groqDebounce = Timer(const Duration(milliseconds: 500), _saveGroqKey);
  }

  Future<void> _saveGroqKey() async {
    if (!mounted) return;
    final cleaned = _groqKeyController.text.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isNotEmpty && !_groqKeyRegex.hasMatch(cleaned)) {
      setState(() => _groqError = 'Groq key must start with gsk_ (no spaces)');
      return;
    }
    if (_groqError != null) setState(() => _groqError = null);

    final current = ref.read(profileProvider).byoGroqKey ?? '';
    if (cleaned == current) return;
    await ref.read(profileProvider.notifier).update(
      byoGroqKey: cleaned.isEmpty ? null : cleaned,
      clearByoGroqKey: cleaned.isEmpty,
    );
  }

  void _onProxyFocusChanged() {
    if (!_proxyFocusNode.hasFocus) {
      _proxyDebounce?.cancel();
      _saveProxyUrl();
    }
  }

  void _onProxyUrlChanged(String _) {
    _proxyDebounce?.cancel();
    if (_proxyError != null) setState(() => _proxyError = null);
    _proxyDebounce = Timer(const Duration(milliseconds: 500), _saveProxyUrl);
  }

  bool _isValidHttpsUrl(String raw) {
    final uri = Uri.tryParse(raw);
    return uri != null && uri.scheme.toLowerCase() == 'https' && uri.host.isNotEmpty;
  }

  Future<void> _saveProxyUrl() async {
    if (!mounted) return;
    final trimmed = _proxyUrlController.text.trim();
    if (trimmed.isNotEmpty && !_isValidHttpsUrl(trimmed)) {
      setState(() => _proxyError = 'Voice Proxy URL must be a valid https:// URL');
      return;
    }
    if (_proxyError != null) setState(() => _proxyError = null);

    final current = ref.read(profileProvider).proxyBaseUrl ?? '';
    if (trimmed == current) return;
    await ref.read(profileProvider.notifier).update(
      proxyBaseUrl: trimmed.isEmpty ? null : trimmed,
      clearProxyBaseUrl: trimmed.isEmpty,
    );
  }

  Future<void> _testGroqKey() async {
    final key = _groqKeyController.text.replaceAll(RegExp(r'\s+'), '');
    if (!_groqKeyRegex.hasMatch(key)) {
      setState(() => _groqError = 'Groq key must start with gsk_ (no spaces)');
      return;
    }
    setState(() {
      _testingGroqKey = true;
      _groqError = null;
      _groqTestStatus = null;
    });
    try {
      await ByoKeyGateway.testKey(key);
      if (!mounted) return;
      setState(() => _groqTestStatus = 'Key verified ✓');
    } on DioException catch (e) {
      if (!mounted) return;
      final code = e.response?.statusCode;
      setState(() {
        _groqTestStatus = (code == 401 || code == 403)
            ? 'Invalid Groq key ($code)'
            : 'Network error — check internet';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _groqTestStatus = 'Could not verify key');
    } finally {
      if (mounted) setState(() => _testingGroqKey = false);
    }
  }

  Future<void> _removeGroqKey() async {
    _groqDebounce?.cancel();
    _groqKeyController.clear();
    setState(() {
      _groqError = null;
      _groqTestStatus = null;
    });
    await ref.read(profileProvider.notifier).update(clearByoGroqKey: true);
  }

  void _onSubtitleFocusChanged() {
    if (!_shopNameFocusNode.hasFocus) {
      _subtitleDebounce?.cancel();
      _saveSubtitle();
    }
  }

  void _onSubtitleChanged(String _) {
    _subtitleDebounce?.cancel();
    if (_subtitleSaved) {
      setState(() => _subtitleSaved = false);
    }
    _subtitleDebounce = Timer(const Duration(milliseconds: 500), _saveSubtitle);
  }

  Future<void> _saveSubtitle() async {
    if (!mounted) return;
    final trimmed = _shopNameController.text.trim();
    final resolved = trimmed.isEmpty ? 'Personal Khata' : trimmed;
    final current = ref.read(profileProvider).shopName;
    if (resolved == current) return;

    await ref.read(profileProvider.notifier).update(shopName: resolved);
    if (!mounted) return;

    _subtitleSavedIndicatorTimer?.cancel();
    setState(() => _subtitleSaved = true);
    _subtitleSavedIndicatorTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() => _subtitleSaved = false);
      }
    });
  }

  void _saveProfile() {
    final l10n = AppLocalizations.of(context)!;
    final proxyText = _proxyUrlController.text.trim();
    if (proxyText.isNotEmpty && !proxyText.toLowerCase().startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voice Proxy URL must start with https://')),
      );
      return;
    }

    final upiIdText = _upiIdController.text.trim();
    final upiNameText = _upiNameController.text.trim();
    final groqKeyText = _groqKeyController.text.trim();

    ref.read(profileProvider.notifier).update(
      shopName: _shopNameController.text.trim().isEmpty ? 'Personal Khata' : _shopNameController.text.trim(),
      upiId: upiIdText.isEmpty ? null : upiIdText,
      upiName: upiNameText.isEmpty ? null : upiNameText,
      byoGroqKey: groqKeyText.isEmpty ? null : groqKeyText,
      proxyBaseUrl: proxyText.isEmpty ? null : proxyText,
      clearUpiId: upiIdText.isEmpty,
      clearUpiName: upiNameText.isEmpty,
      clearByoGroqKey: groqKeyText.isEmpty,
      clearProxyBaseUrl: proxyText.isEmpty,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settings_upiSaved)),
    );
  }

  Future<void> _exportXlsxBackup() async {
    try {
      final svc = ref.read(backupServiceProvider);
      final bytes = await svc.exportXlsx();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Chai_Ledger_Backup_${Dates.todayIst()}.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ),
          ],
          subject: 'Chai Ledger Backup (${Dates.todayIst()}).xlsx',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting Excel: $e')),
        );
      }
    }
  }

  Future<void> _exportJsonBackup() async {
    try {
      final svc = ref.read(backupServiceProvider);
      final jsonStr = await svc.exportJsonV1();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Chai_Ledger_Backup_${Dates.todayIst()}.json');
      await file.writeAsString(jsonStr, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Chai Ledger Backup (${Dates.todayIst()}).json',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting JSON: $e')),
        );
      }
    }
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
        final svc = ref.read(backupServiceProvider);
        final result = await svc.importJson(content);
        if (result.isSuccess) {
          final res = result.dataOrNull!;
          await ref.read(peopleProvider.notifier).loadFromDb();
          await ref.read(entriesProvider.notifier).loadFromDb();
          await ref.read(profileProvider.notifier).loadFromDb();

          final profile = ref.read(profileProvider);
          if (mounted) {
            _shopNameController.text = profile.shopName;
            _upiIdController.text = profile.upiId ?? '';
            _upiNameController.text = profile.upiName ?? '';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Backup restored: ${res.peopleCount} contacts, ${res.entriesCount} entries ✓')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Restore failed: ${result.errorOrNull?.message}')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error restoring backup: $e')),
        );
      }
    }
  }

  Future<void> _importSpreadsheet() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'csv', 'txt'],
      );

      if (files.isEmpty) return;
      final picked = files.first;
      final bytes = await picked.readAsBytes();
      final isXlsx = picked.name.toLowerCase().endsWith('.xlsx');
      final svc = ref.read(backupServiceProvider);
      final preview = isXlsx
          ? BackupService.previewXlsx(bytes)
          : BackupService.importCsv(utf8.decode(bytes));

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isXlsx ? 'Confirm Excel (.xlsx) Import' : 'Confirm CSV Import'),
          content: Text(
            'Found ${preview.totalRows} rows:\n'
            '• ${preview.validCount} valid transactions\n'
            '• ${preview.errorCount} skipped / invalid rows\n\n'
            'Do you want to import ${preview.validCount} transactions into your Khata?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      if (isXlsx) {
        final result = await svc.importXlsx(bytes);
        if (result.isSuccess) {
          final res = result.dataOrNull!;
          await ref.read(peopleProvider.notifier).loadFromDb();
          await ref.read(entriesProvider.notifier).loadFromDb();
          await ref.read(profileProvider.notifier).loadFromDb();
          if (mounted) {
            final profile = ref.read(profileProvider);
            _shopNameController.text = profile.shopName;
            _upiIdController.text = profile.upiId ?? '';
            _upiNameController.text = profile.upiName ?? '';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Imported ${res.peopleCount} contacts, ${res.entriesCount} entries ✓')),
            );
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Import failed: ${result.errorOrNull?.message}')),
          );
        }
      } else {
        final result = await svc.commitCsvImport(preview);
        if (result.isSuccess) {
          await ref.read(peopleProvider.notifier).loadFromDb();
          await ref.read(entriesProvider.notifier).loadFromDb();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Imported ${result.dataOrNull} transactions successfully ✓')),
            );
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Import failed: ${result.errorOrNull?.message}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reading file: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final themeMode = ref.watch(themeModeProvider);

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
                    label: l10n.settings_languageSystem,
                    isSelected: ref.watch(profileProvider).language == 'system',
                    onTap: () => ref.read(profileProvider.notifier).update(language: 'system'),
                    colors: colors,
                  ),
                  _LanguageTab(
                    label: 'English',
                    isSelected: ref.watch(profileProvider).language == 'en',
                    onTap: () => ref.read(profileProvider.notifier).update(language: 'en'),
                    colors: colors,
                  ),
                  _LanguageTab(
                    label: 'हिन्दी',
                    isSelected: ref.watch(profileProvider).language == 'hi',
                    onTap: () => ref.read(profileProvider.notifier).update(language: 'hi'),
                    colors: colors,
                  ),
                  _LanguageTab(
                    label: 'ગુજરાતી',
                    isSelected: ref.watch(profileProvider).language == 'gu',
                    onTap: () => ref.read(profileProvider.notifier).update(language: 'gu'),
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

            // 3. Ledger Profile & Custom Subtitle
            _SectionHeader(
              title: 'Ledger Profile / Subtitle',
              subtitle: 'Customize subtitle for header, reminders, and statements',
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
                      key: const Key('app_subtitle_field'),
                      controller: _shopNameController,
                      focusNode: _shopNameFocusNode,
                      textInputAction: TextInputAction.done,
                      onChanged: _onSubtitleChanged,
                      onSubmitted: (_) {
                        _subtitleDebounce?.cancel();
                        _saveSubtitle();
                      },
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: 'App Subtitle / Purpose',
                        hintText: 'e.g. Sharma Auto Garage, Friends Ledger, Apex Corp, Personal Khata',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.bookmark_outline),
                        suffixIcon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: _subtitleSaved
                              ? Icon(
                                  Icons.check_circle,
                                  key: const Key('subtitle_saved_icon'),
                                  color: colors.credit,
                                  semanticLabel: 'Saved',
                                )
                              : const SizedBox.shrink(key: ValueKey('subtitle_idle')),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 3b. Privacy & Security (Screenshot & Recents Protection)
            _SectionHeader(
              title: 'Privacy & Security',
              subtitle: 'Protect balances from screenshots and Android recent apps preview',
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
              child: SwitchListTile(
                key: const Key('block_screenshots_switch'),
                title: Text(
                  'Block screenshots & hide in recent apps',
                  style: TextStyle(fontWeight: FontWeight.w600, color: colors.ink),
                ),
                subtitle: Text(
                  'Hides ledger screens in Recent Apps and blocks screen capture',
                  style: TextStyle(fontSize: 12, color: colors.ink.withAlpha(150)),
                ),
                value: ref.watch(profileProvider).blockScreenshots,
                onChanged: (val) =>
                    ref.read(profileProvider.notifier).update(blockScreenshots: val),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Builder(
                      builder: (context) {
                        final profile = ref.watch(profileProvider);
                        final hasKey = profile.byoGroqKey != null && profile.byoGroqKey!.isNotEmpty;
                        final hasProxy = profile.proxyBaseUrl != null && _isValidHttpsUrl(profile.proxyBaseUrl!);
                        final modeText = hasProxy
                            ? 'Using: Voice Proxy (Recommended)'
                            : (hasKey
                                ? 'Using: Your Groq key'
                                : 'Using: Offline only (add a Groq key or Proxy)');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            modeText,
                            key: const Key('voice_mode_indicator'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: (hasKey || hasProxy) ? colors.credit : colors.ink.withAlpha(160),
                            ),
                          ),
                        );
                      },
                    ),
                    TextField(
                      key: const Key('groq_api_key_field'),
                      controller: _groqKeyController,
                      focusNode: _groqFocusNode,
                      obscureText: _obscureGroqKey,
                      textInputAction: TextInputAction.done,
                      onChanged: _onGroqKeyChanged,
                      onSubmitted: (_) {
                        _groqDebounce?.cancel();
                        _saveGroqKey();
                      },
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: 'Groq API Key',
                        hintText: 'gsk_...',
                        errorText: _groqError,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.key_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureGroqKey ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscureGroqKey = !_obscureGroqKey),
                        ),
                      ),
                    ),
                    if (_groqTestStatus != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _groqTestStatus!,
                        key: const Key('groq_test_status'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _groqTestStatus!.contains('✓') ? colors.credit : colors.debit,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('test_groq_key_btn'),
                            onPressed: _testingGroqKey ? null : _testGroqKey,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colors.focus,
                              side: BorderSide(color: colors.focus),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(_testingGroqKey ? 'Testing...' : 'Test key'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('remove_groq_key_btn'),
                            onPressed: _removeGroqKey,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colors.debit,
                              side: BorderSide(color: colors.rule),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Remove key'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('voice_proxy_url_field'),
                      controller: _proxyUrlController,
                      focusNode: _proxyFocusNode,
                      textInputAction: TextInputAction.done,
                      onChanged: _onProxyUrlChanged,
                      onSubmitted: (_) {
                        _proxyDebounce?.cancel();
                        _saveProxyUrl();
                      },
                      style: TextStyle(color: colors.ink),
                      decoration: InputDecoration(
                        labelText: l10n.settings_proxyUrl,
                        hintText: l10n.settings_proxyUrlHint,
                        errorText: _proxyError,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.cloud_outlined),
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
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(l10n.settings_saveGroqKey),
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
              subtitle: l10n.backup_subtitle,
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
                      leading: const Icon(Icons.table_view_outlined),
                      title: const Text('Export Excel (.xlsx)', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Save contacts, entries & profile as .xlsx file'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _exportXlsxBackup,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.table_chart_outlined),
                      title: const Text('Import Excel / CSV (.xlsx, .csv)', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Import contacts & entries from .xlsx or CSV'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _importSpreadsheet,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: Text(l10n.backup_exportBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(l10n.backup_exportSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _exportJsonBackup,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.upload_file_outlined),
                      title: Text(l10n.backup_restoreBtn, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(l10n.backup_restoreSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _restoreJsonBackup,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 7. App Version & GitHub Updates
            _SectionHeader(
              title: l10n.settings_updatesTitle,
              subtitle: 'Version ${UpdateService.currentVersion} · GitHub Releases',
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
              child: ListTile(
                leading: const Icon(Icons.system_update_outlined),
                title: Text(l10n.settings_checkUpdates, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('github.com/Vihangpatil37/ledger-app'),
                trailing: _checkingUpdates
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.open_in_new, size: 18),
                onTap: _checkingUpdates ? null : _checkForUpdates,
              ),
            ),
            const SizedBox(height: 88),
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

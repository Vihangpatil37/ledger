// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../models/ui_models.dart';
import '../providers.dart';
import 'voice_controller.dart';

/// Shows the Voice Khata modal bottom sheet.
Future<void> showVoiceSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(ctx).bottom,
      ),
      child: const VoiceSheet(),
    ),
  );
}

class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key});

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<VoiceSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  TextEditingController? _amountController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Auto-start listening on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(voiceControllerProvider.notifier).startListening(context);
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _amountController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceControllerProvider);
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colors.rule,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.mic, color: colors.focus, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.voice_title,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    ref.read(voiceControllerProvider.notifier).cancelRecording();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Content per state
            switch (state.status) {
              VoiceStatus.idle => _buildIdleView(context, colors, l10n),
              VoiceStatus.listening => _buildListeningView(context, state, colors, l10n),
              VoiceStatus.processing => _buildProcessingView(context, colors, l10n),
              VoiceStatus.confirming => _buildConfirmingView(context, state, colors, l10n),
              VoiceStatus.error => _buildErrorView(context, state, colors, l10n),
            },
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdleView(BuildContext context, KhataColors colors, AppLocalizations l10n) {
    return Column(
      children: [
        const SizedBox(height: 24),
        Text(
          l10n.voice_subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.ink.withValues(alpha: 0.7)),
        ),
        const SizedBox(height: 32),
        ElevatedButton.icon(
          icon: const Icon(Icons.mic),
          label: Text(l10n.voice_startRecording),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.focus,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          onPressed: () {
            ref.read(voiceControllerProvider.notifier).startListening(context);
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildListeningView(
    BuildContext context,
    VoiceState state,
    KhataColors colors,
    AppLocalizations l10n,
  ) {
    final seconds = state.durationSeconds;
    final timerText =
        '00:${seconds.toString().padLeft(2, '0')} / 01:00';

    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          l10n.voice_listening,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.focus,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          timerText,
          style: TextStyle(
            color: colors.ink.withValues(alpha: 0.6),
            fontFamily: 'DM Mono',
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 24),

        // Pulsing Mic Graphic
        ScaleTransition(
          scale: _pulseAnimation,
          child: GestureDetector(
            onTap: () {
              ref.read(voiceControllerProvider.notifier).stopAndProcess();
            },
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.focus.withValues(alpha: 0.15),
                border: Border.all(color: colors.focus, width: 2),
              ),
              child: Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.focus,
                  ),
                  child: const Icon(
                    Icons.stop,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          l10n.voice_stopRecording,
          style: TextStyle(
            color: colors.ink.withValues(alpha: 0.8),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colors.paper,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.rule),
          ),
          child: Text(
            l10n.voice_exampleHint,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colors.ink.withValues(alpha: 0.75)),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildProcessingView(
    BuildContext context,
    KhataColors colors,
    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          CircularProgressIndicator(color: colors.focus),
          const SizedBox(height: 24),
          Text(
            l10n.voice_transcribing,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.voice_parsing,
            style: TextStyle(color: colors.ink.withValues(alpha: 0.6), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmingView(
    BuildContext context,
    VoiceState state,
    KhataColors colors,
    AppLocalizations l10n,
  ) {
    final intent = state.parsedIntent;
    final selectedPerson = state.selectedCustomer;
    final parsedPaise = intent?.amountPaise ?? 0;
    final isGave = intent?.type == EntryType.gave;

    _amountController ??= TextEditingController(
      text: parsedPaise > 0 ? Money.formatPaise(parsedPaise) : '',
    );
    final currentPaise = Money.tryParsePaise(_amountController!.text) ?? parsedPaise;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.voice_previewTitle,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
        ),
        const SizedBox(height: 12),

        // Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Customer row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.voice_customer,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.ink.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selectedPerson?.name ??
                              (intent?.personName ?? 'Select customer'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: selectedPerson != null
                                ? colors.ink
                                : colors.debit,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: Text(l10n.voice_changeCustomer),
                    onPressed: () => _showSelectCustomerDialog(context),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Type & Amount
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Type Badge
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isGave ? colors.debitLight : colors.creditLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isGave ? colors.debit : colors.credit,
                        ),
                      ),
                      child: Text(
                        isGave ? l10n.entry_gave : l10n.entry_received,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isGave ? colors.debit : colors.credit,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Editable Amount
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontFamily: 'DM Mono',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isGave ? colors.debit : colors.credit,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        prefixStyle: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isGave ? colors.debit : colors.credit,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),

              if (intent?.note != null && intent!.note!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.notes, size: 16, color: colors.ink.withValues(alpha: 0.6)),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${l10n.voice_note}: ${intent.note}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.ink.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // Raw transcript
              if (state.rawTranscript != null) ...[
                const SizedBox(height: 12),
                Text(
                  '"${state.rawTranscript}"',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: colors.ink.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Confirm Button
        FilledButton.icon(
          icon: const Icon(Icons.check_circle_outline),
          label: Text(l10n.voice_confirm),
          style: FilledButton.styleFrom(
            backgroundColor: isGave ? colors.debit : colors.credit,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: selectedPerson == null || currentPaise <= 0
              ? null
              : () {
                  ref.read(entriesProvider.notifier).addEntry(
                        personId: selectedPerson.id,
                        personName: selectedPerson.name,
                        type: intent!.type,
                        amountPaise: currentPaise,
                        note: intent.note,
                      );

                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.voice_success),
                      backgroundColor: colors.credit,
                    ),
                  );
                },
        ),
        const SizedBox(height: 10),

        // Record Again
        OutlinedButton.icon(
          icon: const Icon(Icons.refresh),
          label: Text(l10n.voice_tryAgain),
          onPressed: () {
            ref.read(voiceControllerProvider.notifier).startListening(context);
          },
        ),
      ],
    );
  }

  Widget _buildErrorView(
    BuildContext context,
    VoiceState state,
    KhataColors colors,
    AppLocalizations l10n,
  ) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Icon(Icons.error_outline, color: colors.debit, size: 48),
        const SizedBox(height: 16),
        Text(
          state.errorMessage ?? l10n.voice_offline_message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.debit,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text(l10n.common_close),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colors.focus),
                onPressed: () {
                  ref
                      .read(voiceControllerProvider.notifier)
                      .startListening(context);
                },
                child: Text(l10n.voice_tryAgain),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  void _showSelectCustomerDialog(BuildContext context) {
    final allContacts = ref.read(peopleProvider);
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.voice_selectCustomer),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: allContacts.length,
              itemBuilder: (ctx, index) {
                final person = allContacts[index];
                return ListTile(
                  title: Text(person.name),
                  subtitle: person.phone != null ? Text(person.phone!) : null,
                  onTap: () {
                    ref
                        .read(voiceControllerProvider.notifier)
                        .selectCustomer(person);
                    Navigator.of(ctx).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

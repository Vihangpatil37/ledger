// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/ui_models.dart';
import '../providers.dart';
import 'customer_matcher.dart';
import 'transcription_gateway.dart';
import 'voice_parser.dart';

enum VoiceStatus {
  idle,
  listening,
  processing,
  confirming,
  error,
}

class VoiceState {
  final VoiceStatus status;
  final int durationSeconds;
  final String? rawTranscript;
  final VoiceParsedIntent? parsedIntent;
  final PersonItem? selectedCustomer;
  final List<ScoredCustomer> candidates;
  final String? errorMessage;
  final String? tempAudioPath;

  const VoiceState({
    this.status = VoiceStatus.idle,
    this.durationSeconds = 0,
    this.rawTranscript,
    this.parsedIntent,
    this.selectedCustomer,
    this.candidates = const [],
    this.errorMessage,
    this.tempAudioPath,
  });

  VoiceState copyWith({
    VoiceStatus? status,
    int? durationSeconds,
    String? rawTranscript,
    VoiceParsedIntent? parsedIntent,
    PersonItem? selectedCustomer,
    List<ScoredCustomer>? candidates,
    String? errorMessage,
    String? tempAudioPath,
    bool clearSelectedCustomer = false,
  }) {
    return VoiceState(
      status: status ?? this.status,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      parsedIntent: parsedIntent ?? this.parsedIntent,
      selectedCustomer: clearSelectedCustomer ? null : (selectedCustomer ?? this.selectedCustomer),
      candidates: candidates ?? this.candidates,
      errorMessage: errorMessage ?? this.errorMessage,
      tempAudioPath: tempAudioPath ?? this.tempAudioPath,
    );
  }
}

class VoiceController extends Notifier<VoiceState> {
  late AudioRecorder _recorder;
  late FlutterSecureStorage _storage;
  late Connectivity _connectivity;

  Timer? _durationTimer;
  String? _lastTempAudioPath;
  static const int maxRecordingSeconds = 60;
  static const int maxAudioFileBytes = 1048576; // 1MB limit
  static const String consentStorageKey = 'chai_ledger_voice_consent_granted';

  @override
  VoiceState build() {
    _recorder = AudioRecorder();
    _storage = const FlutterSecureStorage();
    _connectivity = Connectivity();

    ref.onDispose(() {
      _durationTimer?.cancel();
      _cleanupTempAudio(_lastTempAudioPath);
      _recorder.dispose();
    });

    return const VoiceState();
  }

  /// Checks if voice consent has already been granted by the shopkeeper.
  Future<bool> isConsentGranted() async {
    try {
      final val = await _storage.read(key: consentStorageKey);
      return val == 'true';
    } catch (_) {
      return false;
    }
  }

  /// Sets voice consent flag.
  Future<void> setConsentGranted(bool granted) async {
    await _storage.write(key: consentStorageKey, value: granted ? 'true' : 'false');
  }

  /// Prompts consent gate dialog if consent has not been granted.
  Future<bool> checkOrPromptConsent(BuildContext context) async {
    final granted = await isConsentGranted();
    if (granted) return true;

    if (!context.mounted) return false;

    final userDecision = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Voice Khata Consent'),
          content: const Text(
            'Audio and customer names (up to 50) will be securely sent for transcription. Do you consent?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Deny'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Allow & Continue'),
            ),
          ],
        );
      },
    );

    if (userDecision == true) {
      await setConsentGranted(true);
      return true;
    }

    return false;
  }

  /// Checks if network connectivity is available, with a DNS fallback if connectivity_plus reports none or throws.
  Future<bool> checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      if (results.any((r) => r != ConnectivityResult.none)) {
        return true;
      }
    } catch (_) {
      // Fall through to DNS lookup
    }
    try {
      final lookup = await InternetAddress.lookup('api.groq.com')
          .timeout(const Duration(seconds: 2));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Starts recording audio (16kHz, mono, m4a, max 60s).
  Future<void> startListening(BuildContext context) async {
    // 1. Consent Gate
    final consentOk = await checkOrPromptConsent(context);
    if (!consentOk) {
      state = state.copyWith(
        status: VoiceStatus.idle,
        errorMessage: 'Voice recording cancelled: Consent required.',
      );
      return;
    }

    // 2. Connectivity check
    final online = await checkConnectivity();
    if (!online) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Voice needs internet. Add the entry manually.',
      );
      return;
    }

    // 3. Microphone permission
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Microphone permission denied.',
      );
      return;
    }

    try {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      // Record in m4a, 16kHz, mono
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: filePath,
      );

      _lastTempAudioPath = filePath;
      state = VoiceState(
        status: VoiceStatus.listening,
        durationSeconds: 0,
        tempAudioPath: filePath,
      );

      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (state.durationSeconds >= maxRecordingSeconds) {
          timer.cancel();
          stopAndProcess();
        } else {
          state = state.copyWith(durationSeconds: state.durationSeconds + 1);
        }
      });
    } catch (e) {
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: 'Failed to start recording: $e',
      );
    }
  }

  /// Stops recording and processes transcription and parsing.
  Future<void> stopAndProcess({String? proxyBaseUrl, String? proxyAppKey}) async {
    _durationTimer?.cancel();
    _durationTimer = null;

    final filePath = state.tempAudioPath;
    state = state.copyWith(status: VoiceStatus.processing);

    String? actualRecordedPath;
    try {
      if (await _recorder.isRecording()) {
        actualRecordedPath = await _recorder.stop();
      }
      final pathToUse = actualRecordedPath ?? filePath;

      if (pathToUse == null) {
        throw const FormatException('No audio file captured');
      }

      final file = File(pathToUse);
      if (!await file.exists()) {
        throw const FormatException('Recorded audio file not found on device');
      }

      // Check max 1MB limit
      final fileSize = await file.length();
      if (fileSize > maxAudioFileBytes) {
        throw const FormatException('Recording exceeds 1MB limit. Please speak shorter commands.');
      }
      if (fileSize == 0) {
        throw const FormatException('Recording is empty');
      }

      // Connectivity verification
      final online = await checkConnectivity();
      if (!online) {
        throw const OfflineGatewayException('Voice needs internet. Add the entry manually.');
      }

      // Build 3-language vocabulary prompt conditioning from custom subtitle and active customer contacts (up to 35)
      final profile = ref.read(profileProvider);
      final subtitle = profile.shopName.trim();
      final allContacts = ref.read(peopleProvider);
      final topNames = allContacts.take(35).map((c) => c.name).join(', ');
      final promptConditioning = 'Ledger Khata: $subtitle, $topNames, '
          'servicing, repair, rent, salary, vendor, parts, bill, '
          'udhar, jama, baki, diya, mila, payment, transfer, rupaye, '
          'આપ્યા, લીધા, મળ્યા, બાકી, જમા, ચૂકવ્યા, '
          'दिए, मिले, आया, जमा, बाकी, सैलरी, किराया.';
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: profile.byoGroqKey,
        proxyBaseUrl: proxyBaseUrl ?? profile.proxyBaseUrl,
        proxyAppKey: proxyAppKey,
      );

      final transcript = await gateway.transcribe(
        audioFilePath: pathToUse,
        prompt: promptConditioning,
      );

      if (transcript.trim().isEmpty) {
        throw const FormatException('Could not detect any speech in the recording.');
      }

      // Parse transcript
      final intent = VoiceParser.parse(transcript);

      // Match customer contacts
      final matchResult = CustomerMatcher.match(
        transcript: transcript,
        candidateName: intent.personName,
        contacts: allContacts,
      );

      state = state.copyWith(
        status: VoiceStatus.confirming,
        rawTranscript: transcript,
        parsedIntent: intent,
        selectedCustomer: matchResult.autoSelected,
        candidates: matchResult.candidates,
        errorMessage: null,
      );
    } catch (e) {
      String msg;
      if (e is OfflineGatewayException) {
        msg = e.message;
      } else if (e is FormatException) {
        msg = e.message;
      } else if (e is DioException) {
        final code = e.response?.statusCode;
        if (code == 401 || code == 403) {
          msg = 'Invalid Groq API key. Check Settings.';
        } else {
          msg = 'Could not reach transcription server. Check internet.';
        }
      } else {
        msg = e.toString();
      }
      state = state.copyWith(
        status: VoiceStatus.error,
        errorMessage: msg,
      );
    } finally {
      // Temp file cleanup in finally block
      await _cleanupTempAudio(actualRecordedPath ?? filePath);
    }
  }

  /// Cancels recording and immediately deletes temp audio file with 0 uploads.
  Future<void> cancelRecording() async {
    _durationTimer?.cancel();
    _durationTimer = null;

    final path = state.tempAudioPath;
    try {
      if (await _recorder.isRecording()) {
        await _recorder.cancel();
      }
    } catch (_) {}

    await _cleanupTempAudio(path);

    state = const VoiceState(status: VoiceStatus.idle);
  }

  /// Selects a customer manually from candidate list.
  void selectCustomer(PersonItem customer) {
    state = state.copyWith(selectedCustomer: customer);
  }

  /// Updates parsed entry type manually.
  void updateEntryType(EntryType type) {
    if (state.parsedIntent == null) return;
    state = state.copyWith(
      parsedIntent: VoiceParsedIntent(
        type: type,
        amountPaise: state.parsedIntent!.amountPaise,
        personName: state.parsedIntent!.personName,
        note: state.parsedIntent!.note,
        confidence: state.parsedIntent!.confidence,
        rawTranscript: state.parsedIntent!.rawTranscript,
      ),
    );
  }

  /// Cleans up temporary audio file safely.
  Future<void> _cleanupTempAudio(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }
}

final voiceControllerProvider =
    NotifierProvider<VoiceController, VoiceState>(VoiceController.new);

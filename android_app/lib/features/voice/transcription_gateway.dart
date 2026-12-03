import 'dart:io';
import 'package:dio/dio.dart';

/// Exception thrown when no transcription gateway is available or offline.
class OfflineGatewayException implements Exception {
  final String message;
  const OfflineGatewayException([this.message = 'Add a Groq API key in Settings to use voice.']);

  @override
  String toString() => message;
}

/// Abstract gateway for converting recorded audio into text transcripts.
abstract class TranscriptionGateway {
  Future<String> transcribe({
    required String audioFilePath,
    String? prompt,
    String? language,
  });
}

/// Direct Whisper transcription using shopkeeper's personal Groq API key.
class ByoKeyGateway implements TranscriptionGateway {
  final String apiKey;
  final Dio _dio;

  ByoKeyGateway({
    required this.apiKey,
    Dio? dio,
  }) : _dio = dio ?? Dio();

  /// Validates a Groq API key against the lightweight models endpoint without logging the key.
  static Future<void> testKey(String apiKey, {Dio? dio}) async {
    final trimmed = apiKey.trim();
    if (!RegExp(r'^gsk_\S+$').hasMatch(trimmed)) {
      throw const FormatException('Key must start with gsk_ and contain no spaces');
    }
    final client = dio ?? Dio();
    await client.get(
      'https://api.groq.com/openai/v1/models',
      options: Options(
        headers: {'Authorization': 'Bearer $trimmed'},
        receiveTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
      ),
    );
  }

  @override
  Future<String> transcribe({
    required String audioFilePath,
    String? prompt,
    String? language,
  }) async {
    final file = File(audioFilePath);
    if (!await file.exists()) {
      throw const FormatException('Audio file does not exist');
    }

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(audioFilePath, filename: 'audio.m4a'),
      'model': 'whisper-large-v3-turbo',
      'response_format': 'json',
      'temperature': '0.2',
      if (prompt != null && prompt.trim().isNotEmpty) 'prompt': prompt.trim(),
      if (language != null && language.trim().isNotEmpty) 'language': language.trim(),
    });

    final response = await _dio.post(
      'https://api.groq.com/openai/v1/audio/transcriptions',
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ),
    );

    if (response.statusCode == 200 && response.data != null) {
      if (response.data is Map) {
        return (response.data['text'] as String?)?.trim() ?? '';
      }
      return response.data.toString().trim();
    }

    throw HttpException('Groq transcription failed with status ${response.statusCode}');
  }
}

/// Proxied transcription through Chai Ledger API endpoint (/api/v1/voice/transcribe).
class ProxyGateway implements TranscriptionGateway {
  final String baseUrl;
  final String appKey;
  final Dio _dio;

  ProxyGateway({
    this.baseUrl = '',
    this.appKey = const String.fromEnvironment('LEDGER_APP_KEY'),
    Dio? dio,
  }) : _dio = dio ?? Dio();

  @override
  Future<String> transcribe({
    required String audioFilePath,
    String? prompt,
    String? language,
  }) async {
    final file = File(audioFilePath);
    if (!await file.exists()) {
      throw const FormatException('Audio file does not exist');
    }

    final trimmedUrl = baseUrl.trim();
    if (!trimmedUrl.toLowerCase().startsWith('https://')) {
      throw const FormatException('Voice Proxy URL must start with https://');
    }
    if (appKey.trim().isEmpty) {
      throw const FormatException('Voice Proxy app key is not configured');
    }

    final url = '$trimmedUrl/api/v1/voice/transcribe';
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(audioFilePath, filename: 'audio.m4a'),
      if (prompt != null && prompt.trim().isNotEmpty) 'prompt': prompt.trim(),
      if (language != null && language.trim().isNotEmpty) 'language': language.trim(),
    });

    final response = await _dio.post(
      url,
      data: formData,
      options: Options(
        headers: {
          'X-App-Key': appKey,
        },
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ),
    );

    if (response.statusCode == 200 && response.data != null) {
      if (response.data is Map) {
        return (response.data['text'] as String?)?.trim() ?? '';
      }
      return response.data.toString().trim();
    }

    throw HttpException('Proxy transcription failed with status ${response.statusCode}');
  }
}

/// Fallback gateway that alerts the user that offline voice is not supported.
class OfflineFallbackGateway implements TranscriptionGateway {
  const OfflineFallbackGateway();

  @override
  Future<String> transcribe({
    required String audioFilePath,
    String? prompt,
    String? language,
  }) async {
    throw const OfflineGatewayException();
  }
}

/// Resolves gateway following precedence: ByoKeyGateway -> ProxyGateway -> OfflineFallbackGateway.
class TranscriptionGatewayResolver {
  static TranscriptionGateway resolve({
    String? byoGroqKey,
    String? proxyBaseUrl,
    String? proxyAppKey,
    bool proxyAvailable = false,
  }) {
    // 1. ByoKeyGateway precedence
    if (byoGroqKey != null && byoGroqKey.trim().isNotEmpty) {
      return ByoKeyGateway(apiKey: byoGroqKey.trim());
    }

    final hasValidHttpsProxy = proxyBaseUrl != null &&
        proxyBaseUrl.trim().toLowerCase().startsWith('https://');
    final resolvedAppKey =
        (proxyAppKey != null && proxyAppKey.trim().isNotEmpty)
            ? proxyAppKey.trim()
            : const String.fromEnvironment('LEDGER_APP_KEY');

    // 2. ProxyGateway precedence
    if (hasValidHttpsProxy && (proxyAvailable || resolvedAppKey.isNotEmpty)) {
      return ProxyGateway(
        baseUrl: proxyBaseUrl.trim(),
        appKey: resolvedAppKey,
      );
    }

    // 3. Offline fallback
    return const OfflineFallbackGateway();
  }
}

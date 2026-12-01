import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/features/voice/transcription_gateway.dart';

void main() {
  group('TranscriptionGatewayResolver', () {
    test('resolves ByoKeyGateway when personal Groq API key is present', () {
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: 'gsk_personal_custom_key_123',
      );
      expect(gateway, isA<ByoKeyGateway>());
      final byo = gateway as ByoKeyGateway;
      expect(byo.apiKey, 'gsk_personal_custom_key_123');
    });

    test('resolves ProxyGateway when byoGroqKey is absent and proxy is available', () {
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: null,
        proxyBaseUrl: 'https://ledger.example.com',
        proxyAppKey: 'custom-app-key',
        proxyAvailable: true,
      );
      expect(gateway, isA<ProxyGateway>());
      final proxy = gateway as ProxyGateway;
      expect(proxy.baseUrl, 'https://ledger.example.com');
      expect(proxy.appKey, 'custom-app-key');
    });

    test('resolves OfflineFallbackGateway when proxy is not available and no BYO key', () {
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: null,
        proxyAvailable: false,
      );
      expect(gateway, isA<OfflineFallbackGateway>());
    });

    test('ByoKeyGateway takes precedence over ProxyGateway', () {
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: 'gsk_custom_key',
        proxyBaseUrl: 'https://proxy.example.com',
        proxyAppKey: 'proxy-key',
        proxyAvailable: true,
      );
      expect(gateway, isA<ByoKeyGateway>());
    });
  });

  group('OfflineFallbackGateway', () {
    test('throws OfflineGatewayException with exact offline message', () async {
      const gateway = OfflineFallbackGateway();
      expect(
        () => gateway.transcribe(audioFilePath: 'dummy.m4a'),
        throwsA(
          isA<OfflineGatewayException>().having(
            (e) => e.message,
            'message',
            'Voice needs internet. Add the entry manually.',
          ),
        ),
      );
    });

    test('OfflineGatewayException formats message in toString', () {
      const ex = OfflineGatewayException('Custom offline message');
      expect(ex.toString(), 'Custom offline message');
    });
  });

  group('Gateway file existence validation', () {
    test('ByoKeyGateway throws FormatException if audio file does not exist', () async {
      final gateway = ByoKeyGateway(apiKey: 'gsk_test');
      expect(
        () => gateway.transcribe(audioFilePath: 'non_existent_audio_path_123.m4a'),
        throwsA(isA<FormatException>()),
      );
    });

    test('ProxyGateway throws FormatException if audio file does not exist', () async {
      final gateway = ProxyGateway();
      expect(
        () => gateway.transcribe(audioFilePath: 'non_existent_audio_path_456.m4a'),
        throwsA(isA<FormatException>()),
      );
    });

    test('Resolver rejects non-HTTPS proxy URLs', () {
      final gateway = TranscriptionGatewayResolver.resolve(
        byoGroqKey: null,
        proxyBaseUrl: 'http://10.0.2.2:3000',
        proxyAppKey: 'key',
        proxyAvailable: true,
      );
      expect(gateway, isA<OfflineFallbackGateway>());
    });
  });
}

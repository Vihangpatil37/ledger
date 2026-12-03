import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:android_app/domain/services/update_service.dart';

class MockDio extends Mock implements Dio {}

void main() {
  group('UpdateService', () {
    test('isNewerVersion compares semantic versions accurately', () {
      expect(UpdateService.isNewerVersion('v1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('v1.1.0', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('2.0.0', '1.9.9'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('v0.9.9', '1.0.0'), isFalse);
    });

    test('checkForUpdates detects newer release and extracts APK download URL', () async {
      final mockDio = MockDio();
      when(() => mockDio.get<Map<String, dynamic>>(
            UpdateService.latestReleaseApiUrl,
            options: any(named: 'options'),
          )).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: UpdateService.latestReleaseApiUrl),
          statusCode: 200,
          data: {
            'tag_name': 'v2.0.0',
            'html_url': 'https://github.com/Vihangpatil37/ledger-app/releases/tag/v2.0.0',
            'assets': [
              {
                'name': 'Ledger-v2.0.0-armeabi-v7a.apk',
                'browser_download_url':
                    'https://github.com/Vihangpatil37/ledger-app/releases/download/v2.0.0/Ledger-v2.0.0-armeabi-v7a.apk',
              },
              {
                'name': 'Ledger-v2.0.0-arm64-v8a.apk',
                'browser_download_url':
                    'https://github.com/Vihangpatil37/ledger-app/releases/download/v2.0.0/Ledger-v2.0.0-arm64-v8a.apk',
              },
            ],
          },
        ),
      );

      final svc = UpdateService(dio: mockDio);
      final res = await svc.checkForUpdates();
      expect(res.isSuccess, isTrue);
      final info = res.dataOrNull!;
      expect(info.hasUpdate, isTrue);
      expect(info.latestVersion, '2.0.0');
      expect(
        info.apkDownloadUrl,
        'https://github.com/Vihangpatil37/ledger-app/releases/download/v2.0.0/Ledger-v2.0.0-arm64-v8a.apk',
      );
    });

    test('checkForUpdates returns up-to-date when latest tag matches currentVersion', () async {
      final mockDio = MockDio();
      when(() => mockDio.get<Map<String, dynamic>>(
            UpdateService.latestReleaseApiUrl,
            options: any(named: 'options'),
          )).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: UpdateService.latestReleaseApiUrl),
          statusCode: 200,
          data: {
            'tag_name': 'v1.0.0',
            'html_url': 'https://github.com/Vihangpatil37/ledger-app/releases/tag/v1.0.0',
            'assets': const [],
          },
        ),
      );

      final svc = UpdateService(dio: mockDio);
      final res = await svc.checkForUpdates();
      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.hasUpdate, isFalse);
    });
  });
}

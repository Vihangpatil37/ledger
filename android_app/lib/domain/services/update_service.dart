import 'package:dio/dio.dart';
import '../../core/errors.dart';

class UpdateCheckResult {
  final bool hasUpdate;
  final String currentVersion;
  final String latestVersion;
  final String releaseUrl;
  final String? apkDownloadUrl;
  final String? releaseNotes;

  const UpdateCheckResult({
    required this.hasUpdate,
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseUrl,
    this.apkDownloadUrl,
    this.releaseNotes,
  });
}

/// Checks GitHub Releases for newer Android APK builds on Vihangpatil37/ledger-app.
class UpdateService {
  static const String currentVersion = '1.1.0';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/Vihangpatil37/ledger-app/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/Vihangpatil37/ledger-app/releases';

  final Dio _dio;

  UpdateService({Dio? dio}) : _dio = dio ?? Dio();

  /// Compares semantic versions (e.g. "v1.2.0" vs "1.0.0").
  static bool isNewerVersion(String latestRaw, String currentRaw) {
    final latest = _parseSemver(latestRaw);
    final current = _parseSemver(currentRaw);
    for (int i = 0; i < 3; i++) {
      if (latest[i] > current[i]) return true;
      if (latest[i] < current[i]) return false;
    }
    return false;
  }

  static List<int> _parseSemver(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '');
    final core = cleaned.split('-').first.split('+').first;
    final parts = core.split('.');
    return [
      parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0,
      parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
      parts.length > 2 ? (int.tryParse(parts[2]) ?? 0) : 0,
    ];
  }

  Future<Result<UpdateCheckResult, DomainError>> checkForUpdates() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        latestReleaseApiUrl,
        options: Options(
          headers: const {'Accept': 'application/vnd.github+json'},
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
        ),
      );

      final data = response.data;
      if (response.statusCode != 200 || data == null) {
        return const Failure(NetworkError('Could not check GitHub releases.'));
      }

      final tagName = (data['tag_name'] as String?)?.trim() ?? currentVersion;
      final latestClean = tagName.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
      final htmlUrl = (data['html_url'] as String?)?.trim() ?? releasesPageUrl;
      final body = data['body'] as String?;

      String? apkUrl;
      String? fallbackApkUrl;
      final assets = data['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map) {
            final name = asset['name']?.toString().toLowerCase() ?? '';
            final url = asset['browser_download_url']?.toString();
            if (name.endsWith('.apk') && url != null) {
              if (name.contains('arm64-v8a')) {
                apkUrl = url;
                break;
              }
              fallbackApkUrl ??= url;
            }
          }
        }
      }
      apkUrl ??= fallbackApkUrl;

      return Success(
        UpdateCheckResult(
          hasUpdate: isNewerVersion(latestClean, currentVersion),
          currentVersion: currentVersion,
          latestVersion: latestClean,
          releaseUrl: htmlUrl,
          apkDownloadUrl: apkUrl,
          releaseNotes: body,
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return const Success(
          UpdateCheckResult(
            hasUpdate: false,
            currentVersion: currentVersion,
            latestVersion: currentVersion,
            releaseUrl: releasesPageUrl,
          ),
        );
      }
      return Failure(NetworkError('Update check failed: ${e.message ?? "network error"}'));
    } catch (e) {
      return Failure(NetworkError('Update check failed: $e'));
    }
  }
}

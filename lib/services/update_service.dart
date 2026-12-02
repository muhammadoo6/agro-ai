import 'dart:convert';

import 'package:http/http.dart' as http;

class UpdateInfo {
  const UpdateInfo({required this.version, required this.url});

  final String version;

  /// Ссылка на APK (или на страницу релиза, если APK не найден).
  final String url;
}

/// `true`, если версия [remote] (например `v2.7.0`) новее [local] (`2.6.0`).
bool isNewerVersion(String remote, String local) {
  List<int> parts(String v) => v
      .replaceFirst(RegExp(r'^[vV]'), '')
      .split(RegExp(r'[.+-]'))
      .take(3)
      .map((e) => int.tryParse(e) ?? 0)
      .toList();
  final r = parts(remote), l = parts(local);
  for (var i = 0; i < 3; i++) {
    final a = i < r.length ? r[i] : 0, b = i < l.length ? l[i] : 0;
    if (a != b) return a > b;
  }
  return false;
}

/// Проверка новой версии через GitHub Releases (последний не-пре-релиз).
class UpdateService {
  UpdateService({http.Client? client, this.repo = 'muhammadoo6/agro-ai'})
      : _http = client ?? http.Client();

  final http.Client _http;
  final String repo;

  /// Новая версия или `null`, если обновлять не нужно.
  Future<UpdateInfo?> check(String currentVersion) async {
    final res = await _http
        .get(Uri.https('api.github.com', '/repos/$repo/releases/latest'),
            headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 404) return null; // релизов приложения ещё нет
    if (res.statusCode != 200) throw Exception('update HTTP ${res.statusCode}');
    return parse(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
        currentVersion);
  }

  static UpdateInfo? parse(Map<String, dynamic> j, String currentVersion) {
    final tag = (j['tag_name'] as String?) ?? '';
    if (!tag.startsWith(RegExp(r'[vV]?\d')) || !isNewerVersion(tag, currentVersion)) {
      return null;
    }
    final assets = (j['assets'] as List? ?? const []).cast<Map>();
    final apk = assets.firstWhere(
      (a) => '${a['name']}'.toLowerCase().contains('online') &&
          '${a['name']}'.toLowerCase().endsWith('.apk'),
      orElse: () => const {},
    );
    return UpdateInfo(
      version: tag.replaceFirst(RegExp(r'^[vV]'), ''),
      url: (apk['browser_download_url'] ?? j['html_url'] ?? '') as String,
    );
  }
}

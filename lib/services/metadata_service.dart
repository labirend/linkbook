import '../services/linkbox_service.dart';

/// Link metadata'sı.
///
/// Başlık/favicon çekimi **sunucuda** yapılır (`POST /v1/linkbox/metadata`,
/// SSRF korumalı). İstemci yalnızca URL doğrulama/normalleştirme yapar;
/// dışarıya doğrudan HTTP isteği atmaz.
class MetadataService {
  static final LinkboxService _service = LinkboxService();

  static Future<Map<String, String?>> fetchMetadata(String url) {
    return _service.fetchMetadata(url);
  }

  static bool isValidUrl(String url) {
    try {
      String normalizedUrl = url;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        normalizedUrl = 'https://$url';
      }
      final uri = Uri.parse(normalizedUrl);
      return uri.hasScheme && uri.host.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  static String normalizeUrl(String url) {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'https://$url';
    }
    return url;
  }
}

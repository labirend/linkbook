import '../../data/models/link_model.dart';
import '../../data/models/list_model.dart';
import 'api_client.dart';

/// Linkbook veri servisi: tüm okuma/yazma bulut REST API üzerinden yapılır.
///
/// Eski `FirestoreService` ile aynı çağrı yüzeyini korur (dönüş tipleri
/// `Stream` yerine `Future`), böylece provider'lar küçük değişiklikle çalışır.
/// Sahiplik her zaman sunucuda `owner_id` ile doğrulanır.
class LinkboxService {
  LinkboxService({ApiClient? client}) : _api = client ?? apiClient;

  final ApiClient _api;

  // ==========================
  // LISTS
  // ==========================

  Future<List<ListModel>> getUserLists() async {
    final data = await _api.get('/v1/linkbox/lists');
    final lists = (data?['lists'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ListModel.fromApi)
        .toList();
    lists.sort((a, b) => a.order.compareTo(b.order));
    return lists;
  }

  Future<String> addList(ListModel list) async {
    final data = await _api.post(
      '/v1/linkbox/lists',
      body: {
        'name': list.name,
        'icon': list.icon,
        'color': list.color,
        'sort_order': list.order,
      },
    );
    return data?['id'] as String? ?? '';
  }

  Future<void> updateList(ListModel list) async {
    if (list.id == null) return;
    await _api.patch(
      '/v1/linkbox/lists/${list.id}',
      body: {
        'name': list.name,
        'icon': list.icon,
        'color': list.color,
        'sort_order': list.order,
      },
    );
  }

  Future<void> deleteList(String listId) async {
    await _api.delete('/v1/linkbox/lists/$listId');
  }

  // ==========================
  // SHARING — PUBLIC LINKS
  // ==========================

  /// Public paylaşım token'ı üretir. Token yalnızca bu yanıtta bir kez gelir;
  /// sunucu yalnızca SHA-256 özetini saklar.
  Future<String> generateShareToken(String listId) async {
    final data = await _api.post('/v1/linkbox/lists/$listId/public-link');
    return data?['token'] as String? ?? '';
  }

  Future<void> removeShareToken(String listId) async {
    await _api.delete('/v1/linkbox/lists/$listId/public-link');
  }

  /// Token ile public listeyi çeker (deep link görüntüleyici; kimliksiz).
  Future<ListModel?> getListByShareToken(String token) async {
    try {
      final data = await _api.getPublic('/v1/linkbox/public/$token');
      if (data == null) return null;
      return ListModel(
        // Public yanıtta id yok; görüntüleyici yalnızca ad/link/slug gösterir.
        id: token,
        name: data['name'] as String? ?? '',
        icon: data['icon'] as String?,
        color: data['color'] as String? ?? 'purple',
        createdAt: DateTime.now(),
        shareToken: token,
        shareMode: 'public',
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Public listeyi ve linklerini kendi hesabına kopyalar.
  Future<String> cloneSharedList(String token, String listName) async {
    final data = await _api.post(
      '/v1/linkbox/public/$token/clone',
      body: {'name': listName},
    );
    return data?['id'] as String? ?? '';
  }

  /// Public görünümdeki linkler (kimliksiz).
  Future<List<LinkModel>> getPublicLinks(String token) async {
    final data = await _api.getPublic('/v1/linkbox/public/$token');
    return (data?['links'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LinkModel.fromApi)
        .toList();
  }

  // ==========================
  // SHARING — SPECIFIC PEOPLE
  // ==========================

  Future<void> shareList(String listId, String email) async {
    await _api.post(
      '/v1/linkbox/lists/$listId/share',
      body: {'email': email.trim()},
    );
  }

  Future<void> removeSharedUser(String listId, String userId) async {
    await _api.delete('/v1/linkbox/lists/$listId/share/$userId');
  }

  /// Aktif paylaşımlar: `[(user_id, eposta), ...]`.
  Future<List<({String userId, String email})>> getSharedUsers(
    String listId,
  ) async {
    final data = await _api.get('/v1/linkbox/lists/$listId/shares');
    return (data?['shares'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => (
            userId: item['user_id'] as String,
            email: item['email'] as String? ?? '',
          ),
        )
        .toList();
  }

  // ==========================
  // LINKS
  // ==========================

  Future<List<LinkModel>> getLinksForList(String? listId) async {
    if (listId == null) return getUncategorizedLinks();
    final data = await _api.get('/v1/linkbox/lists/$listId/links');
    final links = (data?['links'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LinkModel.fromApi)
        .toList();
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return links;
  }

  /// Kategorisiz (`list_id` NULL) aktif linkler.
  Future<List<LinkModel>> getUncategorizedLinks() async {
    final data = await _api.get('/v1/linkbox/links');
    final links = (data?['links'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LinkModel.fromApi)
        .toList();
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return links;
  }

  /// Çöp kutusu: silinmiş linkler (kategorisiz dahil).
  Future<List<LinkModel>> getDeletedLinks() async {
    final data = await _api.get('/v1/linkbox/trash');
    final links = (data?['links'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LinkModel.fromApi)
        .toList();
    links.sort((a, b) {
      final aTime = a.deletedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.deletedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return links;
  }

  Future<String> addLink(LinkModel link) async {
    final body = <String, dynamic>{
      'url': link.url,
      'title': link.title,
      'favicon_url': link.favicon,
      'sort_order': 0,
    };
    final path = link.listId == null
        ? '/v1/linkbox/links'
        : '/v1/linkbox/lists/${link.listId}/links';
    final data = await _api.post(path, body: body);
    return data?['id'] as String? ?? '';
  }

  Future<void> updateLink(LinkModel link) async {
    if (link.id == null) return;
    await _api.patch(
      '/v1/linkbox/links/${link.id}',
      body: {
        'url': link.url,
        'title': link.title,
        'favicon_url': link.favicon,
        'list_id': link.listId,
      },
    );
  }

  /// Çöp kutusuna taşı (soft delete).
  Future<void> deleteLink(String linkId) async {
    await _api.delete('/v1/linkbox/links/$linkId');
  }

  Future<void> permanentDeleteLink(String linkId) async {
    await _api.delete('/v1/linkbox/links/$linkId?permanent=true');
  }

  Future<void> restoreLink(String linkId) async {
    await _api.post('/v1/linkbox/links/$linkId/restore');
  }

  // ==========================
  // METADATA (SSRF-güvenli, sunucuda)
  // ==========================

  Future<Map<String, String?>> fetchMetadata(String url) async {
    try {
      final data = await _api.post('/v1/linkbox/metadata', body: {'url': url});
      if (data == null) return _fallback(url);
      return {
        'title': data['title'] as String?,
        'favicon': data['favicon_url'] as String?,
      };
    } on ApiException {
      return _fallback(url);
    }
  }

  Map<String, String?> _fallback(String url) {
    String host = url;
    try {
      final normalized = url.startsWith('http') ? url : 'https://$url';
      host = Uri.parse(normalized).host.replaceFirst('www.', '');
    } catch (_) {
      // URL çözümlenemediyse ham metni döndür.
    }
    return {'title': host, 'favicon': null};
  }
}

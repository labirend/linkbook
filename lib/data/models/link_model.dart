class LinkModel {
  final String? id;
  final String url;
  final String title;
  final String? favicon;
  final String? listId;
  final DateTime createdAt;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? ownerEmail;

  LinkModel({
    this.id,
    required this.url,
    required this.title,
    this.favicon,
    this.listId,
    required this.createdAt,
    this.isDeleted = false,
    this.deletedAt,
    this.ownerEmail,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'url': url,
      'title': title,
      'favicon': favicon,
      'listId': listId,
      'createdAt': createdAt.toIso8601String(),
      'isDeleted': isDeleted ? 1 : 0,
      'deletedAt': deletedAt?.toIso8601String(),
      'ownerEmail': ownerEmail,
    };
  }

  factory LinkModel.fromMap(Map<String, dynamic> map) {
    return LinkModel(
      id: map['id'] as String?,
      url: map['url'] as String,
      title: map['title'] as String,
      favicon: map['favicon'] as String?,
      listId: map['listId'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isDeleted: (map['isDeleted'] is int) 
          ? (map['isDeleted'] as int) == 1
          : map['isDeleted'] == true,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
      ownerEmail: map['ownerEmail'] as String?,
    );
  }

  LinkModel copyWith({
    String? id,
    String? url,
    String? title,
    String? favicon,
    String? listId,
    DateTime? createdAt,
    bool? isDeleted,
    DateTime? deletedAt,
    String? ownerEmail,
  }) {
    return LinkModel(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      favicon: favicon ?? this.favicon,
      listId: listId ?? this.listId,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      ownerEmail: ownerEmail ?? this.ownerEmail,
    );
  }

  /// Bulut API yanıtından.
  factory LinkModel.fromApi(Map<String, dynamic> map) {
    return LinkModel(
      id: map['id'] as String?,
      url: map['url'] as String? ?? '',
      title: map['title'] as String? ?? '',
      favicon: map['favicon_url'] as String?,
      // NULL = kategorisiz.
      listId: map['list_id'] as String?,
      createdAt: _parseTime(map['created_at']),
      deletedAt: map['deleted_at'] != null ? _parseTime(map['deleted_at']) : null,
    );
  }
}

/// API zaman damgalarını `DateTime`'a çevirir (ISO-8601 veya epoch ms).
DateTime _parseTime(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.now();
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return DateTime.now();
}

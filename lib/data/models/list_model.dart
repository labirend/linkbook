class ListModel {
  final String? id;
  final String name;
  final String? icon;
  final String color;
  final DateTime createdAt;
  final int order;
  final String? ownerEmail;
  final String? shareToken;
  final String shareMode; // 'private', 'public'
  /// API sahipliği: sunucu e-posta döndürmez, `is_owner` boolean gelir.
  final bool isOwner;
  /// Aktif link sayısı (API `link_count`).
  final int linkCount;

  ListModel({
    this.id,
    required this.name,
    this.icon,
    this.color = 'purple',
    required this.createdAt,
    this.order = 0,
    this.ownerEmail,
    this.shareToken,
    this.shareMode = 'private',
    this.isOwner = true,
    this.linkCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'createdAt': createdAt.toIso8601String(),
      'order': order,
      'ownerEmail': ownerEmail,
      'shareToken': shareToken,
      'shareMode': shareMode,
    };
  }

  factory ListModel.fromMap(Map<String, dynamic> map) {
    return ListModel(
      id: map['id'] as String?,
      name: map['name'] as String,
      icon: map['icon'] as String?,
      color: map['color'] as String? ?? 'purple',
      createdAt: DateTime.parse(map['createdAt'] as String),
      order: map['order'] as int? ?? 0,
      ownerEmail: map['ownerEmail'] as String?,
      shareToken: map['shareToken'] as String?,
      shareMode: map['shareMode'] as String? ?? 'private',
    );
  }

  /// Bulut API yanıtından (`GET /v1/linkbox/lists`).
  factory ListModel.fromApi(Map<String, dynamic> map) {
    return ListModel(
      id: map['id'] as String?,
      name: map['name'] as String? ?? '',
      icon: map['icon'] as String?,
      color: map['color'] as String? ?? 'purple',
      createdAt: _parseTime(map['created_at']),
      order: map['sort_order'] as int? ?? 0,
      shareMode: map['share_mode'] as String? ?? 'private',
      isOwner: map['is_owner'] as bool? ?? false,
      linkCount: map['link_count'] as int? ?? 0,
    );
  }

  /// API zaman damgasını `DateTime`'a çevirir (ISO-8601).
  static DateTime _parseTime(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  ListModel copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    DateTime? createdAt,
    int? order,
    String? ownerEmail,
    String? shareToken,
    String? shareMode,
    bool? isOwner,
    int? linkCount,
  }) {
    return ListModel(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      order: order ?? this.order,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      shareToken: shareToken ?? this.shareToken,
      shareMode: shareMode ?? this.shareMode,
      isOwner: isOwner ?? this.isOwner,
      linkCount: linkCount ?? this.linkCount,
    );
  }

  bool get isPublic => shareMode == 'public';
}

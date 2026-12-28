class CampusModule {
  const CampusModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.mode,
    required this.iconKey,
    required this.accentColor,
    required this.allowUserPosts,
    required this.isHidden,
    required this.order,
  });

  final String id;
  final String title;
  final String subtitle;
  final String mode; // 'day' | 'night'
  final String iconKey;
  final String accentColor;
  final bool allowUserPosts;
  final bool isHidden;
  final int order;

  bool get isNightOnly => mode == 'night';

  /// Strictly enforces the 3 user-writable modules (`cab_share`, `sell_stuff`, `anon_tea`)
  bool get isStrictlyUserWritable =>
      allowUserPosts &&
      (id == 'cab_share' || id == 'sell_stuff' || id == 'anon_tea');

  factory CampusModule.fromJson(Map<String, dynamic> json) {
    return CampusModule(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      mode: (json['mode'] as String?) ?? 'day',
      iconKey: (json['iconKey'] as String?) ?? 'sparkles',
      accentColor: (json['accentColor'] as String?) ?? '#2563EB',
      allowUserPosts: (json['allowUserPosts'] as bool?) ?? false,
      isHidden: (json['isHidden'] as bool?) ?? false,
      order: (json['order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'mode': mode,
        'iconKey': iconKey,
        'accentColor': accentColor,
        'allowUserPosts': allowUserPosts,
        'isHidden': isHidden,
        'order': order,
      };
}

class ModuleItem {
  const ModuleItem({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.description,
    this.subtitle,
    this.location,
    this.priceLabel,
    this.contactInfo,
    this.imageUrl,
    this.tags = const [],
    this.isPinned = false,
    this.isCurated = true,
    this.authorAlias,
    required this.createdAt,
  });

  final String id;
  final String moduleId;
  final String title;
  final String description;
  final String? subtitle;
  final String? location;
  final String? priceLabel;
  final String? contactInfo;
  final String? imageUrl;
  final List<String> tags;
  final bool isPinned;
  final bool isCurated;
  final String? authorAlias;
  final String createdAt;

  factory ModuleItem.fromJson(Map<String, dynamic> json) {
    return ModuleItem(
      id: json['id'] as String,
      moduleId: json['moduleId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      subtitle: json['subtitle'] as String?,
      location: json['location'] as String?,
      priceLabel: json['priceLabel'] as String?,
      contactInfo: json['contactInfo'] as String?,
      imageUrl: json['imageUrl'] as String?,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isPinned: (json['isPinned'] as bool?) ?? false,
      isCurated: (json['isCurated'] as bool?) ?? true,
      authorAlias: json['authorAlias'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'moduleId': moduleId,
        'title': title,
        'description': description,
        if (subtitle != null) 'subtitle': subtitle,
        if (location != null) 'location': location,
        if (priceLabel != null) 'priceLabel': priceLabel,
        if (contactInfo != null) 'contactInfo': contactInfo,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'tags': tags,
        'isPinned': isPinned,
        'isCurated': isCurated,
        if (authorAlias != null) 'authorAlias': authorAlias,
        'createdAt': createdAt,
      };
}

class TeaReactions {
  const TeaReactions({
    required this.spill,
    required this.real,
    required this.cap,
  });

  final int spill;
  final int real;
  final int cap;

  factory TeaReactions.fromJson(Map<String, dynamic> json) {
    return TeaReactions(
      spill: (json['spill'] as num?)?.toInt() ?? 0,
      real: (json['real'] as num?)?.toInt() ?? 0,
      cap: (json['cap'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'spill': spill,
        'real': real,
        'cap': cap,
      };
}

class TeaPost {
  const TeaPost({
    required this.id,
    required this.alias,
    required this.content,
    required this.tag,
    required this.reactions,
    required this.hotScore,
    required this.createdAt,
  });

  final String id;
  final String alias;
  final String content;
  final String tag;
  final TeaReactions reactions;
  final double hotScore;
  final String createdAt;

  factory TeaPost.fromJson(Map<String, dynamic> json) {
    return TeaPost(
      id: json['id'] as String,
      alias: json['alias'] as String,
      content: json['content'] as String,
      tag: (json['tag'] as String?) ?? 'Campus',
      reactions: TeaReactions.fromJson(
        (json['reactions'] as Map<String, dynamic>?) ?? const {},
      ),
      hotScore: (json['hotScore'] as num?)?.toDouble() ?? 0,
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'alias': alias,
        'content': content,
        'tag': tag,
        'reactions': reactions.toJson(),
        'hotScore': hotScore,
        'createdAt': createdAt,
      };
}

class WaiverConfig {
  const WaiverConfig({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.acceptButtonLabel,
    required this.version,
  });

  final String title;
  final String subtitle;
  final String body;
  final String acceptButtonLabel;
  final int version;

  factory WaiverConfig.fromJson(Map<String, dynamic> json) {
    return WaiverConfig(
      title: (json['title'] as String?) ?? 'Night Mode — Zero Liability Terms',
      subtitle: (json['subtitle'] as String?) ?? 'Mandatory safety acknowledgment',
      body: (json['body'] as String?) ?? '',
      acceptButtonLabel:
          (json['acceptButtonLabel'] as String?) ?? 'I Understand & Accept All Risk',
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': 'waiver',
        'title': title,
        'subtitle': subtitle,
        'body': body,
        'acceptButtonLabel': acceptButtonLabel,
        'version': version,
      };
}

class SnapshotPayload {
  const SnapshotPayload({
    required this.version,
    required this.generatedAt,
    required this.modules,
    required this.itemsByModule,
    required this.teaPosts,
    required this.waiver,
  });

  final int version;
  final String generatedAt;
  final List<CampusModule> modules;
  final Map<String, List<ModuleItem>> itemsByModule;
  final List<TeaPost> teaPosts;
  final WaiverConfig waiver;

  factory SnapshotPayload.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['itemsByModule'] as Map<String, dynamic>?) ?? const {};
    final parsedItems = <String, List<ModuleItem>>{};
    for (final entry in rawItems.entries) {
      final list = (entry.value as List<dynamic>? ?? const [])
          .map((e) => ModuleItem.fromJson(e as Map<String, dynamic>))
          .toList();
      parsedItems[entry.key] = list;
    }

    return SnapshotPayload(
      version: (json['version'] as num?)?.toInt() ?? 0,
      generatedAt: (json['generatedAt'] as String?) ?? '',
      modules: (json['modules'] as List<dynamic>? ?? const [])
          .map((e) => CampusModule.fromJson(e as Map<String, dynamic>))
          .toList(),
      itemsByModule: parsedItems,
      teaPosts: (json['teaPosts'] as List<dynamic>? ?? const [])
          .map((e) => TeaPost.fromJson(e as Map<String, dynamic>))
          .toList(),
      waiver: WaiverConfig.fromJson(
        (json['waiver'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'generatedAt': generatedAt,
        'modules': modules.map((m) => m.toJson()).toList(),
        'itemsByModule': itemsByModule.map(
          (k, v) => MapEntry(k, v.map((e) => e.toJson()).toList()),
        ),
        'teaPosts': teaPosts.map((t) => t.toJson()).toList(),
        'waiver': waiver.toJson(),
      };
}
